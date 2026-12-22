use std::collections::{BTreeSet, HashMap};
use std::io;
use std::mem::MaybeUninit;
use std::os::fd::OwnedFd;
use std::path::PathBuf;
use std::sync::{Arc, Mutex};
use std::thread;
use std::time::{Duration, Instant};

use rustix::event::{PollFd, PollFlags, poll};
use rustix::fs::inotify::{self, CreateFlags, ReadFlags, Reader, WatchFlags};

use crate::protocol::Event;

/// Writes only count once the file is closed, so a log that's always being
/// appended to isn't reported over and over.
const CHANGES: WatchFlags = WatchFlags::CREATE
    .union(WatchFlags::DELETE)
    .union(WatchFlags::MOVE)
    .union(WatchFlags::CLOSE_WRITE)
    .union(WatchFlags::ATTRIB);

/// A burst of changes is reported once it pauses this long, or lasts `MAX_DELAY`.
const PAUSE: Duration = Duration::from_millis(100);
const MAX_DELAY: Duration = Duration::from_secs(1);

/// Reports which folders' contents change. Folders are named by their path
/// relative to the root, which is itself "".
pub struct Watcher(Arc<Shared>);

struct Shared {
    root: PathBuf,
    inotify: OwnedFd,
    folders: Mutex<Folders>,
}

#[derive(Default)]
struct Folders {
    wanted: BTreeSet<String>,
    watched: HashMap<i32, String>,
}

#[derive(Default)]
struct Changes {
    folders: BTreeSet<String>,
    missed: bool,
}

impl Watcher {
    pub fn start(root: PathBuf, report: impl FnMut(Event) + Send + 'static) -> io::Result<Watcher> {
        let shared = Arc::new(Shared {
            root,
            inotify: inotify::init(CreateFlags::CLOEXEC)?,
            folders: Mutex::default(),
        });
        let reader = shared.clone();
        thread::spawn(move || reader.report_changes(report));
        Ok(Watcher(shared))
    }

    /// Watches these folders instead of the current ones, and returns the ones
    /// it couldn't watch.
    pub fn watch(&self, paths: Vec<String>) -> Vec<String> {
        let mut folders = self.0.folders.lock().unwrap();
        folders.wanted = paths.iter().cloned().collect();

        let before = std::mem::take(&mut folders.watched);
        let (kept, dropped): (HashMap<_, _>, HashMap<_, _>) = before
            .into_iter()
            .partition(|(_, path)| folders.wanted.contains(path));
        self.0.unwatch(dropped.into_keys());

        let mut unwatched = Vec::new();
        for path in paths {
            match self.0.add(&path) {
                Ok(id) => {
                    folders.watched.insert(id, path);
                }
                Err(_) => unwatched.push(path),
            }
        }
        let moved = kept
            .into_keys()
            .filter(|id| !folders.watched.contains_key(id));
        self.0.unwatch(moved);
        unwatched
    }
}

impl Shared {
    fn add(&self, path: &str) -> io::Result<i32> {
        let flags = CHANGES | WatchFlags::ONLYDIR | WatchFlags::DONT_FOLLOW;
        Ok(inotify::add_watch(
            &self.inotify,
            self.root.join(path),
            flags,
        )?)
    }

    /// Removing a watch fails if its folder is gone, which removed it already.
    fn unwatch(&self, ids: impl Iterator<Item = i32>) {
        for id in ids {
            let _ = inotify::remove_watch(&self.inotify, id);
        }
    }

    fn report_changes(&self, mut report: impl FnMut(Event)) {
        let mut buffer = [MaybeUninit::uninit(); 16 * 1024];
        let mut events = Reader::new(&self.inotify, &mut buffer);
        loop {
            let mut changes = Changes::default();
            self.read_next(&mut events, &mut changes);
            let deadline = Instant::now() + MAX_DELAY;
            while Instant::now() < deadline
                && (!events.is_buffer_empty() || self.has_events_within(PAUSE))
            {
                self.read_next(&mut events, &mut changes);
            }
            if changes.missed {
                report(Event::Missed);
            } else if !changes.folders.is_empty() {
                report(Event::Changed {
                    paths: changes.folders.into_iter().collect(),
                });
            }
        }
    }

    fn has_events_within(&self, timeout: Duration) -> bool {
        let mut fds = [PollFd::new(&self.inotify, PollFlags::IN)];
        let timeout = timeout.try_into().unwrap();
        poll(&mut fds, Some(&timeout)).is_ok_and(|ready| ready > 0)
    }

    fn read_next(&self, events: &mut Reader<&OwnedFd>, changes: &mut Changes) {
        let event = events.next().expect("inotify can be read");
        let flags = event.events();
        if flags.contains(ReadFlags::QUEUE_OVERFLOW) {
            changes.missed = true;
            return;
        }

        let mut folders = self.folders.lock().unwrap();
        if flags.contains(ReadFlags::IGNORED) {
            folders.watched.remove(&event.wd());
            return;
        }
        let Some(folder) = folders.watched.get(&event.wd()).cloned() else {
            return;
        };
        let appeared = flags.contains(ReadFlags::ISDIR)
            && flags.intersects(ReadFlags::CREATE | ReadFlags::MOVED_TO);
        if appeared && let Some(name) = event.file_name() {
            let path = join(&folder, &name.to_string_lossy());
            self.watch_again(&path, &mut folders, changes);
        }
        changes.folders.insert(folder);
    }

    /// Deleting a folder ends its watch, so when a folder appears, this watches
    /// the wanted folders at and below its path. Parents come first: a folder
    /// created in one after this looked for it is reported by the parent.
    fn watch_again(&self, path: &str, folders: &mut Folders, changes: &mut Changes) {
        let below = join(path, "");
        let children = folders
            .wanted
            .range(below.clone()..)
            .take_while(|wanted| wanted.starts_with(&below));
        let wanted: Vec<String> = folders
            .wanted
            .get(path)
            .into_iter()
            .chain(children)
            .cloned()
            .collect();
        for path in wanted {
            if let Ok(id) = self.add(&path) {
                changes.folders.insert(path.clone());
                folders.watched.insert(id, path);
            }
        }
    }
}

fn join(folder: &str, name: &str) -> String {
    if folder.is_empty() {
        name.to_string()
    } else {
        format!("{folder}/{name}")
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::fs;
    use std::path::Path;
    use std::sync::mpsc::{Receiver, channel};
    use tempfile::TempDir;

    struct Fixture {
        dir: TempDir,
        watcher: Watcher,
        events: Receiver<Event>,
    }

    impl Fixture {
        fn watching(folders: &[&str]) -> Fixture {
            let dir = tempfile::tempdir().unwrap();
            for folder in folders {
                fs::create_dir_all(dir.path().join(folder)).unwrap();
            }
            let (sender, events) = channel();
            let watcher = Watcher::start(dir.path().to_path_buf(), move |event| {
                let _ = sender.send(event);
            })
            .unwrap();
            let fixture = Fixture {
                dir,
                watcher,
                events,
            };
            assert!(fixture.watch(folders).is_empty());
            fixture
        }

        fn watch(&self, folders: &[&str]) -> Vec<String> {
            self.watcher
                .watch(folders.iter().map(|f| f.to_string()).collect())
        }

        fn path(&self, path: &str) -> impl AsRef<Path> + use<> {
            self.dir.path().join(path)
        }

        fn next(&self) -> Event {
            self.events.recv_timeout(Duration::from_secs(10)).unwrap()
        }

        fn assert_quiet(&self) {
            let event = self.events.recv_timeout(Duration::from_millis(500));
            assert!(event.is_err(), "{event:?}");
        }
    }

    fn changed(paths: &[&str]) -> Event {
        Event::Changed {
            paths: paths.iter().map(|p| p.to_string()).collect(),
        }
    }

    #[test]
    fn reports_the_folder_of_each_kind_of_change() {
        let f = Fixture::watching(&["", "sub"]);

        fs::write(f.path("sub/file"), "one").unwrap();
        assert_eq!(f.next(), changed(&["sub"]));
        fs::write(f.path("sub/file"), "two").unwrap();
        assert_eq!(f.next(), changed(&["sub"]));
        fs::rename(f.path("sub/file"), f.path("file")).unwrap();
        assert_eq!(f.next(), changed(&["", "sub"]));
        fs::remove_file(f.path("file")).unwrap();
        assert_eq!(f.next(), changed(&[""]));
    }

    #[test]
    fn stops_reporting_folders_left_out_of_the_new_list() {
        let f = Fixture::watching(&["a", "b"]);

        assert!(f.watch(&["b"]).is_empty());

        fs::write(f.path("a/file"), "").unwrap();
        f.assert_quiet();
        fs::write(f.path("b/file"), "").unwrap();
        assert_eq!(f.next(), changed(&["b"]));
    }

    #[test]
    fn returns_folders_it_cannot_watch() {
        let f = Fixture::watching(&["a"]);

        assert_eq!(f.watch(&["a", "missing"]), ["missing"]);
    }

    #[test]
    fn watches_a_recreated_folder_and_the_folders_in_it_again() {
        let f = Fixture::watching(&["", "a", "a/b"]);
        fs::remove_dir_all(f.path("a")).unwrap();
        fs::create_dir_all(f.path("a/b")).unwrap();
        while f.events.recv_timeout(Duration::from_millis(500)).is_ok() {}

        fs::write(f.path("a/b/file"), "").unwrap();

        assert_eq!(f.next(), changed(&["a/b"]));
    }

    #[test]
    fn reports_a_renamed_folder_by_its_new_path() {
        let f = Fixture::watching(&["", "a"]);
        fs::rename(f.path("a"), f.path("b")).unwrap();
        assert_eq!(f.next(), changed(&[""]));
        assert!(f.watch(&["", "b"]).is_empty());

        fs::write(f.path("b/file"), "").unwrap();

        assert_eq!(f.next(), changed(&["b"]));
    }

    #[test]
    fn says_when_it_missed_changes() {
        let limit = fs::read_to_string("/proc/sys/fs/inotify/max_queued_events").unwrap();
        let limit: usize = limit.trim().parse().unwrap();
        let f = Fixture::watching(&[""]);

        let paused = f.watcher.0.folders.lock().unwrap();
        // Repeats of the same event in a row only take one place in the queue.
        for n in 0..2 * limit {
            fs::write(f.path(["a", "b"][n % 2]), "").unwrap();
        }
        drop(paused);

        while f.next() != Event::Missed {}
    }
}
