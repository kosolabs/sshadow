import hashlib
import os
import shutil
import stat
import time
from collections.abc import Callable, Iterable, Sequence
from concurrent.futures import Future, ThreadPoolExecutor
from dataclasses import dataclass, replace
from pathlib import Path

from server import RemotePath


@dataclass(frozen=True)
class File:
    contents: bytes
    mode: int | None = None
    mtime: int | None = None


@dataclass(frozen=True)
class Dir:
    mode: int | None = None
    mtime: int | None = None


@dataclass(frozen=True)
class Link:
    target: str
    mtime: int | None = None


Entry = File | Dir | Link
Tree = dict[str, Entry]

# A folder on the Mac or on the server.
Root = Path | RemotePath


@dataclass(frozen=True)
class Write:
    path: str
    entry: File | Link


@dataclass(frozen=True)
class Move:
    src: str
    dst: str


@dataclass(frozen=True)
class Delete:
    path: str


@dataclass(frozen=True)
class SetAttrs:
    path: str
    mode: int | None = None
    mtime: int | None = None


Edit = Write | Move | Delete | SetAttrs

IGNORED = {".Trash", ".DS_Store", ".sshadow"}


def make_tree(root: Root, tree: Tree) -> None:
    for rel, e in sorted(tree.items()):
        path = root / rel
        path.parent.mkdir(parents=True, exist_ok=True)
        match e:
            case Dir():
                path.mkdir(exist_ok=True)
            case Link(target):
                path.symlink_to(target)
            case File(contents):
                path.write_bytes(contents)
    for rel, e in sorted(tree.items(), reverse=True):
        set_attrs(root / rel, None if isinstance(e, Link) else e.mode, e.mtime)


def set_attrs(path: Root, mode: int | None, mtime: int | None) -> None:
    if mode is not None:
        path.chmod(mode)
    if mtime is None:
        return
    if isinstance(path, RemotePath):
        path.set_mtime(mtime)
    else:
        os.utime(path, (mtime, mtime), follow_symlinks=False)


def apply_edits(root: Root, edits: Sequence[Edit]) -> None:
    for e in edits:
        match e:
            case Write(path, entry):
                target = root / path
                if isinstance(entry, Link):
                    target.unlink(missing_ok=True)
                    target.symlink_to(entry.target)
                    set_attrs(target, None, entry.mtime)
                else:
                    target.write_bytes(entry.contents)
                    set_attrs(target, entry.mode, entry.mtime)
            case Move(src, dst):
                (root / src).rename(root / dst)  # pyright: ignore[reportArgumentType]
            case Delete(path):
                target = root / path
                if not target.is_dir() or target.is_symlink():
                    target.unlink()
                elif isinstance(target, RemotePath):
                    target.rmtree()
                else:
                    shutil.rmtree(target)
            case SetAttrs(path, mode, mtime):
                set_attrs(root / path, mode, mtime)


def edit_tree(tree: Tree, edits: Sequence[Edit]) -> Tree:
    tree = dict(tree)
    for e in edits:
        match e:
            case Write(path, entry):
                tree[path] = entry
            case Move(src, dst):
                for rel in subtree(tree, src):
                    tree[dst + rel.removeprefix(src)] = tree.pop(rel)
            case Delete(path):
                for rel in subtree(tree, path):
                    del tree[rel]
            case SetAttrs(path, mode, mtime):
                changes = {"mode": mode, "mtime": mtime}
                tree[path] = replace(
                    tree[path], **{k: v for k, v in changes.items() if v is not None}
                )
    return tree


def subtree(tree: Tree, path: str) -> list[str]:
    return [rel for rel in tree if rel == path or rel.startswith(path + "/")]


def read_tree(root: Root) -> Tree:
    """Read every file under `root`, which downloads File Provider items.

    Reads the Mac's files in parallel, since File Provider takes over half a
    second to download each one but downloads several at once.
    """
    entries: dict[str, Entry | tuple[Future[bytes], int, int]] = {}
    folders: list[tuple[str, Root]] = [("", root)]
    with ThreadPoolExecutor(max_workers=16) as pool:
        while folders:
            base, folder = folders.pop()
            for path, st in list_folder(folder):
                if path.name in IGNORED:
                    continue
                rel = base + path.name
                mode, mtime = stat.S_IMODE(st.st_mode), int(st.st_mtime)
                if stat.S_ISLNK(st.st_mode):
                    e = Link(str(path.readlink()), mtime)
                elif stat.S_ISDIR(st.st_mode):
                    e = Dir(mode, mtime)
                    folders.append((rel + "/", path))
                elif isinstance(path, RemotePath):
                    e = File(path.read_bytes(), mode, mtime)
                else:
                    e = (pool.submit(path.read_bytes), mode, mtime)
                entries[rel] = e
        return {
            rel: File(e[0].result(), e[1], e[2]) if isinstance(e, tuple) else e
            for rel, e in entries.items()
        }


def list_folder(folder: Root) -> Iterable[tuple[Root, os.stat_result]]:
    if isinstance(folder, RemotePath):
        return folder.entries()
    return [(path, path.lstat()) for path in folder.iterdir()]


def same_mode(actual: int | None, expected: int | None) -> bool:
    if expected is None:
        return True
    return actual is not None and (actual & 0o700) == (expected & 0o700)


def matches(actual: Entry, expected: Entry) -> bool:
    if expected.mtime not in (None, actual.mtime):
        return False
    match actual, expected:
        case File(), File():
            return actual.contents == expected.contents and same_mode(
                actual.mode, expected.mode
            )
        case Dir(), Dir():
            return same_mode(actual.mode, expected.mode)
        case Link(), Link():
            return actual.target == expected.target
        case _:
            return False


def describe(e: Entry) -> str:
    match e:
        case File(contents, mode, mtime):
            digest = hashlib.sha256(contents).hexdigest()[:8]
            desc = f"file ({len(contents)} bytes, sha256 {digest})"
        case Dir(mode, mtime):
            desc = "directory"
        case Link(target, mtime):
            desc, mode = f"symlink -> {target}", None
    if mode is not None:
        desc += f", mode {mode:o}"
    if mtime is not None:
        desc += f", mtime {time.strftime('%Y-%m-%d %H:%M:%S', time.localtime(mtime))}"
    return desc


def diff_trees(actual: Tree, expected: Tree) -> str:
    lines = [f"missing: {p}" for p in sorted(expected.keys() - actual.keys())]
    lines += [f"unexpected: {p}" for p in sorted(actual.keys() - expected.keys())]
    lines += [
        f"differs: {p}: {describe(actual[p])}; expected {describe(expected[p])}"
        for p in sorted(expected.keys() & actual.keys())
        if not matches(actual[p], expected[p])
    ]
    return "\n".join(lines)


def wait_for_tree(
    root: Root,
    expected: Tree,
    *,
    timeout: float = 30,
    interval: float = 0.1,
    on_poll: Callable[[], None] = lambda: None,
) -> None:
    deadline = time.monotonic() + timeout
    while True:
        on_poll()
        try:
            actual = read_tree(root) if root.is_dir() else {}
            diff = diff_trees(actual, expected)
        except OSError as e:
            # Items can change while being read, e.g. File Provider replacing
            # one gives ESTALE, so retry until the deadline.
            diff = f"error reading tree: {e}"
        if not diff:
            return
        if time.monotonic() >= deadline:
            raise AssertionError(f"{root} did not match within {timeout}s:\n{diff}")
        time.sleep(interval)


def wait_for(
    check: Callable[[], str],
    *,
    timeout: float = 30,
    interval: float = 0.1,
    on_poll: Callable[[], None] = lambda: None,
) -> None:
    """Wait for `check` to return an empty string, or fail with what it last returned."""
    deadline = time.monotonic() + timeout
    while True:
        on_poll()
        try:
            problem = check()
        except OSError as e:
            problem = f"error: {e}"
        if not problem:
            return
        if time.monotonic() >= deadline:
            raise AssertionError(f"not done within {timeout}s:\n{problem}")
        time.sleep(interval)
