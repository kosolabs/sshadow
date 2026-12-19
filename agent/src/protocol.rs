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
    Swap { a: String, b: String },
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
    Ok(()),
    Error(Error),
}

impl From<Result<(), Error>> for Outcome {
    fn from(result: Result<(), Error>) -> Self {
        match result {
            Ok(()) => Outcome::Ok(()),
            Err(error) => Outcome::Error(error),
        }
    }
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
