# Galactic Racing — Roblox

> Phase 0.4 · 2026-12-10 · 기획 방향 확정 / Phase 1 작업 준비 완료 (구현 미착수)

## 프로젝트 비전

후기 카트라이더 9·X·V1 세대의 조작, 차량 물리 및 고급 주행 메커니즘을 독립 구현하는 SF 아케이드 레이싱. Star Wars: Galactic Racer에서 영감을 받은 지면 부양형 기체와 독자적 세계관을 결합한다.

## 확정 사양

- 누구나 쉽게 진입, 원작 기본 키 및 자유 키 변경, 고급 기술 재현, 원작 수준 몸싸움. 9·X·V1 비교를 통한 공통 주행 물리, 원작식 추적 카메라 및 옵션.
- 다양한 기체 유형과 특수 가속, 5등급(일반·레어·에픽·레전드·유니크), 중간 성능 격차. 6종 성능 부품, 레벨 강화, 확률적 강화 실패 및 상위 등급 승급. 최대 레벨 테스트 후 결정.
- 개인 스피드/아이템 2~8인, 팀 스피드/아이템 2:2·3:3·4:4, 타임어택. 동일 등급 랭크전, 레벨 평준화 및 부품 효과 인정. 스피드전 후순위 보정 없음. 아이템전 원작+독자 아이템.
- 순환형 및 구간형 트랙, 평균 2~4분. 연습 모드 AI 허용, 멀티 AI 충원 금지.
- 기체 획득: 게임 재화 구매 및 도전과제, 유저 간 거래 없음. 일반·프리미엄 재화, 외형/연출/시즌 패스 및 일부 성능 강화 재료 유료 제공 허용. 유료 확률형 강화 연결 시 정책 검증 필수; 구체적 과금 한도 미확정.
- 3D 로비 + UI, 스타일라이즈드 반실사, 독자 SF 세계관. PC 우선 후 모바일.
- GitHub + Rojo 부분 관리, AI 코드·테스트 환경 제작, 소유자 최종 맵·모델 제작.

## 문서

| 파일 | 역할 |
| --- | --- |
| [AGENTS.md](AGENTS.md) | 개발 작업 규칙 |
| [Design Decisions](docs/DESIGN_DECISIONS.md) | D-001~D-047 확정 사항 |
| [GDD v0.4](docs/GAME_DESIGN_DOCUMENT.md) | 전체 게임 기획 |
| [Technical Design v0.2](docs/TECHNICAL_DESIGN.md) | 기술 설계 및 검증 |
| [ROADMAP.md](ROADMAP.md) | 단계별 목표와 게이트 |
| [DEVLOG.md](DEVLOG.md) | 개발 이력 |
| [PROJECT_HANDOFF.md](PROJECT_HANDOFF.md) | 인수인계와 현재 상태 |
| [work/PHASE_1.md](work/PHASE_1.md) | Phase 1 실제 작업 지시문 |

## Phase 1

주행 엔진과 경기 코어를 동시에 구현한다. 단일 테스트 기체 및 소규모 테스트 트랙 1개, PC 입력/드리프트/부스터/충돌/카메라/HUD, 체크포인트/랩/구간형 계약/순위/완주/리셋. 실제 멀티, AI, 경제, 강화, 아이템, 정식 모델·맵, 모바일은 후속.
실행 전 최신 원격 HEAD 및 문서를 확인하고 전용 브랜치와 draft PR에서 작업한다. 실제 Studio 검증 및 소유자 플레이 승인 전 완료로 표시하지 않는다.

## 참고 및 원칙

- [Star Wars: Galactic Racer](https://www.starwars.com/games-apps/star-wars-galactic-racer) 및 카트라이더 PC 원작 후기 세대. 보호 자산·소스 복제 금지. 원작 내부 수치 및 동일성 미검증.
- [Roblox 부분 관리 Rojo](https://create.roblox.com/docs/projects/rojo/partially-managed), [IP 정책](https://create.roblox.com/docs/production/publishing/ip-guidelines), [유료 확률형 아이템 정책](https://create.roblox.com/docs/production/monetization/paid-random-items).

현재 코드, Rojo 설정, Studio Place, 빌드·실행 검증 없음. 소유자 실행 지시 후 개발 시작. 확정 요구사항과 세부 설계 제안을 구분하고 공개 배포는 별도 승인.
