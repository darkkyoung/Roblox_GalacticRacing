# Development Log

**2026-12-24 · v0.23.** phase/1-driving-race-core, 기준 f565eb86cbba24ca68cca2356cca4d4027c8dcae. 적풍 협곡과 절차적 재질, 여울 반사, 먼지와 부스터 조명을 추가했다. python3 scripts/check_v023.py로 24경기 주행, 접합부, 효과 대역과 두 빌드를 검증했다. [실기 검수 대기](docs/v0.23.md).

**2026-12-24 · v0.22.** phase/1-driving-race-core의 81729ed897bbd57d3b7a239e623970e00dfabd74 기준. Studio 피드백에 따라 기체와 손실 시 대체 형상을 함께 교체하고 노면·배경·메뉴를 정리했다. python3 scripts/check_v022.py로 주행 24회, 접합부와 파일 검증 통과. [후속 기기 검수](docs/v0.22.md).

**2026-12-24 · v0.21 황금 균열.** phase/1-driving-race-core의 기준 커밋 2bee6dd12c6671caab5e3c7a1be9795bf93cf665에서 별도 빌드. 도보 로비를 시작 화면으로 교체하고 한 코스에 차고·상점·완주 보상·재시도와 사막 렌더링을 연결했다. python3 scripts/check_v021.py로 무강화 주행 24회, 서비스 대역, 패키지 검사 통과. [검증·한계와 후속 시승](docs/v0.21.md).

**2026-12-24 · v0.20 REFORGED.** 기존 v0.19를 보존하며 드리프트·황금 균열 아트 및 메시 배치를 개선. 기존 54경기 + 황금 균열 24경기, 드리프트 12개 검사, 두 포맷/ZIP 일치. [검증과 시승](docs/v0.20.md). Studio 실기 대기.

**2026-12-22 · v0.19 Saffron Rift.** 구현 커밋 ba793de40e1d533d5714e4ee0159b1c769f9d642. [시승판 및 모델 미리보기](docs/v0.19.md). 기존 54회 주행 동일, 신규 24회 완주 및 구조 여유·서버 모의·빌드 대조 통과. Studio 실기는 미검증. 커밋 고정 raw 링크와 바이트 대조를 기본 전달 방식으로 한다.

**2026-12-22 · Saffron Rift DESIGN 0.1.** phase/1-driving-race-core 기준 dfc2216. [새 사막 서킷 설계](docs/track-proposals/saffron-rift/README.md), 평면·고도 도표와 좌표 및 검증용 생성 스크립트 추가. 레퍼런스의 평면·고도 그래프를 확인했으나 3D 인터랙티브 뷰어는 로드 오류. Python으로 본선 8,400 stud, 구간 폭·높이·곡률, 세 분기 길이의 기하 계측 완료. Studio 주행 및 구현은 승인 대기.

**2026-12-14 · v0.18 DYNAMIC + TACTICAL.** phase/1-driving-race-core에서 b46ee45 → 코어 a82397a → 빌드 c6659ce. python3 scripts/check_v018.py 통과. 54경기와 지상 숏컷 9곳을 별도로 검증했다. [시승판과 검사표](docs/v0.18.md)에 실제 Studio, 음향과 다인 검수 항목을 남겼다.

**2026-12-14 · v0.16 HYBRID.** phase/1-driving-race-core의 v0.15 706e701 → 조향·트랙·돔 a8b68b4 → 시승판과 검증 a0652c9. python3 scripts/check_v016.py에서 입력 기반 54경기, 시승판 19개 소스와 구면 배치, 메시 대체 및 모의 다인 경기를 확인했다. sha256sum -c evidence/v0.16-sha256.txt 통과. [검수표](docs/v0.16.md)에서 실제 기기와 음향, 조향 확인이 남았다.

**2026-12-14 · v0.15 Groundline.** phase/1-driving-race-core, 기준 f76c2f4 → 지형 0e04382, 클라이언트 0831cfe. 3개 지상 코스, 함선과 고가 구간, 130도 관측창, 기체 성능 비교와 전체 화면 속도선을 추가했다. python3 scripts/check_v015.py에서 36경기, 구조물 간섭, GUI와 패키지 검사를 통과했다. [자동 결과 및 Studio 대기 항목](docs/v0.15.md).

**2026-12-14 · OVERDRIVE.** phase/1-driving-race-core, 412d9bd → 구현 a6096f6, 0980dc0, 5b485d6. 출발 게이지, 패드, 3차원 코스, 파괴와 자동 귀환, 격납고, HUD와 추진 효과 통합. python3 scripts/check_overdrive.py와 sha256sum -c evidence/overdrive-sha256.txt 통과. [자동 36경기와 실기 대기](docs/OVERDRIVE.md).

**2026-12-13 · Apex S.** phase/1-driving-race-core, 793d19b → 구현 3c8cb3c. 본선 34~38 stud, 그리드 46 stud, 라운지와 환경 경량화. python3 scripts/check_apex_s.py와 sha256sum -c evidence/apex-s-sha256.txt 통과. [자동 36경기와 후속 실기 검수](docs/APEX_S.md).

**2026-12-13 · Apex.** phase/1-driving-race-core, 기준 b93868a → 구현 bd031f2. 개인 스피드전, 선내 라운지, 세 개의 독자 서킷, 자동·드리프트 충전을 통합했다. python3 scripts/check_apex.py와 sha256sum -c evidence/apex-sha256.txt 통과. 36회 자동 주행 및 [검증 상세](docs/APEX.md). Studio 실기 대기.

**2026-12-13 · Airframes.** phase/1-driving-race-core, 11c0995 → 구현 20515a8. 여섯 기체와 전시대를 교체하고 엔진 위치와 도장을 연결했다. python3 scripts/check_airframes.py 및 sha256sum -c evidence/airframes-sha256.txt 통과. [형상과 빌드 검증 및 다음 단계](docs/AIRFRAMES.md). Studio 실기 대기.

**2026-12-13 · Zenith Plaza.** phase/1-driving-race-core, 기준 b8d8de4, 구현 bfd1195, 패키지 042ec30. 차고와 설정, 경기 분류, 광장 중계, 후방 카메라, 조향을 갱신했다. python3 scripts/check_plaza.py로 벽 시점 30건, 차고 투영 2,304건, 54경기와 패키지를 검증했다. 실제 Studio 확인 대기. [결과와 다음 단계](docs/PLAZA.md).

**2026-12-13 · Zenith.** phase/1-driving-race-core, Flight Deck 5444798 → 구현 5467a2599306391d01c049c4359c46908d5ba8d9. 공용 정거장, 세 난이도, 6개 분기와 4개 낙차를 통합했다. python3 scripts/check_zenith.py로 주행 54회, 756개 섹터, 72회 다이빙, 서비스 대역, 패키지 일치를 확인했다. [결과와 재현 명령](docs/ZENITH.md). 실제 Studio 검수 대기.

**2026-12-11 · Flight Deck.** 3-A의 출격·주행 경로·카메라·성능은 만족, 음향은 보통, 협곡·터널은 미채점. 기존 운전 코어 위에 서버 아바타 공용 로비, 개인 차고, 준비/로딩 이중 확인, 같은 서버의 공개·코드 방 및 결과 복귀를 연결했다. [검사 범위 및 BLOCKED](docs/FLIGHT_DECK.md).

**2026-12-11 · Phase 3-A.** 기존 차고 전체 맵 생성과 Loop/Run 키 충돌을 양보하는 대역으로 재현. 선택/출격 분리, 매치별 장면 수명과 Ready 장벽, K 음향 믹서, 노면·교량·터널·분기 표지 적용. 24회 완주 및 기존 회귀/두 포맷 검사. [검증과 미확인 사항](docs/PASSAGE_REPORT.md).

**2026-12-11 · Phase 3 / Grand Tour.** 카메라 거리와 코너 안정성에 대한 소유자 승인, 부스터/흐림·속도선 피드백 반영. 신규 2개 코스와 3개 동급 선체, 3종 속도 연출, Blender 원본, 결과·차고를 통합. 4회 신규 리플레이의 80게이트 완주, 기존 회귀 및 두 빌드 검증. 실제 F5·GPU·멀티클라이언트 BLOCKED. [기록](docs/GRAND_TOUR.md)

**2026-12-11 · Phase 2R-A.** 소유자가 Copper Meridian의 전반적인 방향에 만족했으며 기본 시점을 2~2.5배 가깝게, 가속·부스터 시 더 멀게 요청했다. 거리/FOV/가림 처리와 로컬 속도 효과를 교체했다. [수치·회귀 결과·실기 대기 항목](docs/MERIDIAN_CAMERA.md).


**2026-12-10 · Phase 2R 구현.** D-048~052 적용. 물리·경로·차고를 분리한 2랩 염전 환경, 3종 기체, 열·펄스·능력 및 Blender 원본 인도. Sable 일반 조향: 140.29초(기본) / 134.06초(지름길). 고정틱 모의 시험, Blender 렌더, RBXL/XML 비교 수행. Studio 및 실기 FPS는 BLOCKED. [RBXL](build/GalacticRacing-Meridian.rbxl) · [RBXLX](build/GalacticRacing-Meridian.rbxlx) · [검증 결과](docs/MERIDIAN_REPORT.md) · [F5 시승표](docs/MERIDIAN_STUDIO.md)


## 2026-12-10 — Phase 2R owner feedback
Foundry SHA a70d680: shaking satisfied, steering/drift unsatisfied, remaining six ratings average. Owner changes to open terrain, Mario Kart accessibility and Galactic Racer-like high-speed hover racing. D-048~052 and work/PHASE_2R_OPEN_TERRAIN.md recorded; implementation pending, no runtime or release approval.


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

## 2026-12-10 — Phase 1A: 벽 스침과 정면 복구
같은 PR의 원격 기준 0c8ca2a에서 시작해 bf1dd48 시승판을 보존했다. 접선 속도·잔여 틱을 살리고, 충격 세기에 따라 드리프트/순부 창을 처리하며 실제 이동 경로로 게이트를 검사한다. 실제 트랙 10° 가속의 1초 전진 거리 4.34 → 92.76 stud. 기존 17그룹·새 6그룹 및 비교 36쌍, 원인별 108회 통과. [보고서](docs/PHASE_1A_HANDLING_REPORT.md) · [새 빌드 시승표](docs/STUDIO_PHASE_1A.md). 새 Studio 실기 BLOCKED; 병합·게시·Phase 2 없음.

## 2026-12-10 — Orbital Foundry 통합 후보
PR #1 8d66b58에서 P1A 회귀를 보존. 증거: 48 stud/s 노면 중앙 가속도 RMS 18.20→1.25, 새 6랩/48게이트 완주, 모의 8인 4:4 및 별도 매치 완주/저장 어댑터. Blender 4.3.2에서 자체 기체 3종·환경·편집 원본·두 렌더를 생성. fal 계정은 연결되었지만 생성 불가로 비용 0. python3 scripts/check.py 및 scripts/check_foundry.py 수행. [결과/미실기](docs/FOUNDRY_VALIDATION.md). 새 Studio·실기 승인/출시 NO-GO.
