import base64
import os
import stat
from collections.abc import Iterator
from dataclasses import dataclass
from pathlib import Path, PurePosixPath

import paramiko
from paramiko.sftp import CMD_EXTENDED

REPO = Path(__file__).parent.parent
TEST_KEY = REPO / "TestKit" / "id_ed25519"
TEST_HOST_KEY = REPO / "TestKit" / "linux_test_server_host_key.pub"


@dataclass(frozen=True)
class RemotePath:
    """A path on the server, used like a `Path` but reached over SFTP."""

    sftp: paramiko.SFTPClient
    path: PurePosixPath

    def __str__(self) -> str:
        return str(self.path)

    def __truediv__(self, rel: str) -> "RemotePath":
        return RemotePath(self.sftp, self.path / rel)

    @property
    def name(self) -> str:
        return self.path.name

    @property
    def parent(self) -> "RemotePath":
        return RemotePath(self.sftp, self.path.parent)

    def exists(self) -> bool:
        try:
            self.sftp.stat(str(self))
        except FileNotFoundError:
            return False
        return True

    def is_dir(self) -> bool:
        return self.exists() and stat.S_ISDIR(self.lstat().st_mode)

    def is_symlink(self) -> bool:
        return stat.S_ISLNK(self.lstat().st_mode)

    def lstat(self) -> os.stat_result:
        return _stat_result(self.sftp.lstat(str(self)))

    def entries(self) -> Iterator[tuple["RemotePath", os.stat_result]]:
        """Everything in this folder, with attributes that don't follow links."""
        for attrs in self.sftp.listdir_attr(str(self)):
            yield self / attrs.filename, _stat_result(attrs)

    def read_bytes(self) -> bytes:
        with self.sftp.open(str(self), "rb") as f:
            f.prefetch()
            return f.read()

    def write_bytes(self, contents: bytes) -> None:
        with self.sftp.open(str(self), "wb") as f:
            f.set_pipelined(True)
            f.write(contents)

    def readlink(self) -> str:
        return self.sftp.readlink(str(self)) or ""

    def symlink_to(self, target: str) -> None:
        self.sftp.symlink(target, str(self))

    def mkdir(self, *, parents: bool = False, exist_ok: bool = False) -> None:
        if exist_ok and self.is_dir():
            return
        if parents and not self.parent.exists():
            self.parent.mkdir(parents=True)
        self.sftp.mkdir(str(self))

    def rename(self, target: "RemotePath") -> None:
        self.sftp.posix_rename(str(self), str(target))

    def unlink(self, missing_ok: bool = False) -> None:
        try:
            self.sftp.remove(str(self))
        except FileNotFoundError:
            if not missing_ok:
                raise

    def rmtree(self) -> None:
        for path, st in list(self.entries()):
            if stat.S_ISDIR(st.st_mode):
                path.rmtree()
            else:
                path.unlink()
        self.sftp.rmdir(str(self))

    def chmod(self, mode: int) -> None:
        self.sftp.chmod(str(self), mode)

    def set_mtime(self, mtime: int) -> None:
        """Set the modification time, of a link itself rather than its target.

        Paramiko has no call for OpenSSH's lsetstat, which doesn't follow links.
        """
        attrs = paramiko.SFTPAttributes()
        attrs.st_atime = attrs.st_mtime = mtime
        self.sftp._request(  # pyright: ignore[reportAttributeAccessIssue]
            CMD_EXTENDED, "lsetstat@openssh.com", str(self), attrs
        )


def read_public_key(path: Path) -> paramiko.PKey:
    kind, key, *_ = path.read_text().split()
    return paramiko.PKey.from_type_string(kind, base64.b64decode(key))


def _stat_result(attrs: paramiko.SFTPAttributes) -> os.stat_result:
    mode, size, mtime = attrs.st_mode or 0, attrs.st_size or 0, attrs.st_mtime or 0
    return os.stat_result((mode, 0, 0, 0, 0, 0, size, 0, mtime, 0))


class Server:
    """The server under test. The tests reach it only over SSH, as SSHadow does.

    Its host key has to be in ~/.ssh/known_hosts, or given as `host_key`.
    """

    def __init__(
        self,
        host: str,
        port: int,
        user: str,
        key: Path,
        root: str,
        host_key: paramiko.PKey | None = None,
    ):
        self.host = host
        self.port = port
        self.user = user
        self.key = key
        self.host_key = host_key
        self._client = self.connect()
        sftp = self._client.open_sftp()
        home = PurePosixPath(sftp.normalize("."))
        self.root = RemotePath(sftp, home / root)

    @classmethod
    def for_tests(cls, root: str = "/sandboxes/e2e") -> "Server":
        """The Linux test server, at the address the unit tests use too."""
        address = os.environ.get("SSHADOW_LINUX_TEST_SERVER", "127.0.0.1:2249")
        host, _, port = address.rpartition(":")
        host_key = read_public_key(TEST_HOST_KEY)
        return cls(host, int(port), "test", TEST_KEY, root, host_key)

    def connect(self) -> paramiko.SSHClient:
        client = paramiko.SSHClient()
        client.load_system_host_keys()
        if self.host_key:
            name = f"[{self.host}]:{self.port}"
            client.get_host_keys().add(name, self.host_key.get_name(), self.host_key)
        client.connect(
            self.host,
            self.port,
            self.user,
            key_filename=str(self.key),
            allow_agent=False,
            look_for_keys=False,
        )
        return client

    @property
    def fingerprint(self) -> str:
        """The host key's SHA256 fingerprint, as ssh-keygen prints it."""
        transport = self._client.get_transport()
        assert transport is not None
        return transport.get_remote_server_key().fingerprint

    def run(self, script: str) -> None:
        """Run `script` in the account's shell, and fail if it does."""
        _, stdout, stderr = self._client.exec_command(script)
        if status := stdout.channel.recv_exit_status():
            raise OSError(f"{script!r} exited with {status}: {stderr.read().decode()}")

    def empty_root(self) -> RemotePath:
        if self.root.exists():
            self.root.rmtree()
        self.root.mkdir(parents=True)
        return self.root

    def close(self) -> None:
        self._client.close()
