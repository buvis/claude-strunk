#!/usr/bin/env python3
"""Deliver file-specific strunk guidance once to each Claude agent."""

try:
    import fcntl
except ImportError:  # pragma: no cover - used on Windows
    import msvcrt
from contextlib import contextmanager
import hashlib
import json
import os
import pathlib
import stat
import sys
import tempfile


SKILLS_BY_EXT = {
    ".py": ("python-patterns",),
    ".pyi": ("python-patterns",),
    ".rs": ("rust-patterns",),
    ".sh": ("shell-patterns",),
    ".bash": ("shell-patterns",),
    ".svelte": ("frontend-patterns", "web-patterns"),
    ".css": ("web-patterns",),
    ".html": ("web-patterns",),
    ".vue": ("web-patterns",),
}

TEST_EXTRAS_BY_EXT = {
    ".py": ("python-testing",),
    ".pyi": ("python-testing",),
    ".rs": ("rust-testing",),
    ".svelte": ("e2e-testing",),
    ".css": ("e2e-testing",),
    ".html": ("e2e-testing",),
    ".vue": ("e2e-testing",),
}

FILE_TOOLS = {"Read", "Edit", "Write", "MultiEdit"}


def is_test_path(file_path: str) -> bool:
    path = file_path.replace("\\", "/")
    parts = path.split("/")
    name = parts[-1].lower()
    return (
        any(part.lower() in {"test", "tests"} for part in parts[:-1])
        or (name.startswith("test_") and name.endswith(".py"))
        or (name.endswith("_test.py") or name.endswith("_test.rs"))
    )


def skills_for_path(file_path: str) -> tuple[str, ...]:
    suffix = pathlib.PurePath(file_path.replace("\\", "/")).suffix.lower()
    skills = list(SKILLS_BY_EXT.get(suffix, ()))
    if is_test_path(file_path):
        for skill in TEST_EXTRAS_BY_EXT.get(suffix, ()):
            if skill not in skills:
                skills.append(skill)
    return tuple(skills)


def state_directory() -> pathlib.Path:
    plugin_data = os.environ.get("CLAUDE_PLUGIN_DATA")
    if plugin_data:
        return pathlib.Path(plugin_data) / "strunk-delivery"

    get_uid = getattr(os, "getuid", None)
    if get_uid is None:
        user_key = hashlib.sha256(os.environ.get("USERNAME", "unknown").encode()).hexdigest()[:16]
    else:
        user_key = str(get_uid())
    directory = pathlib.Path(tempfile.gettempdir()) / f"strunk-delivery-{user_key}"
    directory.mkdir(mode=0o700, parents=True, exist_ok=True)
    info = directory.stat()
    if not stat.S_ISDIR(info.st_mode) or (get_uid is not None and info.st_uid != get_uid()):
        raise OSError("private state directory is not owned by this user")
    directory.chmod(0o700)
    return directory


def skill_body(skill: str) -> str:
    path = pathlib.Path(__file__).parent.parent / "skills" / skill / "SKILL.md"
    lines = path.read_text(encoding="utf-8").splitlines(keepends=True)
    if not lines or lines[0].rstrip("\r\n") != "---":
        raise ValueError(f"missing front matter in {skill}")
    for index in range(1, len(lines)):
        if lines[index].rstrip("\r\n") == "---":
            body = "".join(lines[index + 1:])
            return body[:-1] if body.endswith("\n") else body
    raise ValueError(f"unterminated front matter in {skill}")


def context_for(skills: tuple[str, ...]) -> str:
    sections = []
    for skill in skills:
        sections.append(
            f"Guidance for this file type, from the strunk `{skill}` skill:\n\n"
            f"{skill_body(skill)}"
        )
    return "\n\n".join(sections)


def state_key(session_id: str, agent_id: str | None) -> str:
    identity = [session_id, ["parent"] if agent_id is None else ["agent", agent_id]]
    encoded = json.dumps(identity, ensure_ascii=False, separators=(",", ":")).encode()
    return hashlib.sha256(encoded).hexdigest()


@contextmanager
def exclusive_lock(lock_path: pathlib.Path):
    with lock_path.open("a+b") as lock_file:
        os.chmod(lock_path, 0o600)
        if "fcntl" in globals():
            fcntl.flock(lock_file.fileno(), fcntl.LOCK_EX)
        else:  # pragma: no cover - used on Windows
            lock_file.seek(0)
            if lock_file.tell() == 0 and lock_file.read(1) == b"":
                lock_file.write(b"0")
                lock_file.flush()
            lock_file.seek(0)
            msvcrt.locking(lock_file.fileno(), msvcrt.LK_LOCK, 1)
        try:
            yield
        finally:
            if "fcntl" in globals():
                fcntl.flock(lock_file.fileno(), fcntl.LOCK_UN)
            else:  # pragma: no cover - used on Windows
                lock_file.seek(0)
                msvcrt.locking(lock_file.fileno(), msvcrt.LK_UNLCK, 1)


def deliver(session_id: str, agent_id: str | None, due: tuple[str, ...]) -> str:
    directory = state_directory()
    directory.mkdir(mode=0o700, parents=True, exist_ok=True)
    key = state_key(session_id, agent_id)
    state_path = directory / f"{key}.json"
    lock_path = directory / f"{key}.lock"
    with exclusive_lock(lock_path):
        delivered = set()
        if state_path.exists():
            data = json.loads(state_path.read_text(encoding="utf-8"))
            if not isinstance(data, list) or any(not isinstance(item, str) for item in data):
                raise ValueError("invalid delivery state")
            delivered.update(data)
        pending = tuple(skill for skill in due if skill not in delivered)
        if not pending:
            return ""
        context = context_for(pending)
        updated = sorted(delivered.union(pending))
        fd, temporary_path = tempfile.mkstemp(prefix=f".{key}.", dir=directory)
        try:
            with os.fdopen(fd, "w", encoding="utf-8") as state_file:
                os.fchmod(state_file.fileno(), 0o600)
                json.dump(updated, state_file, ensure_ascii=False)
                state_file.flush()
                os.fsync(state_file.fileno())
            os.replace(temporary_path, state_path)
        finally:
            try:
                os.unlink(temporary_path)
            except FileNotFoundError:
                pass
        return context


def main() -> int:
    try:
        if os.environ.get("STRUNK_NO_DELIVERY") == "1":
            return 0
        event = json.load(sys.stdin)
        if not isinstance(event, dict) or event.get("tool_name") not in FILE_TOOLS:
            return 0
        session_id = event.get("session_id")
        agent_id = event.get("agent_id")
        tool_input = event.get("tool_input")
        if (
            not isinstance(session_id, str)
            or ("agent_id" in event and not isinstance(agent_id, str))
            or not isinstance(tool_input, dict)
            or not isinstance(tool_input.get("file_path"), str)
        ):
            return 0
        due = skills_for_path(tool_input["file_path"])
        if not due:
            return 0
        context = deliver(session_id, agent_id, due)
        if context:
            json.dump(
                {
                    "hookSpecificOutput": {
                        "hookEventName": "PreToolUse",
                        "additionalContext": context,
                    }
                },
                sys.stdout,
                ensure_ascii=False,
            )
            sys.stdout.write("\n")
    except Exception:
        pass
    return 0


if __name__ == "__main__":
    sys.exit(main())
