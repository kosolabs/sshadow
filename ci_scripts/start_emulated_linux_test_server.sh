#!/bin/zsh
#
# Runs the Linux test server in QEMU on 127.0.0.1:2249, for CI's Macs. They are
# VMs without nested virtualization, so they can't run containers, but QEMU can
# emulate a whole Linux machine in software. Needs passwordless sudo.

set -euo pipefail

VERSION=20261217-2695
SHA512=d9edec26f04bb196caa6d49e351be5b2b1e34db01cfb954b4a70da605b4c64e2128b7520c8ca25e226da2c504ca56c35df186c3ee62368aa62b5a615c283135c
IMAGE=debian-13-genericcloud-arm64-$VERSION.qcow2
CONFIG=${0:a:h}/linux_test_server
WORK=${RUNNER_TEMP:-/tmp}/linux-test-server

encoded() { base64 -i "$CONFIG/$1" | tr -d '\n' }

HOMEBREW_NO_AUTO_UPDATE=1 brew install --quiet qemu socat

mkdir -p "$WORK/seed"
cd "$WORK"
curl -sSfLO --retry 3 "https://cloud.debian.org/images/cloud/trixie/$VERSION/$IMAGE"
shasum -a 512 -c <<<"$SHA512  $IMAGE"

# The same setup as linux_test_server/Dockerfile.
cat >seed/user-data <<EOF
#cloud-config
ssh_deletekeys: false
ssh_genkeytypes: []
write_files:
- path: /etc/ssh/sshd_config.d/00-test.conf
  encoding: b64
  content: $(encoded sshd_config)
- path: /etc/ssh/ssh_host_ed25519_key
  encoding: b64
  permissions: '0600'
  content: $(encoded ssh_host_ed25519_key)
- path: /root/authorized_keys
  encoding: b64
  content: $(encoded authorized_keys)
runcmd:
- useradd --create-home --shell /bin/sh --password '*' test
- install -d -o test -g test /sandboxes
- install -d -o test -g test -m 700 /home/test/.ssh
- install -o test -g test -m 600 /root/authorized_keys /home/test/.ssh/
- systemctl disable --now ssh.socket
- systemctl restart ssh
- echo "SERVER_READY \$(hostname -I)" >/dev/console
- systemd-run sh -c 'journalctl --follow --unit ssh >/dev/console'
EOF
echo "instance-id: linux-test-server" >seed/meta-data
hdiutil makehybrid -quiet -ov -iso -joliet -default-volume-name cidata -o seed.iso seed

# QEMU runs as root to use macOS's VM networking. Its own port forwarding
# garbles and drops connections when all the tests connect at once.
touch console.log
sudo qemu-system-aarch64 -machine virt -cpu max,pauth-impdef=on \
    -accel tcg,thread=multi -smp 2 -m 1024 \
    -bios "$(brew --prefix)/share/qemu/edk2-aarch64-code.fd" \
    -drive "if=virtio,file=$IMAGE,cache=unsafe" \
    -drive if=virtio,file=seed.iso,format=raw,readonly=on \
    -device virtio-rng-pci \
    -netdev vmnet-shared,id=net -device virtio-net-pci,netdev=net \
    -display none -serial file:console.log -daemonize

deadline=$((SECONDS + 300))
until address=$(grep -aoE 'SERVER_READY [0-9.]+ ' console.log); do
    if ((SECONDS > deadline)); then
        cat console.log
        echo "❌ Linux test server didn't start"
        exit 1
    fi
    sleep 1
done
address=${${address#* }% }

# macOS's Local Network privacy stops the tests from connecting to the VM, but
# not root.
sudo -b socat TCP-LISTEN:2249,bind=127.0.0.1,reuseaddr,fork,backlog=512 \
    "TCP:$address:2248" </dev/null >socat.log 2>&1

echo "✅ Linux test server started on port 2249 after $SECONDS s"
