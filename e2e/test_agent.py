from collections.abc import Generator

import pytest

from logwatch import LogWatcher, msg
from proxy import Proxy
from server import RemotePath, Server
from sshadow import PROFILE_NAME, App, Profiles, enable, named
from tree import File, Tree, make_tree, wait_for, wait_for_tree

WATCHING = msg(r"^Agent watching: [1-9]")
RESTARTING = msg(r"^Agent restarting in ")


@pytest.fixture
def agent_profile(proxy: Proxy, profiles: Profiles) -> str:
    """Create a profile that uses the server agent and goes through `proxy`."""
    return profiles.create(PROFILE_NAME, port=proxy.port, uses_agent=True)


class AgentProcess:
    """The agent that the profile runs on the server."""

    def __init__(self, server: Server):
        self.server = server

    def signal(self, name: str) -> None:
        # The brackets keep the pattern from matching the shell that runs this.
        self.server.run(f"pkill -{name} -f '[s]shadow/agent-.*{self.server.root}'")


@pytest.fixture
def agent(server: Server) -> AgentProcess:
    return AgentProcess(server)


@pytest.fixture
def hung_agent(agent: AgentProcess) -> Generator[AgentProcess]:
    """An agent to stop with SIGSTOP, which it can't exit from by itself."""
    yield agent
    agent.signal("KILL")


def test_server_changes_appear_without_polling(
    app: App, logs: LogWatcher, agent_profile: str, remote: RemotePath
) -> None:
    local = enable(app, logs, agent_profile)
    logs.expect(WATCHING, timeout=30)

    make_tree(remote, {"edited.txt": File(b"first\n"), "deleted.txt": File(b"first\n")})
    wait_for(
        lambda: "" if (local / "deleted.txt").exists() else "missing",
        on_poll=logs.check,
    )

    make_tree(remote, {"edited.txt": File(b"second version\n")})
    (remote / "deleted.txt").unlink()
    tree: Tree = {"edited.txt": File(b"second version\n")}
    wait_for_tree(local, tree, on_poll=logs.check)

    tree = {"edited.txt": File(b"from the Mac\n")}
    (local / "edited.txt").write_bytes(b"from the Mac\n")
    wait_for_tree(remote, tree, on_poll=logs.check)


def test_agent_starts_again_after_reconnecting(
    app: App, logs: LogWatcher, proxy: Proxy, agent_profile: str, remote: RemotePath
) -> None:
    local = enable(app, logs, agent_profile)
    logs.expect(WATCHING, timeout=30)

    proxy.drop()
    logs.expect(msg(rf"^Agent started: .*{named(agent_profile)}"), timeout=30)
    logs.expect(WATCHING, timeout=30)

    tree: Tree = {"after.txt": File(b"after reconnecting\n")}
    make_tree(remote, tree)
    wait_for_tree(local, tree, on_poll=logs.check)


def test_killed_agent_is_restarted(
    app: App,
    logs: LogWatcher,
    agent_profile: str,
    agent: AgentProcess,
    remote: RemotePath,
) -> None:
    local = enable(app, logs, agent_profile)
    logs.expect(WATCHING, timeout=30)

    agent.signal("KILL")
    logs.expect(RESTARTING)
    logs.expect(WATCHING, timeout=30)

    tree: Tree = {"after.txt": File(b"after a restart\n")}
    make_tree(remote, tree)
    wait_for_tree(local, tree, on_poll=logs.check)


def test_edit_made_while_the_agent_hangs_is_uploaded(
    app: App,
    logs: LogWatcher,
    agent_profile: str,
    hung_agent: AgentProcess,
    remote: RemotePath,
) -> None:
    make_tree(remote, {"notes.txt": File(b"first\n")})
    local = enable(app, logs, agent_profile)
    logs.expect(WATCHING, timeout=30)
    wait_for_tree(local, {"notes.txt": File(b"first\n")}, on_poll=logs.check)

    hung_agent.signal("STOP")
    (local / "notes.txt").write_bytes(b"from the Mac\n")

    logs.expect(RESTARTING, timeout=60)
    logs.expect(WATCHING, timeout=30)
    tree: Tree = {"notes.txt": File(b"from the Mac\n")}
    wait_for_tree(remote, tree, timeout=60, on_poll=logs.check)
