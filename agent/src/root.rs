use std::io;
use std::os::fd::OwnedFd;
use std::path::{Component, Path, PathBuf};

use rustix::fs::{Mode, OFlags, RenameFlags, open, renameat_with};
use rustix::io::Errno;

use crate::protocol::{Error, ErrorCode, Event};
use crate::watch::Watcher;

pub struct Root {
    path: PathBuf,
    fd: OwnedFd,
}

impl Root {
    pub fn open(path: impl AsRef<Path>) -> io::Result<Root> {
        let flags = OFlags::RDONLY | OFlags::DIRECTORY | OFlags::CLOEXEC;
        let fd = open(path.as_ref(), flags, Mode::empty())?;
        Ok(Root {
            path: path.as_ref().to_path_buf(),
            fd,
        })
    }

    pub fn watcher(&self, report: impl FnMut(Event) + Send + 'static) -> Result<Watcher, Error> {
        Watcher::start(self.path.clone(), report)
            .map_err(|error| Error::new(ErrorCode::Unsupported, format!("watch: {error}")))
    }

    pub fn swap(&self, a: &str, b: &str) -> Result<(), Error> {
        let (a, b) = (relative(a)?, relative(b)?);
        renameat_with(&self.fd, a, &self.fd, b, RenameFlags::EXCHANGE)
            .map_err(|errno| error(errno, format!("swap {a:?} and {b:?}")))
    }
}

pub fn relative(path: &str) -> Result<&Path, Error> {
    let path = Path::new(path);
    let is_relative = !path.as_os_str().is_empty()
        && path.components().all(|c| matches!(c, Component::Normal(_)));
    if is_relative {
        Ok(path)
    } else {
        Err(Error::new(
            ErrorCode::InvalidPath,
            format!("{path:?} is not a path inside the root"),
        ))
    }
}

fn error(errno: Errno, action: String) -> Error {
    let unsupported = [
        Errno::INVAL,
        Errno::NOSYS,
        Errno::NOTSUP,
        Errno::OPNOTSUPP,
        Errno::XDEV,
    ];
    let code = if errno == Errno::NOENT {
        ErrorCode::NotFound
    } else if unsupported.contains(&errno) {
        ErrorCode::Unsupported
    } else {
        ErrorCode::Io
    };
    Error::new(code, format!("{action}: {errno}"))
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::fs;
    use tempfile::TempDir;

    fn root() -> (TempDir, Root) {
        let dir = tempfile::tempdir().unwrap();
        let root = Root::open(dir.path()).unwrap();
        (dir, root)
    }

    #[test]
    fn swap_exchanges_files() {
        let (dir, root) = root();
        fs::write(dir.path().join("a"), "A").unwrap();
        fs::create_dir(dir.path().join("sub")).unwrap();
        fs::write(dir.path().join("sub/b"), "B").unwrap();

        root.swap("a", "sub/b").unwrap();

        assert_eq!(fs::read_to_string(dir.path().join("a")).unwrap(), "B");
        assert_eq!(fs::read_to_string(dir.path().join("sub/b")).unwrap(), "A");
    }

    #[test]
    fn swap_exchanges_folders() {
        let (dir, root) = root();
        fs::create_dir_all(dir.path().join("a/only-in-a")).unwrap();
        fs::create_dir_all(dir.path().join("b/only-in-b")).unwrap();

        root.swap("a", "b").unwrap();

        assert!(dir.path().join("a/only-in-b").exists());
        assert!(dir.path().join("b/only-in-a").exists());
    }

    #[test]
    fn swap_with_missing_path_is_not_found() {
        let (dir, root) = root();
        fs::write(dir.path().join("a"), "A").unwrap();

        let error = root.swap("a", "missing").unwrap_err();

        assert_eq!(error.code, ErrorCode::NotFound);
        assert_eq!(fs::read_to_string(dir.path().join("a")).unwrap(), "A");
    }

    #[test]
    fn paths_must_stay_inside_the_root() {
        let (_dir, root) = root();
        for path in ["", "/etc/passwd", "../a", "a/../../b", "./a"] {
            let error = root.swap(path, "b").unwrap_err();
            assert_eq!(error.code, ErrorCode::InvalidPath, "{path:?}");
        }
    }
}
