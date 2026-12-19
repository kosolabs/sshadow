#!/bin/zsh
#
# Xcode Cloud runs this after cloning. The app target builds the server agent,
# which needs Rust.

set -euo pipefail

"${0:a:h}/install_rust.sh"
