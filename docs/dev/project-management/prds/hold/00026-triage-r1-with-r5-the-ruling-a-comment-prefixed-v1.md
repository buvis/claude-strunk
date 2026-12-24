---
catchup: skip
design: skip
ledger: deferred/202612241334-deferred.json
ledger_key: 739df18cba51
source_prd: 00018-harden-overengineering-skills-v1.md
severity: high
---

# Triage: R1 (with R5): the ruling "A comment-prefixed hit is always real debt" at skil...

## Problem

Deferred finding with no PRD owner when this stub was minted: batch `202612241334`, ledger `deferred/202612241334-deferred.json`, type `cap-overflow`, cycle `2`, consensus `3/3`, op_id `b56ddcad1403-dd0`, raised against `00018-harden-overengineering-skills-v1.md`.

Issue: R1 (with R5): the ruling "A comment-prefixed hit is always real debt" at skills/harvest-debt/SKILL.md:24 is false - the scan hits ordinary header comments (dev/bin/release-checks:2) and quoted marker examples in this repo s own docs, and a model following the skill would ledger them. Introduced by the cycle 1 rework commit 2ca1a2d.

## Solution

Attended triage. A human promotes this finding into a backlog PRD through normal PRD authoring and review, or closes it. Autopilot never drains `docs/dev/project-management/prds/hold/`, and this stub is never auto-promoted.

## Requirements

### Must have
- A triage decision for ledger key `739df18cba51`: a backlog PRD, or closed.

### Nice to have
- None until triage.

## Implementation

### Module: triage
- **Location**: `docs/dev/project-management/prds/hold/`
- **Responsibility**: hold ledger key `739df18cba51` from `00018-harden-overengineering-skills-v1.md` until a human triages it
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
