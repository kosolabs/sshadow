import ctypes
import plistlib
import re
import shutil
import subprocess
import time
from collections.abc import Callable, Generator
from datetime import datetime
from pathlib import Path
from typing import Any

import pytest

from impostor import Impostor
from logwatch import LogWatcher, msg
from proxy import Proxy
from server import REPO, TEST_KEY, RemotePath, Server
from sshadow import (
    PROFILE_NAME,
    App,
    Profiles,
    cloud_storage,
    create_profile,
    find_app,
    kept_folders,
    reset_settings,
    wait_for_removal,
)

PREDICATE = 'subsystem BEGINSWITH "com.kosolabs.SSHadow"'
LOG_DIR = REPO / "logs"
APPROVAL_PROFILE_NAME = "Test-E2E-Approval"
DOMAINS_PLIST = (
    Path.home()
    / "Library/Application Support/FileProvider/com.kosolabs.SSHadow.Extension/Domains.plist"
)
DEFAULT_DOMAIN = "NSFileProviderDomainDefaultIdentifier"


# From <sys/resource.h>.
IOPOL_TYPE_VFS_MATERIALIZE_DATALESS_FILES = 3
IOPOL_SCOPE_PROCESS = 0
IOPOL_MATERIALIZE_DATALESS_FILES_ON = 2


def pytest_configure(config: pytest.Config) -> None:
    # Reading File Provider files that aren't downloaded yet fails with EDEADLK
    # unless the process may materialize them, which background processes such
    # as CI runners may not by default.
    libc = ctypes.CDLL(None, use_errno=True)
    before = libc.getiopolicy_np(
        IOPOL_TYPE_VFS_MATERIALIZE_DATALESS_FILES, IOPOL_SCOPE_PROCESS
    )
    if libc.setiopolicy_np(
        IOPOL_TYPE_VFS_MATERIALIZE_DATALESS_FILES,
        IOPOL_SCOPE_PROCESS,
        IOPOL_MATERIALIZE_DATALESS_FILES_ON,
    ):
        raise OSError(ctypes.get_errno(), "setiopolicy_np failed")
    print(
        f"Dataless file materialization policy: {before} -> {IOPOL_MATERIALIZE_DATALESS_FILES_ON}"
    )


log_path = LOG_DIR / f"e2e-{datetime.now():%Y%m%d-%H%M%S}.log"
log_stream: subprocess.Popen[bytes] | None = None


def pytest_report_header(config: pytest.Config) -> str:
    return f"log: {log_path}"


def pytest_sessionstart(session: pytest.Session) -> None:
    """Record the session's log events to a log named for when it started."""
    global log_stream
    LOG_DIR.mkdir(exist_ok=True)
    with log_path.open("xb") as f:
        log_stream = subprocess.Popen(
            [
                "log",
                "stream",
                "--style",
                "ndjson",
                "--level",
                "debug",
                "--predicate",
                f'{PREDICATE} OR process == "logger"',
            ],
            stdout=f,
            stderr=subprocess.STDOUT,
        )
    deadline = time.monotonic() + 10
    while log_path.stat().st_size == 0 and time.monotonic() < deadline:
        time.sleep(0.1)


def pytest_sessionfinish(session: pytest.Session) -> None:
    if log_stream is not None:
        log_stream.terminate()
        try:
            log_stream.wait(timeout=5)
        except subprocess.TimeoutExpired:
            log_stream.kill()


def pytest_runtest_logstart(nodeid: str, location: tuple[str, int | None, str]) -> None:
    subprocess.run(["logger", f"e2e start: {nodeid}"], check=True)


test_outcomes: dict[str, str] = {}


def pytest_runtest_logreport(report: pytest.TestReport) -> None:
    if not report.passed and report.nodeid not in test_outcomes:
        test_outcomes[report.nodeid] = f"{report.outcome} in {report.when}"


def pytest_runtest_logfinish(
    nodeid: str, location: tuple[str, int | None, str]
) -> None:
    outcome = test_outcomes.pop(nodeid, "passed")
    subprocess.run(["logger", f"e2e finish ({outcome}): {nodeid}"], check=True)


@pytest.fixture
def logs() -> Generator[LogWatcher]:
    watcher = LogWatcher(PREDICATE)
    yield watcher
    watcher.close()


@pytest.fixture(scope="session")
def key(tmp_path_factory: pytest.TempPathFactory) -> Path:
    key = tmp_path_factory.mktemp("key") / "id_ed25519"
    shutil.copy(TEST_KEY, key)
    return key.resolve()


@pytest.fixture(scope="session")
def server() -> Generator[Server]:
    server = Server.for_tests()
    yield server
    server.close()


@pytest.fixture(scope="session")
def app(key: Path, server: Server) -> Generator[App]:
    app = App(find_app())
    if app.started() is not None:
        pytest.fail("SSHadow is already running. Quit it and rerun.", pytrace=False)
    app.make_only_copy()
    app.backdate()
    watcher = LogWatcher(PREDICATE)
    try:
        launch(app, watcher, key)
        delete_leftover_profiles(app, watcher)
        reset_settings(app, watcher)
        approve_file_provider(app, watcher, key, server)
    except BaseException as e:
        # Teardown doesn't run when setup fails.
        if app.started() is not None:
            app.kill()
        if isinstance(e, (RuntimeError, TimeoutError)):
            pytest.fail(str(e), pytrace=False)
        raise
    finally:
        watcher.close()
    yield app
    if app.started() is not None:
        app.quit()


def launch(app: App, logs: LogWatcher, key: Path) -> None:
    app.launch(files=[key])
    logs.expect_all(
        [
            msg("^Test commands enabled$"),
            msg(rf"^Started from {re.escape(str(app.path))}/? "),
        ]
    )
    logs.expect(msg(rf"^Opened file: {re.escape(str(key))}$"))


def delete_leftover_profiles(app: App, logs: LogWatcher) -> None:
    """Delete the test profiles an interrupted run left behind."""
    app.send("delete-all", prefix=PROFILE_NAME)
    logs.expect(msg(r"^Deleted \d+ profiles named "), timeout=60)
    for folder in kept_folders(f"{PROFILE_NAME}*"):
        shutil.rmtree(folder)
    root = cloud_storage(PROFILE_NAME)
    for leftover in root.parent.glob(f"{root.name}*"):
        wait_for_removal(leftover)


def read_domains() -> dict[str, Any]:
    try:
        with DOMAINS_PLIST.open("rb") as f:
            return plistlib.load(f)
    except FileNotFoundError:
        return {}
    except PermissionError as e:
        raise RuntimeError(
            f"Can't read {DOMAINS_PLIST}. Give the terminal running the tests Full Disk Access."
        ) from e


def domain_named(name: str, timeout: float = 30) -> str:
    deadline = time.monotonic() + timeout
    while time.monotonic() < deadline:
        for identifier, domain in read_domains().items():
            if identifier != DEFAULT_DOMAIN and domain.get("DisplayName") == name:
                return identifier
        time.sleep(0.5)
    raise TimeoutError(f"no File Provider domain named {name} within {timeout}s")


def approve_file_provider(
    app: App, logs: LogWatcher, key: Path, server: Server
) -> None:
    """Approve SSHadow's File Provider, as clicking Enable in Finder does.

    A new File Provider's domains stay disabled until the user clicks Enable
    in Finder, which is only needed once. There's no API for it, so enable a
    throwaway domain in fileproviderd's settings and restart it.
    """
    if read_domains().get(DEFAULT_DOMAIN, {}).get("Enabled"):
        return

    create_profile(app, logs, APPROVAL_PROFILE_NAME, key, server)
    app.send("enable", name=APPROVAL_PROFILE_NAME)
    domain = domain_named(APPROVAL_PROFILE_NAME)
    for key_path in (f"{domain}.Enabled", f"{DEFAULT_DOMAIN}.Enabled"):
        subprocess.run(
            ["plutil", "-replace", key_path, "-bool", "YES", DOMAINS_PLIST], check=True
        )
    # SIGKILL so fileproviderd can't save its old settings over the change.
    # launchd starts it again on demand.
    subprocess.run(["killall", "-KILL", "fileproviderd"], check=True)
    logs.expect(
        msg(rf"Profile enabled: .*\bname: {APPROVAL_PROFILE_NAME}\b"), timeout=60
    )

    app.send("delete", name=APPROVAL_PROFILE_NAME)
    logs.expect(msg(rf"Profile deleted: .*\bname: {APPROVAL_PROFILE_NAME}\b"))


@pytest.fixture
def remote(server: Server) -> RemotePath:
    """The profile's directory on the test server, emptied."""
    return server.empty_root()


@pytest.fixture
def profiles(
    app: App, logs: LogWatcher, remote: RemotePath, key: Path, server: Server
) -> Generator[Profiles]:
    profiles = Profiles(app, logs, key, server)
    yield profiles
    exited = app.started() is None
    if exited:
        launch(app, logs, key)
    try:
        profiles.delete_all()
    finally:
        if exited:
            pytest.fail("SSHadow exited during the test", pytrace=False)


@pytest.fixture
def relaunch_app(
    app: App, logs: LogWatcher, key: Path, profiles: Profiles
) -> Generator[Callable[[], None]]:
    yield lambda: launch(app, logs, key)
    if app.started() is None:
        launch(app, logs, key)


@pytest.fixture
def profile(profiles: Profiles) -> str:
    """Create a profile for the test server, and delete it afterwards."""
    return profiles.create(PROFILE_NAME)


@pytest.fixture
def proxy(server: Server) -> Generator[Proxy]:
    """A proxy in front of the test server, for simulating network failures."""
    proxy = Proxy((server.host, server.port))
    yield proxy
    proxy.close()


@pytest.fixture
def impostor(server: Server) -> Generator[Impostor]:
    """A second SSH server for the same files, with its own host key."""
    impostor = Impostor(server)
    yield impostor
    impostor.close()


@pytest.fixture
def proxied_profile(proxy: Proxy, profiles: Profiles) -> Generator[str]:
    """Create a profile that reaches the test server through `proxy`."""
    yield profiles.create(PROFILE_NAME, port=proxy.port)
    proxy.rate = None
    proxy.restore()
