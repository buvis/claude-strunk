---
catchup: skip
design: skip
ledger: deferred/202612241334-deferred.json
ledger_key: b316715e8016
source_prd: 00023-add-shell-patterns-skill-v1.md
severity: high
---

# Triage: R1: Wrong ruling. `finished=1` as the last line replaces the script's exit st...

## Problem

Deferred finding with no PRD owner when this stub was minted: batch `202612241334`, ledger `deferred/202612241334-deferred.json`, type `cap-overflow`, cycle `2`, consensus `1/3`, op_id `a255fd9a34e5-dd0`, raised against `00023-add-shell-patterns-skill-v1.md`.

Issue: R1: Wrong ruling. `finished=1` as the last line replaces the script's exit status with 0 when the last command fails without tripping `set -e` (a negated command, or a failing left side of an and-list). `set -euo pipefail; ! true` exits 1, and the same with `finished=1` appended exits 0. The trap then sees a set flag and rc=0, so it keeps 0. No probe covers this case: the `eval "$body"` cases use only `echo $nope`, `:` and `exit 3` (skills/shell-patterns/SKILL.md:24)

## Solution

Attended triage. A human promotes this finding into a backlog PRD through normal PRD authoring and review, or closes it. Autopilot never drains `docs/dev/project-management/prds/hold/`, and this stub is never auto-promoted.

## Requirements

### Must have
- A triage decision for ledger key `b316715e8016`: a backlog PRD, or closed.

### Nice to have
- None until triage.

## Implementation

### Module: triage
- **Location**: `docs/dev/project-management/prds/hold/`
- **Responsibility**: hold ledger key `b316715e8016` from `00023-add-shell-patterns-skill-v1.md` until a human triages it
- **Exports**: none

### Dependencies
- triage: No dependencies (foundation)

## Tasks

### Phase 0: Foundation
- [ ] triage: promote to backlog or close - Acceptance: this file is no longer under docs/dev/project-management/prds/hold/

### Phase 1: Core
No implementation tasks until attended triage.

## Success Criteria

- This file is no longer under `docs/dev/project-management/prds/hold/`.
