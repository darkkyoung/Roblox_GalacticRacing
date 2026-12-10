# Technical Design — Draft v0.1

2026-12-10 · Phase 0.4 제안 · 구현 승인 전

## 목표와 경계

[DESIGN_DECISIONS.md](DESIGN_DECISIONS.md) D-001~D-035 및 [GAME_DESIGN_DOCUMENT.md](GAME_DESIGN_DOCUMENT.md)가 요구사항 기준이다. 아래 아키텍처·수치·도구 선택은 검증 및 소유자 승인 전 제안이다. 원작 카트라이더 내부 코드 및 파라미터 미확보. 후기 9·X·V1 참조 주행 데이터를 합법적으로 관찰해 독립 구현한다.

## 1. 작업 환경

- Roblox Studio + Luau --!strict, GitHub 코드·문서 관리, Rojo 부분 관리 후보. 소유자가 Studio에서 제작하는 모델과 맵은 코드 동기화가 삭제하지 않도록 경로와 소유권을 분리한다.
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

## 5. 성장/경제 데이터

기체 정의와 소유 인스턴스 분리. 소유권·레벨/XP·부품·외형·재화 잔액·도전과제·등급별 랭크 등은 서버에서 검증 및 저장. 등급 고정, 강화 상한, 랭크전 강화 평준화는 제안이며 정책 승인 전 확정하지 않는다. 외형 과금 원칙 유지, 프리미엄 재화와 유료 시즌 패스가 성능 획득에 영향을 주지 않는 방안 검토. 저장 스키마 버전 및 중복 지급 방지 설계는 경제 단계에서 테스트.

## 6. Phase 1 후보 범위 및 종료 조건

소규모 테스트 트랙 1개, 기준 테스트 기체 1종, PC 입력 및 재설정 기반, 가속·조향·감속·드리프트·순간 부스터·일반 부스터·벽 충돌·복구, 임시 카메라/HUD, 입력 및 주행 텔레메트리. 고급 기술 검증의 첫 세트는 기준 데이터 확보 후 선정. 특수 가속 정책 인터페이스는 검토하되 모든 기체 기능·경제·AI·멀티·랭크·정식 아트는 범위 밖.
종료: 빌드 및 Studio 실제 실행, 반복 가능한 주행 테스트, 결과 기록, 원작 비교 및 미달 항목 공개, 소유자 직접 조작감 승인. 단순 코드 존재는 통과가 아님. 측정 허용 오차와 성능 목표는 베이스라인 확보 후 승인.
