mod protocol;
mod root;

use std::io::{self, BufRead, Write};
use std::process::ExitCode;

use serde::Serialize;

use protocol::{Error, ErrorCode, Hello, Op, PROTOCOL_VERSION, Request, Response};
use root::Root;

fn main() -> ExitCode {
    let Some(path) = std::env::args_os().nth(1) else {
        eprintln!("usage: sshadow-agent <root>");
        return ExitCode::FAILURE;
    };
    let root = match Root::open(&path) {
        Ok(root) => root,
        Err(error) => {
            eprintln!("Failed to open root {path:?}: {error}");
            return ExitCode::FAILURE;
        }
    };
    match serve(&root, io::stdin().lock(), io::stdout().lock()) {
        Ok(()) => ExitCode::SUCCESS,
        Err(error) => {
            eprintln!("Failed to serve: {error}");
            ExitCode::FAILURE
        }
    }
}

fn serve(root: &Root, input: impl BufRead, mut output: impl Write) -> io::Result<()> {
    let hello = Hello {
        protocol: PROTOCOL_VERSION,
    };
    send(&mut output, &hello)?;
    for line in input.lines() {
        let response = match serde_json::from_str::<Request>(&line?) {
            Ok(request) => Response {
                id: Some(request.id),
                outcome: perform(root, request.op).into(),
            },
            Err(error) => Response {
                id: None,
                outcome: Err(Error::new(ErrorCode::InvalidRequest, error)).into(),
            },
        };
        send(&mut output, &response)?;
    }
    Ok(())
}

fn perform(root: &Root, op: Op) -> Result<(), Error> {
    match op {
        Op::Swap { a, b } => root.swap(&a, &b),
    }
}

fn send(output: &mut impl Write, message: &impl Serialize) -> io::Result<()> {
    serde_json::to_writer(&mut *output, message)?;
    output.write_all(b"\n")?;
    output.flush()
}

#[cfg(test)]
mod tests {
    use super::*;
    use serde_json::{Value, json};
    use std::fs;

    fn exchange(requests: &[Value]) -> (tempfile::TempDir, Vec<Value>) {
        let dir = tempfile::tempdir().unwrap();
        fs::write(dir.path().join("a"), "A").unwrap();
        fs::write(dir.path().join("b"), "B").unwrap();
        let root = Root::open(dir.path()).unwrap();
        let input: String = requests.iter().map(|r| format!("{r}\n")).collect();

        let mut output = Vec::new();
        serve(&root, input.as_bytes(), &mut output).unwrap();

        let messages = output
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
        ]);

        assert_eq!(messages[1], json!({"id": 1, "ok": null}));
        assert_eq!(messages[2]["id"], 2);
        assert_eq!(messages[2]["error"]["code"], "notFound");
        assert_eq!(fs::read_to_string(dir.path().join("a")).unwrap(), "B");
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
