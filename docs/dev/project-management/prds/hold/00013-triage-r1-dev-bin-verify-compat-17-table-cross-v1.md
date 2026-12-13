---
catchup: skip
design: skip
ledger: deferred/202612130934-deferred.json
ledger_key: 0e8954eb1b17
source_prd: 00007-add-compat-verify-script-v1.md
severity: high
---

# Triage: R1 (dev/bin/verify-compat:17): table cross-check failures are invisible throu...

## Problem

Deferred finding with no PRD owner when this stub was minted: batch `202612130934`, ledger `deferred/202612130934-deferred.json`, type `cap-overflow`, cycle `2`, consensus `3/4`, op_id `41657a8f6501-dd0`, raised against `00007-add-compat-verify-script-v1.md`.

Issue: R1 (dev/bin/verify-compat:17): table cross-check failures are invisible through the driver - the probe prints TABLE MISMATCH lines but the driver surfaces only ^FAIL lines, so a table-only edit exits 1 with no output naming the claim

## Solution

Attended triage. A human promotes this finding into a backlog PRD through normal PRD authoring and review, or closes it. Autopilot never drains `docs/dev/project-management/prds/hold/`, and this stub is never auto-promoted.

## Requirements

### Must have
- A triage decision for ledger key `0e8954eb1b17`: a backlog PRD, or closed.

### Nice to have
- None until triage.

## Implementation

### Module: triage
- **Location**: `docs/dev/project-management/prds/hold/`
- **Responsibility**: hold ledger key `0e8954eb1b17` from `00007-add-compat-verify-script-v1.md` until a human triages it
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
