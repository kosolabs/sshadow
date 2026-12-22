#!/bin/zsh
#
# Runs the agent's tests from a Mac, in the Linux test server's image: they
# need Linux's own file system calls.

set -euo pipefail

cd "${0:a:h}"
target=aarch64-unknown-linux-musl
export CARGO_TARGET_AARCH64_UNKNOWN_LINUX_MUSL_RUNNER="container run --rm --volume $PWD/target:$PWD/target sshadow-test-server"

cargo fmt --check
cargo clippy --target "$target" --all-targets -- -D warnings
cargo test --target "$target" "$@"
