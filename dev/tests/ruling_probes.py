"""Run from the temporary directory created by rulings.test.sh."""

import subprocess
import sys
from pathlib import Path


def run_pytest(directory: Path, *args: str, expected: int = 0) -> str:
    result = subprocess.run(
        [sys.executable, "-I", "-m", "pytest", "-q", "--color=no", *args],
        cwd=directory,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
        timeout=30,
    )
    assert result.returncode == expected, (result.returncode, result.stdout)
    return result.stdout


def probe_unregistered_marker() -> None:
    directory = Path("marker")
    directory.mkdir()
    (directory / "test_marker.py").write_text(
        """import pytest


@pytest.mark.slowx
def test_marker():
    assert True
"""
    )
    normal = run_pytest(directory)
    assert "1 passed" in normal, normal
    assert "PytestUnknownMarkWarning: Unknown pytest.mark.slowx" in normal, normal
    strict = run_pytest(directory, "--strict-markers", expected=2)
    assert "'slowx' not found in `markers` configuration option" in strict, strict


if __name__ == "__main__":
    probe_unregistered_marker()
    print("PASS: probe_unregistered_marker")
