# Development Log

## 2026-12-10 — Phase 0.0–0.4
- Initialized project documentation and recorded owner surveys in D-001~D-047.
- Finalized game direction: late KartRider independent handling, SF ground-hover vehicles, PC first, individual and team modes, no multiplayer AI.
- Phase 0.4: upgrade promotion and probabilistic failure; six performance part types; same-tier ranked with level normalization and parts retained; limited paid upgrade materials; 2:2–4:4 team matches; owner art/AI code; partial Rojo.
- Merged original driving prototype and race core into Phase 1, revised subsequent roadmap numbering.
- Prepared GDD v0.4, technical design v0.2, agent rules, handoff and Phase 1 work contract.
- Status: planning documentation only. No code, Rojo setup, Roblox place, CI, reference measurement or runtime validation performed. Pending owner execution instruction.

## 2026-12-10 — Phase 1 단독 주행·경기 코어
- remote main `cef79d141ce6f08a93c015863d1cccacf308428f`에서 분리. [Draft PR #1](https://github.com/darkkyoung/Roblox_GalacticRacing/pull/1) / `phase/1-driving-race-core`.
- [코어 체크포인트 d9ebfed](https://github.com/darkkyoung/Roblox_GalacticRacing/commit/d9ebfedc4c1861a71fe3ccf0262601cf7a1c8ccc): 고정 스텝 주행, 슬립·부스터, 연속 벽 접촉, 순서 있는 게이트·시간·순위.
- [통합 빌드 1f1cf6a](https://github.com/darkkyoung/Roblox_GalacticRacing/commit/1f1cf6a6016ae6ee3aea4c0bbcc1030768bac03e): PC 키/카메라/HUD, 코드 소유 테스트 트랙/기체, 단독 서버 권위 루프, 검사와 CSV. 문서 커밋은 같은 소스/빌드를 가리킨다.
- `python3 scripts/install.py`, `python3 scripts/check.py`: 17 Luau 그룹, 두 Place 포맷 비교, 48회 게이트/6랩 완주. [GitHub Actions core](https://github.com/darkkyoung/Roblox_GalacticRacing/actions/runs/48517723649) 성공. 실제 Studio와 owner 승인 BLOCKED/PENDING. 최종 맵·모델 미생성, 게시·병합 없음.
