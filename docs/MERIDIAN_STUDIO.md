# Copper Meridian · Studio 실기 검수표 (모두 미실행)

1. 최신 Windows/macOS Roblox Studio에서 [GalacticRacing-Meridian.rbxl](../build/GalacticRacing-Meridian.rbxl) 파일을 열고 F5. Rojo, 3D 파일 가져오기, 플러그인, API Services 설정은 필요 없다. 테스트 전용 시작점이므로 게시하지 않는다. 편집 모드에서는 차고, Play 중에는 로컬에 지형이 생성된다. Output에서 `[GR] MERIDIAN READY`와 지형 준비 후 차고 UI를 확인한다. 처음 생성에 걸린 시간, 오류 및 Mesh 대체 경고를 기록한다.
2. 기본 타임어택·대횡단·Sable에서 **출격**. 3초 후 W 또는 ↑ 가속, A/D 또는 ←/→ 조향, S/↓ 제동·후진. **첫 랩은 Shift나 Ctrl 없이** 청록 표식의 바깥길로 달린다. 두 번째 랩은 2·6번에서 황금 표식의 암주 사이로 들어간다. 미니맵 흰 점은 다음 목표, 밝은 황금 점은 내 기체. 분기 한쪽을 달렸을 때 다른 쪽을 요구하지 않는지, 18섹터 후 완주/보상/복귀를 확인한다.
3. 같은 코너에 Shift를 누른 채 조향 후 손을 뗀다. 반대 입력 없이 접지 회복을 확인. 직선에서 Ctrl 펄스, Space 지속 추진→열 한계→냉각, F 기체 능력을 비교한다. R로 복구 후 펄스/열이 초기화되지 않아야 한다. 좁은 곳에서 옆을 스친 경우와 정면으로 부딪힌 경우의 감속 차이도 기록한다.
4. C로 3개 카메라 거리, K에서 키 변경/속도 연출 완화, T에서 텔레메트리 토글. 직선·능선·착지·암주·분기·LOD 타일 교체를 같은 구간에서 반복하고 화면 떨림/지평선 움직임을 기록한다. 엔진음 지원 실패 시 경고가 한 번만 뜨며 운전은 계속돼야 한다. Studio Device Emulator와 컨트롤러에서는 동시 가속/조향, 추진/능력과 메뉴 접근을 확인한다.
5. 차고에서 Iris로 바꿔 F 직선 분출을 비교한다. 기본 프로필은 두 기체를 소유하고, 완주 두 번(50 XP) 후 Tern이 해제된다. Tern F의 선회와 기울기, 다른 기체의 접지 차이를 같은 장소에서 비교한다. 정비/도장, 타임어택 재도전 고스트, 일방 스프린트, 연습의 페이스 기체, **자유 탐사**의 무보상·경로 이탈 허용을 확인한다. K → 차고로 이탈.
6. Test → Server & Clients에서 2/4/8명으로 실행. 전원 동일 방식·항로 선택→대기→방장 출발(8명 자동). 개인 2–8명, 팀전 4·6·8명 동수, 동급 랭크. 접촉·팀 점수·아이템 X/터치·이탈·재입장·경기 간 격리·완주 보상 한 번을 검사한다. 멀티에 AI가 없어야 한다.
7. 기본 저장은 해당 테스트 서버 메모리다. 프로세스 재시작 후 유지된다고 간주하지 않는다. 별도 승인된 비공개 테스트 Place에서만 서버 폴더의 숫자 Attribute `PrivateQAPlaceId`를 정확한 PlaceId와 일치시키고 Studio API Services를 허용해 격리된 `GR_MERIDIAN_PRIVATE_QA_1`의 저장/복원과 실패 경고를 검수한다. 사용자 서비스에 배포하지 않는다.

**기록 양식**: Studio 버전 / 장치·해상도 / 빌드 SHA / 게임 모드·기체 / 구간·키 / 실제·기대 / Frame ms·보정(stud) / Output·스크린샷 / PASS·FAIL. 반드시 실측 후 판정. 자동 시험의 READY 로그/Blender 렌더는 실기 근거로 쓰지 않는다.

**편집**: [CopperMeridian.blend](../expanse/art/CopperMeridian.blend)와 [GLB 묶음](../expanse/art/Meridian-import.zip)에는 필드, 암벽, 집광기, 표식, 기체 3종과 낮은 해상도의 지면 프록시가 있다. Blender 1단위 = 1 stud, 원본 (x,y,z) → Blender (x,−z,y). 런타임 정밀 지면은 프록시가 아니라 `expanse/shared/Course.luau`다. 코스/장애물 위치는 Course, 룩은 Art에서 변경하고, `blender -b -t 4 --python-exit-code 1 -P scripts/meridian_blender.py`로 다시 생성한다. Blender만 수정해도 권위 판정이 바뀌지는 않는다. `meridian.project.json`은 새 후보를 빌드할 때만 사용한다. 소유자 본 작업 Place에 동기화하지 않는다.
