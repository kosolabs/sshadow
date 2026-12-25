use serde::{Deserialize, Serialize};

pub const PROTOCOL_VERSION: u32 = 1;

#[derive(Serialize)]
pub struct Hello {
    pub protocol: u32,
}

#[derive(Deserialize)]
pub struct Request {
    pub id: u64,
    #[serde(flatten)]
    pub op: Op,
}

#[derive(Deserialize)]
#[serde(tag = "op", rename_all = "camelCase")]
pub enum Op {
    Swap {
        a: String,
        b: String,
    },
    /// Shows that both sides are still there.
    Ping,
    /// Replaces the folders being watched. "" is the root.
    Watch {
        paths: Vec<String>,
    },
}

#[derive(Serialize)]
pub struct Response {
    pub id: Option<u64>,
    #[serde(flatten)]
    pub outcome: Outcome,
}

#[derive(Serialize)]
#[serde(rename_all = "camelCase")]
pub enum Outcome {
    Ok(Reply),
    Error(Error),
}

#[derive(Serialize)]
#[serde(untagged)]
pub enum Reply {
    Done,
    Watching { unwatched: Vec<String> },
}

impl From<Result<Reply, Error>> for Outcome {
    fn from(result: Result<Reply, Error>) -> Self {
        match result {
            Ok(reply) => Outcome::Ok(reply),
            Err(error) => Outcome::Error(error),
        }
    }
}

/// Sent whenever it happens, between responses.
#[derive(Serialize, Debug, PartialEq)]
#[serde(tag = "event", rename_all = "camelCase")]
pub enum Event {
    /// The contents of these folders changed.
    Changed { paths: Vec<String> },
    /// Changes happened that can't be told apart.
    Missed,
}

#[derive(Serialize, Debug)]
pub struct Error {
    pub code: ErrorCode,
    pub message: String,
}

#[derive(Serialize, Debug, PartialEq)]
#[serde(rename_all = "camelCase")]
pub enum ErrorCode {
    InvalidRequest,
    InvalidPath,
    NotFound,
    Unsupported,
    Io,
}

impl Error {
    pub fn new(code: ErrorCode, message: impl ToString) -> Self {
        Error {
            code,
            message: message.to_string(),
        }
    }
}
