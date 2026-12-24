# Galactic Racing — Phase 1 인수인계

**v0.23 시승 후보.** phase/1-driving-race-core, Draft PR #1, 기준 f565eb86cbba24ca68cca2356cca4d4027c8dcae. v023.project.json, python3 scripts/check_v023.py 통과. [검수 절차](docs/v0.23.md). 다음은 Studio에서 메시와 기본 파츠 경로, 여울 반사, 2~8인 성능, 경기 종료 후 조명 복원과 저장을 확인한다. 황금 균열 빌드와 기존 데이터를 유지한다.

**v0.22 실기 검수 대기.** phase/1-driving-race-core, Draft PR #1, 기준 81729ed897bbd57d3b7a239e623970e00dfabd74. v022.project.json 사용. python3 scripts/check_v022.py 통과. [실기 항목과 재현 명령](docs/v0.22.md). 우선 Native 모드의 차량 조립, UI 대비, 숏컷 합류, 8인 성능을 확인한다. 병합과 게시는 보류한다.

**v0.21 황금 균열 시승 대기.** phase/1-driving-race-core, Draft PR #1. v0.20 기준 2bee6dd12c6671caab5e3c7a1be9795bf93cf665. v021.project.json으로 독립 빌드한다. python3 scripts/check_v021.py 통과. [실기 시승 순서와 미검증 항목](docs/v0.21.md). 다음 확인은 F5와 2인 동시 출격이다. 병합·게시 보류.

**v0.20 REFORGED 시승 대기.** Draft PR #1, v0.19 이후 별도 v020.project.json. [시승·구간별 렌더·검사](docs/v0.20.md). 실제 Studio 및 성능/조작감 평가 전 병합·게시 보류.

**v0.19 시승 대기.** phase/1-driving-race-core, 구현 ba793de40e1d533d5714e4ee0159b1c769f9d642. [시승·구간별 이미지·재현 명령](docs/v0.19.md). 기존 시승판 유지. Studio 실기 검수와 사용자 피드백 후 추가 튜닝.

**2026-12-22 · Saffron Rift 설계 제안.** [DESIGN 0.1](docs/track-proposals/saffron-rift/README.md). v0.18 기준 dfc2216; 좌표 JSON, CSV, 2D/3D 개념도 및 재현 스크립트를 검토한다. 본선 지형과 분기·충돌·주행 구현/Studio 검수는 미실행. 기존 시승 파일 보존.

**2026-12-14 · v0.18.** Draft PR #1 phase/1-driving-race-core, b46ee45 → a82397a → c6659ce. v018.project.json으로 빌드한다. python3 scripts/check_v018.py 및 sha256sum -c evidence/v0.18-sha256.txt 통과. [Studio 확인 순서](docs/v0.18.md)에 따라 격벽과 착지 동기화, Q/E 사용과 반환, 협만 부하와 경고음을 검수한다. main 병합과 게시 보류.

**v0.16 HYBRID · 2026-12-14.** Draft PR #1 phase/1-driving-race-core, 706e701 → a8b68b4 → a0652c9. v016.project.json으로 별도 빌드한다. python3 scripts/check_v016.py 및 sha256sum -c evidence/v0.16-sha256.txt 통과. [Studio 확인 순서와 계측](docs/v0.16.md). 실제 2·4·8인 주행과 부품 경로의 적동 자오선 프레임 시간, 돔 시야와 음향을 검수한다. main과 공개 Place는 그대로 유지한다.

**v0.15 · 2026-12-14.** Draft PR #1 phase/1-driving-race-core, v0.14 f76c2f4 → 지형 0e04382, 인터페이스 0831cfe. python3 scripts/check_v015.py 및 sha256sum -c evidence/v0.15-sha256.txt로 검증한다. [시승 방법과 실기 확인표](docs/v0.15.md). 실제 Studio, 음향 및 GPU 측정 대기. 병합과 게시 보류.

**OVERDRIVE · 2026-12-14.** Draft PR #1 phase/1-driving-race-core, 412d9bd → 코어 a6096f6, 클라이언트 0980dc0, 환경 5b485d6. python3 scripts/check_overdrive.py와 sha256sum -c evidence/overdrive-sha256.txt 통과. [Studio 검수](docs/OVERDRIVE.md)에서 출발 타이밍, 다인 슬립스트림, 효과음과 GPU 부하 확인이 남았다. 병합과 게시 보류.

**Apex S · 2026-12-13.** Draft PR #1 phase/1-driving-race-core, 793d19b → 구현 3c8cb3c. python3 scripts/check_apex_s.py와 sha256sum -c evidence/apex-s-sha256.txt 통과. [Studio 검수](docs/APEX_S.md)에서 좁은 코너, 실제 다인 추월과 GPU 부담 확인이 남았다. 게시와 병합 보류.

**Apex · 2026-12-13.** Draft PR #1 phase/1-driving-race-core, b93868a → 구현 bd031f2. python3 scripts/check_apex.py 및 sha256sum -c evidence/apex-sha256.txt 통과. 다음은 [Studio 검수](docs/APEX.md)에서 2~8명 접속, 기체 반응, 로딩과 GPU 부하 확인이다. 병합과 게시 보류.

**Airframes · 2026-12-13.** Draft PR #1 phase/1-driving-race-core, 11c0995 → 구현 20515a8. python3 scripts/check_airframes.py 및 sha256sum -c evidence/airframes-sha256.txt 통과. [시승표](docs/AIRFRAMES.md)에 따라 실제 Mesh와 Native 표시, 양쪽 추진구, 다인 프레임 시간 확인이 남았다. 병합과 게시 보류.

**Zenith Plaza · 2026-12-13**. Draft PR #1 phase/1-driving-race-core, Zenith b8d8de4 → 구현 bfd1195 → 패키지 042ec30. python3 scripts/check_plaza.py 및 sha256sum -c evidence/plaza-sha256.txt 통과. [최신 시승 순서](docs/PLAZA.md)에 따라 Studio에서 벽 시점, 음향, 차고 드래그, 다인 관전을 확인한다. 홀로크론 실경기는 미연결이며 베팅은 제외했다. 병합과 게시 보류.

**Zenith · 2026-12-13.** Draft PR #1의 phase/1-driving-race-core, 기준 5444798, 구현 5467a2599306391d01c049c4359c46908d5ba8d9. [작업 범위](work/PHASE_4A_ZENITH.md) · [패키지 지문](evidence/zenith-sha256.txt). python3 scripts/install.py 후 python3 scripts/check_zenith.py를 실행한다. 세 코스의 자동 주행과 빌드 검사는 통과했다. 다음은 [실제 Studio 1·2·4·6·8인 검수](docs/ZENITH_STUDIO.md)다. 사용자 시승 전 출시·병합 보류.

**현재: Phase 4 Flight Deck**, PR #1 / phase/1-driving-race-core. 이전 3-A 0727956, 요청 9d836e7, 서버·UI 구현 커밋 563c58c0e3191084c02a407d7a95c2fad89c607e. [패키지 지문](evidence/deck-sha256.txt). 먼저 두 실제 클라이언트에서 동시 이동·이름·개인 차고·단독 출격과 로비 복귀 확인. [검수표](docs/FLIGHT_DECK_STUDIO.md). 원격 게시 및 병합 없음.

**현재 인계: Phase 3-A**, PR #1 / phase/1-driving-race-core. 시승 8871008, 지시문/분기 시작점 93cf054. 제출물 식별: [빌드 SHA256](evidence/passage-sha256.txt) 및 PR의 새 커밋. 다음 작업은 [Studio 실기 검수](docs/PASSAGE_STUDIO.md)이며 청취·실제 FPS·다중 클라이언트 승인 전에는 병합 또는 게시하지 않는다.

**현재 인계: [Grand Tour / Phase 3](docs/GRAND_TOUR.md).** PR #1 / phase/1-driving-race-core, 기준 185b9b62977f0db2831634c724eff8d88b2206f5. 제출물은 해당 PR의 Phase 3 HEAD와 [파일 지문](evidence/grand-tour-sha256.txt)으로 식별한다. 재현 명령·설계는 보고서 참조. 다음 관문: [동일 직선 Ctrl/Space 비교·협만 대체 메시·8인 시승](docs/GRAND_TOUR_STUDIO.md). 사용자 승인 전 병합·게시하지 않는다.

**현재 인계: [2R-A 카메라 후보](docs/MERIDIAN_CAMERA.md)**. 기준 시승 86dd46e5ac2016f0f79a6f8611f542f86f3db550, 지시문/PR 시작 HEAD 59297d68672d065f24dd640598b0595785f89d02. 기존 빌드 보존. 다음 관문: 원본/Camera를 같은 직선과 암주에서 F5 비교. 실기·출시 승인은 아직 없다.


**현재 인계: Copper Meridian 2R, 시승 승인 대기.** PR #1의 구성 기준 `fcee7e7f2e387cfd6f8fb2edf35106c53d226c34`, 이전 시승 기준 `a70d680a5c8a4b6bc6b9a8e9be6fc946d948c30d`. 배포 식별자는 해당 PR 커밋과 evidence/meridian-sha256.txt를 사용한다. [RBXL](build/GalacticRacing-Meridian.rbxl) · [RBXLX](build/GalacticRacing-Meridian.rbxlx) · [검증 결과](docs/MERIDIAN_REPORT.md) · [F5 시승표](docs/MERIDIAN_STUDIO.md)

다음 작업: Windows/macOS F5에서 초기 로딩·슬립·분기·반중력 지면·카메라를 먼저 검사하고 2인/4인/8인 세션을 확인한다. 실기 전 통과/출시로 판정하지 않는다.


> **2026-12-10 — Phase 2R 방향 전환 (소유자 결정).** [새 작업 지시문](work/PHASE_2R_OPEN_TERRAIN.md)이 카트라이더 물리 재현 요구에 우선한다. 새 목표: Mario Kart World의 접근성/개방감과 Galactic Racer의 고속 지면 부양, 광대한 지형 및 분기 경로. 아래 기존 내용은 변경 전 기준이며 충돌하는 조작·물리·트랙 조건은 더 이상 필수가 아니다. 나머지 기획 유지.


**최신: [Orbital Foundry 후보](build/GalacticRacing-Foundry.rbxl)**. 원격 main cef79d1, PR 작업 시작 8d66b58, 소유자 충돌 승인 기준 dc3d3ef. 같은 Draft PR의 최종 HEAD가 인도 기준이다. [검증/재현](docs/FOUNDRY_VALIDATION.md) · [F5/멀티 검수](docs/FOUNDRY_STUDIO.md). 아래 P1A와 P1은 보존된 기준선.

**현재 인도판은 [P1A RBXL](build/GalacticRacing-P1A.rbxl)**. [전후 결과](docs/PHASE_1A_HANDLING_REPORT.md)와 [한 바퀴 A/B 절차](docs/STUDIO_PHASE_1A.md)를 먼저 확인한다. 다음 작업은 Windows/macOS Studio 시승과 소유자 판정이다. 아래는 P1 기준선 인수인계다.

**상태: 테스트 빌드 제공, Phase 1 유지.** [Draft PR #1](https://github.com/darkkyoung/Roblox_GalacticRacing/pull/1), 브랜치 `phase/1-driving-race-core`; main 기준 `cef79d141ce6f08a93c015863d1cccacf308428f`. [검증된 실행 소스/빌드 SHA](https://github.com/darkkyoung/Roblox_GalacticRacing/commit/1f1cf6a6016ae6ee3aea4c0bbcc1030768bac03e): `1f1cf6a6016ae6ee3aea4c0bbcc1030768bac03e`. 전달 문서까지 포함한 최신 SHA는 PR Head에서 확인한다.

1. [실행 파일](build/GalacticRacing-P1.rbxl)을 Studio에서 F5. 첫 화면의 3초 카운트다운부터 한 대로 진행한다. 실제 입력·화면·서버 부팅은 이 환경에서 실행하지 못했으므로 READY와 한 랩을 먼저 확인한다.
2. [시승표](docs/STUDIO_PHASE_1.md)에 장치/FPS, 벽 충돌, R 복구, 출발/순간/일반 부스터, 6랩 완주, 키·카메라 변경, Enter 재시작, live sentinel 결과를 적는다. 본인 플레이 승인 전 Phase 2 금지.
3. [주행 근거](docs/REFERENCE_HANDLING.md), [교체 계약](docs/DRIVING_AND_TRACK.md), [검증 보고서](docs/PHASE_1_VALIDATION.md), [검사 로그](evidence/checks.txt)와 [서버 상태 CSV](evidence/session.csv)를 대조한다. `python3 scripts/install.py && python3 scripts/check.py`가 재현 명령. Linux CLI 17그룹 통과, 빌드 검증 성공. 원작 계측·정량 동등성 없음.
4. 최종 맵/모델/art는 사용자 소유. 일반 Rojo는 세 코드 폴더만 관리한다. 실기에서 고쳐야 할 때 같은 PR에 코너 번호·입력 시각·속도/슬립/충전량을 남긴다. 첫 수정 범위는 판정, 입력 지연, 카운터, 카메라 중 재현된 문제 한 가지로 제한한다.

장기 결정은 AGENTS.md, README.md, ROADMAP.md, docs/DESIGN_DECISIONS.md(D-001~047), docs/GAME_DESIGN_DOCUMENT.md, docs/TECHNICAL_DESIGN.md 및 work/PHASE_1.md가 기준이다. 실제 멀티/몸싸움, 팀 정산, AI, 기체 성장·경제, 모바일, 운영 게시 및 수익화 미구현. 이번 결과로 관련 정책 승인이나 향후 배포를 대신하지 않는다.
