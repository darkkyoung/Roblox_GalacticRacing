# Flight Deck · Phase 4 인도 및 검증

**대상:** 같은 Roblox 서버에 접속한 실제 플레이어들이 걸어 다니는 공용 격납고. 기준 시승 0727956, 최신 지시 9d836e7, 개발 PR #1. 이전 판의 캐릭터 자동 생성 중지 + 개인 전시기 고정 카메라는 공용 3D 로비가 아니었다. 새 후보는 차고/대기 UI를 실제 로비 위에 열고 닫는다. 경기와 인벤토리는 참여자에게만 전송한다.

**시작:** [RBXL](../build/GalacticRacing-FlightDeck.rbxl) 또는 [RBXLX](../build/GalacticRacing-FlightDeck.rbxlx) → Studio F5. 아바타로 이동하거나 상단 경기(P)·차고(G)·설정(K)을 사용한다. 출격/차고 콘솔에도 접근할 수 있다. 솔로 확인은 경기 → 타임어택 → 출격. 다른 사람과 같이 달리려면 개인 스피드 등 멀티 방식을 선택한다.

| 단계 | 실제 동작 |
|---|---|
| 입장·복귀 | 서버의 Avatars가 동일한 FlightDeck/Arrival에서 Roblox LoadCharacterAsync로 캐릭터를 생성한다. Humanoid의 기본 이동·이름표·네트워크 복제를 사용한다. 사망 시 재생성한다. Lobby와 Queue에서는 Custom 카메라가 내 Humanoid를 따라간다. |
| 격납고 | 128×88 stud 공용 갑판, 보행로, 정비 크래들, 비어 있는 전시 기체, 출격·차고 표지. 로비 대역 NPC 없음. 서버 가입 상한 기본 32명(Foundry/LobbyCapacity, 플랫폼 정원도 적용); 경기 8명 제한과 독립이다. 같은 서버 범위이며 전 서버를 하나로 모으지 않는다. |
| 개인 차고 | 6종을 소유/잠김/장착 상태로 탐색. 로컬 ViewportFrame에서 회전·확대, 기체별 보관 상태/등급·레벨·부품·도장과 실효 성능 표시. 같은 3개 성능군을 명시한다. 랭크는 레벨만 평준화. 유료 구매 없고 기존 비용·확률·보상 계약을 사용한다. |
| 참가 | 모드 8종, 세 환경과 구리 스프린트. 가벼운 항로도만 표시한다. 빠른 참가, 공개 방 개설/목록/참가, 서버 발급 코드 방. 공개 방 목록에는 코드 방 미노출. 실명 입력·사용자 정의 방 이름·가짜 플랫폼 초대 없음. |
| 방과 출격 | 멤버 이름·기체·등급·팀·준비 상태. 입장 순 첫 사람 방장, 이탈 시 다음 사람이 승계. 개인 2–8명, 팀 4/6/8명 교대로 배정, 랭크 동일 등급. 방장 포함 전원 명시적으로 준비해야 출발. 8명 전원 준비 시 자동 출발. 방 ID·revision과 멤버십을 서버가 확인한다. |
| 로딩 | 서버는 출격자 캐릭터만 제거한다. Lobby의 다른 사람들과 공용 지형은 유지. SceneLease가 각자의 클라이언트에서만 선택된 레이스 월드를 생성한다. Ready(match ID, loading ticket)는 방의 준비 버튼과 별도. 전원 로드 전에는 카운트다운이 진행되지 않는다. 이탈·120초 초과 시 취소·복귀. |
| 경기·결과 | 고유 매치 ID로 입력/아이템/퇴장과 스냅샷 분리. 기존 60Hz 시뮬레이션과 20Hz 전송, 접촉·카메라 유지. 실제 이름/순위·팀·완주 시간차 표시. 시간차는 실제 완주 시간끼리만 계산. 결과는 실제 인간 완주자 최대 3명의 이름과 기체로 시상대 구성. DNF 보상 없음. 타임어택 개인 최고/고스트는 코스 리비전별 세션 기록이다. |
| 재참가 | 개별 로비 복귀 또는 본인 동의로 재대기. 다른 플레이어를 강제로 재참가시키지 않는다. 전원 완주·DNF 확정 후 18초면 남은 인원도 자동 복귀. 자유 탐사는 직접 K에서 이탈한다. 서버 진행 중 재접속은 경기에 재삽입하지 않고 로비에서 시작한다. |

**재사용 범위.** deck.project.json에서만 새 Director/Rooms/Avatars/Flight/Concourse와 격납고를 연결했다. Passage Routes/RoadArt, SceneLease/MeshView, ChaseRig, mixer, Series/Fleet, Session/League/Arcade/Contact는 기존 파일을 그대로 참조한다. 방장 시작과 자동 출발 정책은 위와 같은 로컬 테스트 규칙이다. 스피드전에 성적 보정이나 AI 충원은 없다. 연습의 페이스 기체와 타임어택 고스트는 별도다. 3-A 시승에서 트랙 교체·출격·길 찾기·개방/협로 변화·교량·카메라와 FPS는 만족, 엔진/SFX·K 음량 메뉴·전체 평가는 보통, 협곡/터널 주행은 미채점이었다. 오디오나 터널의 실기 승인을 뜻하지 않는다.

**검증 범위.** [원본 로그](../evidence/deck-checks.txt), [지문](../evidence/deck-sha256.txt), [실기 절차](FLIGHT_DECK_STUDIO.md).

| 검증 | 결과 |
|---|---|
| P1 → Passage 이전 회귀 | check.py, check_foundry.py(Foundry/Meridian/Grand Tour 포함), check_passage.py, 3-A 지문 통과. 6랩/48게이트 원본 및 새 3개 환경×6종 기체를 포함한 24회/48랩/464게이트 자동 주행 재검사. |
| 실제 새 서버 모듈 + 합성 서비스 | 2/3/4/6/8개 서로 다른 ID; 두 팀 모드 균등 편성, 공개/코드 방, 잘못된 인원/등급/코스 revision, 만원 시 다른 방, 중복 참가·출발, 방장 승계, 준비 토글, 오래된 준비·경기 입력/퇴장, 입력량 제한, 두 경기 격리 확인. |
| 출입 및 종료 | 서버 아바타 모듈에 Character 서비스 대역 연결. 이름·스폰 지정, 죽음/리스폰, 출격자 제거, 비참가자 보존, 타임아웃 복귀 검사. 실제 주행 코어로 스프린트 완주, 1회 보상/최고기록/고스트, 자동 로비 복귀/재참가, 이탈·DNF/프로필 복원 확인. |
| 앱·파일 | 실제 UI 콜백에 UI 객체 대역 연결. 16:9, 4:3, 세로, 짧은 가로에서 패널 수치/스크롤·선택·회전/확대·방·설정 경로 검사. Rojo 2형식, 독립 바이너리 판독기와 XML 대조: 149개 인스턴스 경로/클래스, 35개 프로그램 원문, 90개 월드 CFrame. |
| **BLOCKED** | 이 환경에는 Roblox Studio가 없어 F5·실제 2/4/6/8 클라이언트·캐릭터 상호 가시성과 이동 동기화·화면의 실제 텍스트와 게임패드 포커스·오디오 청취·프레임타임을 검사하지 않았다. 가상 화면이나 실기 수치를 제출하지 않는다. |

재현: 저장소 루트에서 `python3 scripts/install.py`, `python3 scripts/check.py`, `python3 scripts/check_foundry.py`, `python3 scripts/check_passage.py`, `python3 scripts/check_deck.py`, `sha256sum -c evidence/deck-sha256.txt`. 이전 place와 과거 검증기는 보존되어 있다. 맵/기체 Blender·GLB는 passage/art, 원본 WAV는 passage/audio. [공용 격납고 모델](../deck/editor/FlightDeck.rbxmx)은 편집용이다. 모델만 다른 Place에 복사해도 매치 시스템이 설치되지는 않는다. 격리된 후보에서 FlightDeck/Arrival(SpawnLocation), 두 콘솔의 Play/Garage ProximityPrompt를 보존하고 외형을 교체할 수 있다. 모델 범위 빌드: `.tools/rojo build deck-hangar.project.json -o deck/editor/FlightDeck.rbxmx`.

**남은 경계.** 현재 서버 내 매칭만 제공한다. 실제 크로스 서버 티켓·예약 서버 이동·운영 저장이나 결제는 구현/활성화하지 않았다. 추후 별도 권한이 있는 비공개 QA 경험의 서로 다른 로비 서버 2개 및 경기 Place에서만 테스트한다. 서버측 만료 티켓·예약/중복 방지·실패 복귀 어댑터를 먼저 추가하고, 서로 다른 서버에서 같은 티켓으로 진입, 만료·중복 거부, 이동 실패 뒤 재대기 및 원래 로비 복귀를 실제 Roblox 플레이어 앱으로 검사해야 한다. 현 후보의 Studio 전용 진입 제한은 유지한다. [공식 Studio 테스트 가이드](https://create.roblox.com/docs/studio/testing-modes) · [Player](https://create.roblox.com/docs/reference/engine/classes/Player) · [Teleport](https://create.roblox.com/docs/projects/teleport).
