---
catchup: skip
design: skip
ledger: deferred/202612130934-deferred.json
ledger_key: 463cb7ec3ed7
source_prd: 00003-add-release-skill-lint-v1.md
severity: high
---

# Triage: R4: CI accepts a lowercase-only skill.md but dev/bin/release-checks still req...

## Problem

Deferred finding with no PRD owner when this stub was minted: batch `202612130934`, ledger `deferred/202612130934-deferred.json`, type `cap-overflow`, cycle `2`, consensus `1/4`, raised against `00003-add-release-skill-lint-v1.md`.

Issue: R4: CI accepts a lowercase-only skill.md but dev/bin/release-checks still requires SKILL.md, so a case-only rename can pass CI on Linux and fail release (.github/workflows/lint.yml:12)

## Solution

Attended triage. A human promotes this finding into a backlog PRD through normal PRD authoring and review, or closes it. Autopilot never drains `docs/dev/project-management/prds/hold/`, and this stub is never auto-promoted.

## Requirements

### Must have
- A triage decision for ledger key `463cb7ec3ed7`: a backlog PRD, or closed.

### Nice to have
- None until triage.

## Implementation

### Module: triage
- **Location**: `docs/dev/project-management/prds/hold/`
- **Responsibility**: hold ledger key `463cb7ec3ed7` from `00003-add-release-skill-lint-v1.md` until a human triages it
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
