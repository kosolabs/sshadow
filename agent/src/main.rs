mod protocol;
mod root;
mod watch;
mod watchdog;

use std::io::{self, BufRead, Write};
use std::process::ExitCode;
use std::sync::{Arc, Mutex};
use std::time::Duration;

use serde::Serialize;

use protocol::{Error, ErrorCode, Hello, Op, PROTOCOL_VERSION, Reply, Request, Response};
use root::{Root, relative};
use watch::Watcher;
use watchdog::Watchdog;

/// SSHadow pings several times in this long, so by then it's gone or the agent
/// is stuck.
const SILENCE_LIMIT: Duration = Duration::from_secs(120);

fn main() -> ExitCode {
    let Some(path) = std::env::args_os().nth(1) else {
        eprintln!("usage: sshadow-agent <root>");
        return ExitCode::FAILURE;
    };
    let watchdog = Watchdog::start(SILENCE_LIMIT, || std::process::exit(1));
    let root = match Root::open(&path) {
        Ok(root) => root,
        Err(error) => {
            eprintln!("Failed to open root {path:?}: {error}");
            return ExitCode::FAILURE;
        }
    };
    let heard = || watchdog.feed();
    match serve(&root, io::stdin().lock(), io::stdout(), heard) {
        Ok(()) => ExitCode::SUCCESS,
        Err(error) => {
            eprintln!("Failed to serve: {error}");
            ExitCode::FAILURE
        }
    }
}

fn serve(
    root: &Root,
    input: impl BufRead,
    output: impl Write + Send + 'static,
    heard: impl Fn(),
) -> io::Result<()> {
    let output = Arc::new(Mutex::new(output));
    let mut session = Session {
        root,
        watcher: None,
        output: output.clone(),
    };
    let hello = Hello {
        protocol: PROTOCOL_VERSION,
    };
    send(&output, &hello)?;
    for line in input.lines() {
        heard();
        let response = match serde_json::from_str::<Request>(&line?) {
            Ok(request) => Response {
                id: Some(request.id),
                outcome: session.perform(request.op).into(),
            },
            Err(error) => Response {
                id: None,
                outcome: Err(Error::new(ErrorCode::InvalidRequest, error)).into(),
            },
        };
        send(&output, &response)?;
    }
    Ok(())
}

struct Session<'a, W> {
    root: &'a Root,
    watcher: Option<Watcher>,
    output: Arc<Mutex<W>>,
}

impl<W: Write + Send + 'static> Session<'_, W> {
    fn perform(&mut self, op: Op) -> Result<Reply, Error> {
        match op {
            Op::Swap { a, b } => self.root.swap(&a, &b).map(|()| Reply::Done),
            Op::Ping => Ok(Reply::Done),
            Op::Watch { paths } => self.watch(paths),
        }
    }

    fn watch(&mut self, paths: Vec<String>) -> Result<Reply, Error> {
        for path in paths.iter().filter(|path| !path.is_empty()) {
            relative(path)?;
        }
        let watcher = match self.watcher.take() {
            Some(watcher) => watcher,
            None => {
                let output = self.output.clone();
                self.root.watcher(move |event| {
                    // Fails once the connection is gone, which ends the agent.
                    let _ = send(&output, &event);
                })?
            }
        };
        let unwatched = self.watcher.insert(watcher).watch(paths);
        Ok(Reply::Watching { unwatched })
    }
}

fn send(output: &Mutex<impl Write>, message: &impl Serialize) -> io::Result<()> {
    let mut output = output.lock().unwrap();
    serde_json::to_writer(&mut *output, message)?;
    output.write_all(b"\n")?;
    output.flush()
}

#[cfg(test)]
mod tests {
    use super::*;
    use serde_json::{Value, json};
    use std::fs;

    #[derive(Clone, Default)]
    struct Output(Arc<Mutex<Vec<u8>>>);

    impl Write for Output {
        fn write(&mut self, bytes: &[u8]) -> io::Result<usize> {
            self.0.lock().unwrap().write(bytes)
        }

        fn flush(&mut self) -> io::Result<()> {
            Ok(())
        }
    }

    fn exchange(requests: &[Value]) -> (tempfile::TempDir, Vec<Value>) {
        let dir = tempfile::tempdir().unwrap();
        fs::write(dir.path().join("a"), "A").unwrap();
        fs::write(dir.path().join("b"), "B").unwrap();
        let root = Root::open(dir.path()).unwrap();
        let input: String = requests.iter().map(|r| format!("{r}\n")).collect();

        let output = Output::default();
        serve(&root, input.as_bytes(), output.clone(), || ()).unwrap();

        let messages = output
            .0
            .lock()
            .unwrap()
            .split(|&byte| byte == b'\n')
            .filter(|line| !line.is_empty())
            .map(|line| serde_json::from_slice(line).unwrap())
            .collect();
        (dir, messages)
    }

    #[test]
    fn says_hello_first() {
        let (_dir, messages) = exchange(&[]);
        assert_eq!(messages, [json!({"protocol": 1})]);
    }

    #[test]
    fn answers_each_request_by_id() {
        let (dir, messages) = exchange(&[
            json!({"id": 1, "op": "swap", "a": "a", "b": "b"}),
            json!({"id": 2, "op": "swap", "a": "a", "b": "missing"}),
            json!({"id": 3, "op": "ping"}),
        ]);

        assert_eq!(messages[1], json!({"id": 1, "ok": null}));
        assert_eq!(messages[2]["id"], 2);
        assert_eq!(messages[2]["error"]["code"], "notFound");
        assert_eq!(messages[3], json!({"id": 3, "ok": null}));
        assert_eq!(fs::read_to_string(dir.path().join("a")).unwrap(), "B");
    }

    #[test]
    fn watch_answers_with_the_folders_it_cannot_watch() {
        let (_dir, messages) = exchange(&[
            json!({"id": 1, "op": "watch", "paths": ["", "missing"]}),
            json!({"id": 2, "op": "watch", "paths": ["../outside"]}),
        ]);

        assert_eq!(
            messages[1],
            json!({"id": 1, "ok": {"unwatched": ["missing"]}})
        );
        assert_eq!(messages[2]["error"]["code"], "invalidPath");
    }

    #[test]
    fn rejects_a_malformed_request_and_keeps_serving() {
        let (_dir, messages) = exchange(&[
            json!({"id": 1, "op": "unknown"}),
            json!({"id": 2, "op": "swap", "a": "a", "b": "b"}),
        ]);

        assert_eq!(messages[1]["id"], Value::Null);
        assert_eq!(messages[1]["error"]["code"], "invalidRequest");
        assert_eq!(messages[2], json!({"id": 2, "ok": null}));
    }
}
