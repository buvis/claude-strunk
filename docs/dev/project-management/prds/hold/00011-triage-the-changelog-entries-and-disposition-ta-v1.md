---
catchup: skip
design: skip
ledger: deferred/202612130934-deferred.json
ledger_key: e500edf7bd17
source_prd: 00004-fix-compat-table-accuracy-v1.md
severity: high
---

# Triage: The CHANGELOG entries and disposition table are not in the same commit as the...

## Problem

Deferred finding with no PRD owner when this stub was minted: batch `202612130934`, ledger `deferred/202612130934-deferred.json`, type `cap-overflow`, cycle `2`, consensus `1/4`, raised against `00004-fix-compat-table-accuracy-v1.md`.

Issue: The CHANGELOG entries and disposition table are not in the same commit as the last table change. The CHANGELOG commit is 244eee2. Commit 609108f changed compat-table.md afterwards (link_to/hardlink_to argument order and pty.master_open return shape). The probe evidence for those two rows was not updated and the commit body is empty. HEAD is now a chore(autopilot) commit, so a literal git log -1 --format=%B does not hold the S1-S9 rows.

## Solution

Attended triage. A human promotes this finding into a backlog PRD through normal PRD authoring and review, or closes it. Autopilot never drains `docs/dev/project-management/prds/hold/`, and this stub is never auto-promoted.

## Requirements

### Must have
- A triage decision for ledger key `e500edf7bd17`: a backlog PRD, or closed.

### Nice to have
- None until triage.

## Implementation

### Module: triage
- **Location**: `docs/dev/project-management/prds/hold/`
- **Responsibility**: hold ledger key `e500edf7bd17` from `00004-fix-compat-table-accuracy-v1.md` until a human triages it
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
