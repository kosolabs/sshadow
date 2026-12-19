#!/bin/zsh
#
# Builds the agent for each server platform SSHadow supports and writes it,
# gzipped, to <output dir>/<uname -s>-<uname -m>.gz. The Xcode app target runs
# this to bundle the agents.
#
# Only Debug builds include the macOS agent, for development and tests against
# the local test server. Apple's notary service inspects it inside the gzip and
# requires a Developer ID signature with the hardened runtime, and the App Store
# would require the sandbox, which would stop it reading the server's files.

set -euo pipefail

cd "${0:a:h}"
output="$1"

if ! command -v cargo >/dev/null; then
  source "$HOME/.cargo/env"
fi

# Xcode's deployment target is the app's, which would stop the macOS agent from
# running on older servers.
unset MACOSX_DEPLOYMENT_TARGET

# The binaries embed source paths. Mapping them to fixed prefixes makes builds
# on different machines byte-identical, so servers see one agent per version.
sysroot="$(rustc --print sysroot)"
commit="$(rustc -vV | sed -n 's/^commit-hash: //p')"
remap=(
  --remap-path-prefix="${CARGO_HOME:-$HOME/.cargo}=/cargo"
  --remap-path-prefix="$sysroot/lib/rustlib/src/rust=/rustc/$commit"
)

platforms=(
  Linux-x86_64 x86_64-unknown-linux-musl
  Linux-aarch64 aarch64-unknown-linux-musl
)
if [[ "${CONFIGURATION:-Debug}" == Debug ]]; then
  platforms+=(Darwin-arm64 aarch64-apple-darwin)
fi

rm -rf "$output"
mkdir -p "$output"
for platform target in $platforms; do
  flags=($remap)
  # Apple's linker hashes the object files' paths into the binary's UUID
  # unless it leaves out debug info.
  [[ "$target" == *-apple-* ]] && flags+=(-C link-arg=-Wl,-S)
  RUSTFLAGS="${flags[*]}" cargo build --release --locked --quiet --target "$target"
  gzip -9 -n -c "target/$target/release/sshadow-agent" >"$output/$platform.gz"
done
