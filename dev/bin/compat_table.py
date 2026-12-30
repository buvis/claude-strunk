"""Compat-table parsing and the table cross-checks."""

import re

_SECTION_RE = re.compile(r"^##\s+(?:Added|Removed) in 3\.(\d+)")

# Backport claims are intentionally excluded from the boundary check: their
# `boundary` is the pre-stdlib floor (3.11, via typing_extensions), but the
# compat table documents them as the "pre-3.X alternative" column of the
# stdlib feature's own section, so the table's heading boundary is the
# stdlib feature's boundary, not the backport's. The existence check still
# applies (see `validate_against_compat_table`).
_BACKPORT_IDS = {
    "typing-extensions-typeis-backport",
    "typing-extensions-readonly-backport",
}


def _first_cell(line):
    """Return the stripped first cell of a table line; `\\|` does not split."""
    return re.split(r"(?<!\\)\|", line.strip().strip("|"))[0].strip()


def _pep594_paragraphs(table_text):
    """Yield the text of each PEP 594 paragraph: from a marker line up to the
    first blank line, heading line or the end of the text."""
    marker = 'PEP 594 "dead battery" modules: '
    paragraph = None
    for line in table_text.splitlines():
        if paragraph is not None and (not line.strip() or line.startswith("#")):
            yield "\n".join(paragraph)
            paragraph = None
        if paragraph is not None:
            paragraph.append(line)
        elif line.startswith(marker):
            paragraph = [line[len(marker):]]
    if paragraph is not None:
        yield "\n".join(paragraph)


def _parse_compat_table_boundaries(table_text):
    """Map each non-heading line to the version boundary of the nearest
    preceding `## Added/Removed in 3.N` heading, for cross-checking
    ASSERTIONS against the compat table the release gate is meant to
    validate against."""
    boundary = None
    rows = []
    for line in table_text.splitlines():
        m = _SECTION_RE.match(line)
        if m:
            boundary = int(m.group(1))
            continue
        stripped = line.strip()
        if boundary is not None and stripped:
            rows.append((boundary, stripped))
    return rows


def parse_table_items(table_text):
    """Return stable (section, first-cell) identities for table rows and PEP 594 modules."""
    items = []
    major_section = None
    subsection = None
    in_table = False
    header = False
    for line in table_text.splitlines():
        if line.startswith("## "):
            major_section = line[3:].split(" (", 1)[0]
            subsection = None
            in_table = header = False
        elif line.startswith("### "):
            subsection = line[4:]
            in_table = header = False
        elif line.startswith("|"):
            if not in_table:
                in_table = header = True
            elif header and re.match(r"^\|\s*[-:]+", line):
                header = False
            elif not header:
                items.append((f"{major_section} / {subsection}", _first_cell(line)))
        else:
            in_table = header = False
    items.extend(
        ("Removed in 3.13 / PEP 594", name)
        for paragraph in _pep594_paragraphs(table_text)
        for name in re.findall(r"`([^`]+)`", paragraph)
    )
    return items


def _row_line(item, reason):
    return f"row[{item[0]}|{item[1]}]: {reason}"


def validate_row_coverage(assertions, exempt, table_path):
    """Check that every table item has a probe or an exemption, and that
    every probe row names a table item whose first cell carries the
    probe's subject."""
    listed = parse_table_items(table_path.read_text())
    items = set(listed)
    keyless = []
    found = set()
    probed = set()
    for entry in assertions:
        if "rows" not in entry:
            keyless.append(f"probe {entry['id']} has no rows list")
            continue
        subject = entry["subject"]
        for item in entry["rows"]:
            if item not in items:
                found.add((*item, f"probe {entry['id']} names no table item"))
            elif f"`{subject}`" in item[1] or subject == item[1]:
                probed.add(item)
            else:
                found.add(
                    (*item, f"probe {entry['id']} subject {subject} is not in the first cell"),
                )
    for item in items:
        if item in probed and item in exempt:
            found.add((*item, "exemption is stale; item is probed"))
        elif item not in probed and item not in exempt:
            found.add((*item, "item has no probe or exemption"))
        if listed.count(item) > 1:
            found.add((*item, "duplicate item"))
    return sorted(keyless) + [_row_line(f[:2], f[2]) for f in sorted(found)]


def validate_exemptions(exempt, items):
    """Check that every exemption names a table item and has a one-line reason."""
    found = set()
    for item, reason in exempt.items():
        if item not in items:
            found.add((*item, "exemption is stale; names no table item"))
        if not isinstance(reason, str) or not reason.strip() or "\n" in reason or "\r" in reason:
            found.add((*item, "exemption reason must be one nonblank line"))
    return [_row_line(f[:2], f[2]) for f in sorted(found)]


def validate_against_compat_table(assertions, table_path):
    """Catch the failure mode this script exists to prevent: a compat-table
    edit (e.g. moving a row to a different version boundary) that the probe
    matrix never notices because nothing cross-checks the two. Returns a
    list of human-readable mismatch descriptions; empty means consistent.

    The subject must appear in the table as an exact backticked token, or as
    the whole stripped first cell of a table row, and every section that
    holds it must carry the probe's boundary: a row that
    moved fails even when a note elsewhere still names the subject."""
    rows = _parse_compat_table_boundaries(table_path.read_text())
    errors = []
    for entry in assertions:
        token = f"`{entry['subject']}`"
        boundaries = {
            b
            for b, text in rows
            if token in text
            or (
                text.startswith("|")
                and _first_cell(text) == entry["subject"]
            )
        }
        expected = entry["boundary"][1]
        if not boundaries:
            errors.append(f"{entry['id']}: {token} not found in {table_path}")
        elif entry["id"] not in _BACKPORT_IDS and boundaries != {expected}:
            stated = ", ".join(f"3.{b}" for b in sorted(boundaries))
            errors.append(
                f"{entry['id']}: compat table states {stated} for {token}, "
                f"probe claims 3.{expected}",
            )
    return errors
