---
catchup: skip
design: skip
ledger: deferred/202612241334-deferred.json
ledger_key: d0d3d905dce3
source_prd: 00023-add-shell-patterns-skill-v1.md
severity: high
---

# Triage: R2: The new completion-flag example instructs every Bash 3.2 script to delete...

## Problem

Deferred finding with no PRD owner when this stub was minted: batch `202612241334`, ledger `deferred/202612241334-deferred.json`, type `cap-overflow`, cycle `2`, consensus `1/3`, op_id `a255fd9a34e5-dd1`, raised against `00023-add-shell-patterns-skill-v1.md`.

Issue: R2: The new completion-flag example instructs every Bash 3.2 script to delete `$tmp_dir`. A script without temporary storage can inherit that variable and delete an unrelated directory. Remove cleanup from the generic example or explicitly require successful `mktemp -d` assignment before installing it. (skills/shell-patterns/SKILL.md:24)

## Solution

Attended triage. A human promotes this finding into a backlog PRD through normal PRD authoring and review, or closes it. Autopilot never drains `docs/dev/project-management/prds/hold/`, and this stub is never auto-promoted.

## Requirements

### Must have
- A triage decision for ledger key `d0d3d905dce3`: a backlog PRD, or closed.

### Nice to have
- None until triage.

## Implementation

### Module: triage
- **Location**: `docs/dev/project-management/prds/hold/`
- **Responsibility**: hold ledger key `d0d3d905dce3` from `00023-add-shell-patterns-skill-v1.md` until a human triages it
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
