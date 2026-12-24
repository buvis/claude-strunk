---
catchup: skip
design: skip
ledger: deferred/202612241334-deferred.json
ledger_key: a10a5ed384fe
source_prd: 00018-harden-overengineering-skills-v1.md
severity: high
---

# Triage: R2 (with R3): the ruling that the line-start branch "catches a marker opening...

## Problem

Deferred finding with no PRD owner when this stub was minted: batch `202612241334`, ledger `deferred/202612241334-deferred.json`, type `cap-overflow`, cycle `2`, consensus `2/3`, op_id `b56ddcad1403-dd1`, raised against `00018-harden-overengineering-skills-v1.md`.

Issue: R2 (with R3): the ruling that the line-start branch "catches a marker opening an indented docstring" at skills/harvest-debt/SKILL.md:23 is false - a marker on the docstring opening line ("""strunk: ...) does not match, and the hooks.test.sh:85 fixture has no quotes so it cannot detect this. Introduced by the cycle 1 rework commit 2ca1a2d.

## Solution

Attended triage. A human promotes this finding into a backlog PRD through normal PRD authoring and review, or closes it. Autopilot never drains `docs/dev/project-management/prds/hold/`, and this stub is never auto-promoted.

## Requirements

### Must have
- A triage decision for ledger key `a10a5ed384fe`: a backlog PRD, or closed.

### Nice to have
- None until triage.

## Implementation

### Module: triage
- **Location**: `docs/dev/project-management/prds/hold/`
- **Responsibility**: hold ledger key `a10a5ed384fe` from `00018-harden-overengineering-skills-v1.md` until a human triages it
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
