# Technical Design — v0.2

**v0.18.** v018.project.json에서 Circuit과 Pilot이 분기 진입, 격벽 시각, 공중 판정, 장비 효과를 계산한다. Heat와 Director가 경기별 사용과 접속 중 수량을 관리한다. 클라이언트는 이동 장치의 위치와 상태를 반영해 표시한다. [검사와 성능](v0.18.md).

**v0.16 · HYBRID.** v016.project.json의 Circuit과 Pilot이 60Hz 서버 판정과 클라이언트 예측을 공유한다. 비트 16은 드리프트다. 이동 장치와 기체의 상대 운동으로 충돌을 검사한다. 공중 분기의 호 길이를 경기 진행도에 대응시키고 이탈하면 진입 시 게이트를 복구한다. 반구의 112개 면은 한 아틀라스를 공유한다. [빌드, 성능과 검증](v0.16.md).

**v0.15 · Groundline.** v015.project.json으로 별도 빌드한다. 주행·발진·충돌·서버는 v0.14와 공유하고, 지형은 v015/shared에서 주행 높이와 함께 만든다. 창은 16면에 공통 배경을 분할 표시하고, 효과 전용 ScreenGui를 HUD의 안전 영역과 분리한다. [검증과 부품 대체 경로](v0.15.md).

**OVERDRIVE.** overdrive.project.json으로 별도 빌드한다. 60Hz 서버에서 출력과 파괴·복귀, 패드와 슬립스트림을 판정하고 클라이언트는 주행을 예측해 후방 카메라, HUD와 추진 효과를 표시한다. [검증과 모델 대체 경로](OVERDRIVE.md).

**Apex S.** apex_s.project.json은 Apex 서버와 기체, 카메라를 공유한다. 연속 폭 함수로 충돌·노면을 맞추고 곡선에 따라 메시 밀도를 조절한다. [모델 계측과 검증](APEX_S.md).

**Apex.** apex.project.json은 이전 기체, 벽 반응과 카메라를 공유한다. 서버와 클라이언트는 연속 스플라인 위에서 같은 주행 모델을 사용한다. [구현 및 검증](APEX.md).

**Airframes.** airframes.project.json이 Plaza의 서버와 주행 모듈을 재사용한다. Shipyard에서 형상과 추진구 좌표를 만들고 HullView에서 재질별 메시 또는 기본 부품으로 구성한다. [형상 비교 및 빌드](AIRFRAMES.md).

**Zenith Plaza.** plaza.project.json이 기존 Zenith 코스와 서버 모듈을 재사용하며 서버·예측은 같은 Arcade와 plaza-1 기록 식별자를 사용한다. 벽 탐지는 현재 장면의 로컬 가림 처리에 사용한다. 광장 중계는 서버 시각을 받아 클라이언트에서 계산한다. [기술 검증](PLAZA.md).

**Zenith.** zenith.project.json에서 세 코스의 지형과 섹터, 체크포인트, 부양 제어를 서버와 로컬 예측에 공유한다. 한 방향 이륙선과 공중 게이트 예외, 마지막 유효 지점 복귀를 검증한다. SceneLease 한 개가 480 stud 단위로 화면 주변 지형을 교체한다. zenith-1 기록은 이전 판과 분리한다. [검증](ZENITH.md).

**Phase 4 실행 후보:** deck.project.json. 서버 Avatars/Rooms/Director와 로컬 Concourse/Flight를 분리. 영속 프로필·튜닝·트랙과 기존 SceneLease는 이전 모듈 사용. [상태/요청 검증 및 출시 경계](FLIGHT_DECK.md).

**3-A 출격 계약:** passage.project.json의 격리된 후보는 route revision + course + match, 단일 생성/LOD 작업자, 서버 Ready 로스터 장벽 및 일반 Sound 믹서를 사용한다. 경계·높이·지붕·경로 인지의 공통 데이터와 서비스 대역/실기 경계는 [구현 보고서](PASSAGE_REPORT.md)에 기록했다.

**Phase 3:** Series가 서버/예측/차고의 코스 메타데이터 및 동급 선체를 공유한다. 경기 소유권·점수·보상과 렌더링은 분리한다. 메시/대체 형상 계수, 지면 LOD 및 연출 예산은 [검증 보고서](GRAND_TOUR.md)에 기록했다.

**2R-A 카메라:** 예측된 바디의 실제 추진 상태 → 클라이언트 ChaseRig → CameraClearance → 로컬 Camera/SpeedFX. 권위 판정에는 피드백하지 않는다. [수치·설정·가림·검증](MERIDIAN_CAMERA.md).


현재 2R 후보: `Course`가 지면·미분·암주·분기를 공유하고 `Sectors`가 순방향 증거면을 검증한다. `Arcade`는 트랙 방향을 입력받지 않는다. `Contact`는 잔여시간 스윕, `OpenSession`은 복구/종료를 담당한다. Foundry 예측·보간·프로필을 합성해 사용한다. [구현/오차/미검증 범위](MERIDIAN_REPORT.md).


> **2026-12-10 — Phase 2R 방향 전환 (소유자 결정).** [새 작업 지시문](../work/PHASE_2R_OPEN_TERRAIN.md)이 카트라이더 물리 재현 요구에 우선한다. 새 목표: Mario Kart World의 접근성/개방감과 Galactic Racer의 고속 지면 부양, 광대한 지형 및 분기 경로. 아래 기존 내용은 변경 전 기준이며 충돌하는 조작·물리·트랙 조건은 더 이상 필수가 아니다. 나머지 기획 유지.


통합 후보: 기존 공통 주행/레이스 모듈을 수정하지 않고 별도 foundry.project.json에서 서버 Director, 폐곡선/해석 노면, 시간 버퍼·예측, 같은 정점의 Blender/Studio 렌더를 연결했다. [측정 결과 및 한계](FOUNDRY_VALIDATION.md).

2026-12-10 · Phase 0.4 확정 방향 및 Phase 1 실행 설계

## 목표와 경계

[DESIGN_DECISIONS.md](DESIGN_DECISIONS.md) D-001~D-047 및 [GAME_DESIGN_DOCUMENT.md](GAME_DESIGN_DOCUMENT.md)가 요구사항 기준이다. Rojo 부분 관리와 통합 Phase 1 범위는 확정. 세부 아키텍처·수치·실험 방법은 구현 시 검증할 설계안이다. 원작 카트라이더 내부 코드 및 파라미터 미확보. 후기 9·X·V1 참조 주행 데이터를 합법적으로 관찰해 독립 구현한다.

## 1. 작업 환경

- Roblox Studio + Luau --!strict, GitHub 코드·문서 관리, Rojo 부분 관리 확정. 소유자가 Studio에서 최종 모델·맵을 제작하며 AI는 코드와 테스트 환경만 담당한다. Rojo는 전용 코드 폴더 및 ManagedContent만 관리하고 Content·Workspace의 소유자 자산을 보존한다. 동기화 전후 sentinel 자산 보존을 검증한다.
- 버전 고정, 브랜치/PR 검토, 정적 검사, 순수 계산 모듈 자동 테스트, Studio Play 및 다중 클라이언트 테스트.
- 개발/검증/운영 Place 분리 제안. 운영 게시와 사용자 데이터 변경은 소유자 명시 승인.
- 공식 참고: https://create.roblox.com/docs/projects/rojo/partially-managed

## 2. 모듈 구조 (후보)

- Shared/InputActions: 입력 의미 및 재설정 스키마.
- Shared/VehicleDefinition: ID, 등급, 기본 스탯, 특수 가속 정책 ID, 시각 모델 참조.
- Shared/VehicleStats: 기본 성능·레벨·부품 효과를 계산하는 순수 함수.
- Shared/DrivingCore: 주행 상태 및 입력을 받는 공통 시뮬레이션, 가속/조향/그립/횡속/드리프트/부스터.
- Shared/BoostPolicies: 기체별 특수 가속 구현과 명시적 중첩/발동 조건.
- Client/InputController, CameraController, VehiclePresentation, RaceHUD, Telemetry.
- Server/RaceService, VehicleAuthority, Matchmaking, Inventory, Economy, Persistence, RankService. 초기에는 필요한 모듈만 구현.
- Track contract: 출발점, 체크포인트 순서, 리셋 지점, 랩/구간형 메타데이터. 트랙의 시각 모델과 경기 판정 데이터 분리.

## 3. 물리 검증

후보 A: 힘/제약 기반 강체 + 독립적인 횡방향 그립 제어. 후보 B: 고정 스텝 운동학 기반 + swept collision. 후보 C: 혼합. 하나를 문서에서 단정하지 않고 단일 기준 기체 및 동일 블록아웃 트랙에서 비교 후 결정. 부양은 외형/물리 분리 우선 검토. 고급 드리프트는 입력과 물리 상태의 결과로 재현하며 강제 콤보 보너스를 임의로 추가하지 않는다.
실험: 가속·감속 곡선, 회전 반경, 드리프트 각/속도 손실, 게이지, 순간 부스터, 벽 충돌, 복구, 점프/착지, FPS 차이, 다중 입력의 일관성. 기준 원작 관측치와 오차 기준은 확보 후 확정. 기록이 없는 항목은 미검증 표시.

## 4. 네트워크 및 보안

서버 권위 및 클라이언트 예측/보정 후보 평가. 클라이언트 좌표, 속도, 랩, 재화, 기체 스탯을 신뢰하지 않는다. 입력 검증, 이동 가능 범위, 순서 있는 체크포인트, 경기 상태, 서버 보상, 중복 지급 방지. 2/4/8인 다중 클라이언트 및 지연/패킷 변동 상황에서 충돌과 결과 일관성 검증. Roblox Server Authority 기능의 실제 가용성 및 호환성 확인 전 필수 의존성으로 채택하지 않는다.
참고: https://create.roblox.com/docs/scripting/security/network-ownership 및 https://create.roblox.com/docs/projects/server-authority

## 5. 성장/경제 데이터 (후속 범위)

기체 정의와 소유 인스턴스 분리. 소유 인스턴스에 현재 등급, 레벨/XP, 6종 부품, 외형 저장. 승급 및 확률 실패 허용, 레벨 상한 테스트 후 결정. 랭크전은 현재 등급 동일 매칭, 레벨 효과 평준화, 장착 부품 인정. 승급/강화 확률, 실패 결과, 가격 및 레벨 기준 수치는 미정. 경기 시작 시 서버가 스탯 스냅샷을 고정하는 안.
일부 유료 강화 재료 허용. 직접 또는 간접 유료 확률형 강화를 제공할 경우 사전 확률/결과 공개, 서버측 PolicyService 제한 적용, 실패 시 차단, 적격성 및 지역 요건 검증을 출시 게이트로 설정한다. 참고: https://create.roblox.com/docs/production/monetization/paid-random-items . Phase 1에서는 결제/확률형 강화/영구 경제를 구현하지 않는다.

## 6. Phase 1 통합 범위

- PC 주행: 소규모 트랙 1개, 기준 기체 1종, 가속/감속/조향/드리프트/게이지/순간·일반 부스터, 부양/고저차, 벽 충돌 및 복구, 기본 추적 카메라와 옵션, 키 재설정, 속도·부스터 HUD.
- 9·X·V1 공개 관측 자료 비교표 및 원작 기술별 증거 수준, 기준 프로파일 선정 이유, 물리 후보 비교. 정확한 수치 없는 경우 추정 명시.
- 경기 코어: 상태 머신, 카운트다운, 순서/방향 있는 체크포인트, 랩 및 구간형 트랙 공통 계약, 타이머, 순위, 완주·DNF·리셋·재시작. 실제 트랙은 하나, 다른 형식은 합성 테스트.
- 한 명의 실제 플레이어로 통합 테스트; 다인 순위/팀 인원 검증은 합성 데이터로 실시. 공개 멀티/실제 몸싸움 최종 검증은 Phase 2. UI에 AI나 가짜 참가자를 표시하지 않는다.
- 코어 모듈 자동 테스트 및 Studio 실제 실행을 구분. 입력/상태 텔레메트리, FPS 차이, 체크포인트 우회, 역주행, 중복 완료 등 테스트. 런타임 도구 부재 시 BLOCKED로 표기.
- 세부 실행 및 제출 계약: [../work/PHASE_1.md](../work/PHASE_1.md).

종료: 코드·빌드·테스트 결과·실행 방법·한계 보고, 소유자 직접 플레이 승인. 원작 완전 동일성 및 실제 Studio 검증 없는 PASS 주장 금지.

### Phase 1 반영
이 문서의 후보 중 고정 스텝 운동학 + 연속 벽 충돌을 선정했다. [구현·교체 계약](DRIVING_AND_TRACK.md)과 [계측 및 한계](PHASE_1_VALIDATION.md)를 참고한다. 실제 Studio에서의 취급성·프레임 및 라이브 동기화는 아직 검수하지 않았다.
