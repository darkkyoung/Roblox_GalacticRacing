# Agent Instructions — Galactic Racing

> Phase 2R owner pivot: D-048~052 supersede conflicting D-001~047; read [work/PHASE_2R_OPEN_TERRAIN.md](work/PHASE_2R_OPEN_TERRAIN.md) before implementing. KartRider parity and mandatory advanced techniques are no longer targets. Keep all unrelated rules and owner art boundaries, preserve existing builds and draft PR; no merge/publish. Historical instructions below apply only where consistent.


## Source of truth
- Read latest remote main, README, ROADMAP, DEVLOG, PROJECT_HANDOFF, docs/DESIGN_DECISIONS.md, docs/GAME_DESIGN_DOCUMENT.md, docs/TECHNICAL_DESIGN.md and the authorized work/PHASE_*.md before any implementation.
- D-001~D-047 are approved. New owner decisions take precedence over older proposals. Record conflicts and changes; do not silently change scope.
- Use independent implementation based on lawful public observations of KartRider 9/X/V1; never import proprietary code or protected assets. No claim of exact engine equivalence without evidence.

## Working rules
- GitHub + Rojo partially managed. AI owns code and isolated test assets, owner owns final map/model/art. Never map or delete owner-controlled Workspace, Lighting, Content or packages through Rojo. Use narrowly scoped managed folders and a disposable test place. Check sentinel instance preservation on sync.
- Develop from current main on a feature branch, use small reviewable commits and a draft PR; do not merge, publish, modify production data or enable monetization without owner approval.
- Luau strict where practical, modular typed contracts, deterministic tests for pure logic, pin tools and document reproducible commands. No secrets in repo.
- Never invent test results. Distinguish actual Studio execution, automated non-Studio tests, inspection and untested items. Report tool/environment limitations and exact commands/results.
- Multiplayer has no AI participants; no artificial speed race catch-up. Do not implement later systems during Phase 1.
- No public monetization or paid random upgrade release without separately reviewed policy compliance. Do not assume paid materials are allowed to bypass odds disclosures or user restrictions.
- Update DEVLOG and PROJECT_HANDOFF with branch/SHA, commands, outcomes, limitations and next actions. Owner playtest approval is required for Phase 1 completion.
