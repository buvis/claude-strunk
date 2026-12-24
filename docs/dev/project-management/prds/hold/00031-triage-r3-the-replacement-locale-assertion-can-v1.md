---
catchup: skip
design: skip
ledger: deferred/202612241334-deferred.json
ledger_key: 8a895fa1f6f2
source_prd: 00023-add-shell-patterns-skill-v1.md
severity: high
---

# Triage: R3: The replacement locale assertion can now fail, but the sixth required fai...

## Problem

Deferred finding with no PRD owner when this stub was minted: batch `202612241334`, ledger `deferred/202612241334-deferred.json`, type `cap-overflow`, cycle `2`, consensus `1/3`, op_id `a255fd9a34e5-dd2`, raised against `00023-add-shell-patterns-skill-v1.md`.

Issue: R3: The replacement locale assertion can now fail, but the sixth required failure line remains outstanding. On a host with the en_US UTF-8 locale, invert the comparison at line 231, run `dev/tests/rulings.test.sh`, record the ruling 7 FAIL line, restore the comparison and rerun the gate. (dev/tests/rulings.test.sh:231)

## Solution

Attended triage. A human promotes this finding into a backlog PRD through normal PRD authoring and review, or closes it. Autopilot never drains `docs/dev/project-management/prds/hold/`, and this stub is never auto-promoted.

## Requirements

### Must have
- A triage decision for ledger key `8a895fa1f6f2`: a backlog PRD, or closed.

### Nice to have
- None until triage.

## Implementation

### Module: triage
- **Location**: `docs/dev/project-management/prds/hold/`
- **Responsibility**: hold ledger key `8a895fa1f6f2` from `00023-add-shell-patterns-skill-v1.md` until a human triages it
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
