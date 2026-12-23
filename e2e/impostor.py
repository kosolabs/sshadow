import io
import select
import socket
import threading

import paramiko
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey
from cryptography.hazmat.primitives.serialization import (
    Encoding,
    NoEncryption,
    PrivateFormat,
)
from paramiko.common import AUTH_SUCCESSFUL, OPEN_SUCCEEDED

from server import Server


class Impostor:
    """An SSH server with its own host key that relays SFTP to the test server.

    To SSHadow it looks like the test server, except for its host key.
    """

    def __init__(self, server: Server, port: int = 0):
        self._server = server
        self._key = _new_host_key()
        self._connections = 0
        self._authenticated = threading.Event()
        self._transports: list[paramiko.Transport] = []
        self._listener = socket.create_server(("127.0.0.1", port))
        self.port: int = self._listener.getsockname()[1]
        threading.Thread(target=self._accept_loop, daemon=True).start()

    @property
    def fingerprint(self) -> str:
        return self._key.fingerprint

    def connections(self) -> int:
        return self._connections

    def authenticated(self) -> bool:
        return self._authenticated.is_set()

    def close(self) -> None:
        self._listener.close()
        for transport in self._transports:
            transport.close()

    def _accept_loop(self) -> None:
        while True:
            try:
                client, _ = self._listener.accept()
            except OSError:
                return
            self._connections += 1
            transport = paramiko.Transport(client)
            transport.add_server_key(self._key)
            self._transports.append(transport)
            try:
                transport.start_server(
                    event=threading.Event(),
                    server=_Relay(self._server, self._authenticated),
                )
            except (paramiko.SSHException, OSError):
                transport.close()


class _Relay(paramiko.ServerInterface):
    def __init__(self, server: Server, authenticated: threading.Event):
        self._server = server
        self._authenticated = authenticated

    def get_allowed_auths(self, username: str) -> str:
        return "publickey"

    def check_auth_publickey(self, username: str, key: paramiko.PKey) -> int:
        self._authenticated.set()
        return AUTH_SUCCESSFUL

    def check_channel_request(self, kind: str, chanid: int) -> int:
        return OPEN_SUCCEEDED

    def check_channel_subsystem_request(
        self, channel: paramiko.Channel, name: str
    ) -> bool:
        threading.Thread(target=self._relay, args=(channel, name), daemon=True).start()
        return True

    def _relay(self, channel: paramiko.Channel, subsystem: str) -> None:
        client = self._server.connect()
        transport = client.get_transport()
        assert transport is not None
        upstream = transport.open_session()
        upstream.invoke_subsystem(subsystem)
        peers = {channel: upstream, upstream: channel}
        try:
            while True:
                for source in select.select(list(peers), [], [])[0]:
                    data = source.recv(65536)
                    if not data:
                        return
                    peers[source].sendall(data)
        except OSError:
            pass
        finally:
            channel.close()
            client.close()


def _new_host_key() -> paramiko.PKey:
    pem = Ed25519PrivateKey.generate().private_bytes(
        Encoding.PEM, PrivateFormat.OpenSSH, NoEncryption()
    )
    return paramiko.Ed25519Key.from_private_key(io.StringIO(pem.decode()))
