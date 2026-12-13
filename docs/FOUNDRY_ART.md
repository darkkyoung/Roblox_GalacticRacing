# Orbital Foundry 07 · 아트 원본과 교체

**원본:** art/OrbitalFoundry.blend(Blender 4.3), art/Foundry-exports.zip(GLB와 자체 WAV), art/*-preview.jpg(Blender 렌더, Roblox 캡처 아님). 비공개 제작 후보로 직접 작성한 정점·면·팔레트·절차적 표면 질감과 합성 음원이다. 외부 기성 모델, 보호 자산, 업로드 ID, 음악 샘플은 사용하지 않았다.

주행선은 금속을 운반하는 협곡 고가로다. 밝은 안쪽 선과 적갈색 가장자리가 노면을 구분하고, 난간·고가 지지대·신호봉·가열로와 횡단 트러스를 두었다. 첫 순환로와 같은 시설을 공유하는 82% 지점 결승의 수송 구간이 있다. 독립된 두 번째 맵은 아니다. 3기체는 같은 제작 키트를 공유하며 폭·길이·도장·그립/가속 특성이 다르다.

| 파일/원본 | 기능과 단위 |
|---|---|
| OrbitalFoundry.glb / .blend | 환경 합본 / 편집 장면. 1 DCC 단위=1 stud 기준. GLS 좌표계는 Blender에서 Roblox (x,y,z)→(x,-z,y), GLB는 Y-up. 경로는 월드 원점 기준 |
| KilnRibbon / KilnRibbon_LOD1 | 같은 폐곡선 128/64 단면, 2,560/1,280삼각형. 도로 UV는 단면 폭과 진행 방향, 마지막 이음새 분리. PBR 재질의 금속도/거칠기, 포장된 브러시 질감 |
| COL_Road.glb | 낮은 밀도의 도로 충돌 프록시, DCC 교체용. 게임 판정은 렌더 삼각형 아닌 해석 노면·난간 swept disc |
| Basin.glb | 분지 지형 1,440삼각형. 350개 모듈식 환경 프롭과 구분 |
| Sable / Iris / Tern.glb | 각 300삼각형, 피벗은 차체 중앙, 기수 -Z. 독립 UV·캐노피·추진기·도장 분리 |
| Launch/Gate/Boost/Finish.wav | scripts/audio_kit.py의 가산합성 원본. 기본 빌드는 외부 오디오 없이 조작 가능. 소유자가 나중에 별도 승인·임포트한 Sound를 ReplicatedStorage.FoundryCues 안에 같은 이름으로 둘 경우에만 재생 |

**게임에서 그리는 방법:** 같은 Luau 정점·면을 클라이언트가 재질별 EditableMesh로 묶는다. 메모리·권한·API가 거부되면 생성 오류를 한 번 기록하고 자체 WedgePart 삼각형/기본 지형으로 전환한다. 둘 다 시각 전용이며 서버 충돌에 쓰지 않는다. 프레임마다 트랙을 다시 생성하지 않는다. GLB가 이미 Roblox에 업로드되었다거나 실제 Studio 임포트/성능을 확인했다는 뜻은 아니다. 저사양에서 대체 표시의 인스턴스 수는 특별히 실측이 필요하다.

**편집:** Course.luau(주행선/높이/폭), Art.luau(노면·기체 정점/재질), Scenery.luau(시설 배치)가 공통 원천이다. 복제한 Blender 파일에서 모델 교체 → UV/법선/축/스케일 확인 → GLB export. 정밀 레일을 바꾸면 같은 원천의 서버 기하 및 6랩/접촉 검사를 갱신한다. 외형 변경만 하는 경우 서버 판정을 바꾸지 않는다. 로컬 Studio Importer 사용 시 소유자 별도 Place에서 피벗·스케일·텍스처·권한을 확인한다. 재현: 저장소 루트에서 Blender 4.3와 고정 Luau 도구 설치 후 `blender -b -t 4 -P scripts/foundry_blender.py`, `python3 scripts/audio_kit.py`, `python3 scripts/pack_art.py`.

**fal/Meshy 조사:** Work의 fal 계정은 연결되었지만 balance_exhausted, 생성/업로드 불가. 원본 기체에 대해 읽기 전용 추천 결과에서 Tripo H3.1 등 후보를 확인했다. Rodin V2.5 또한 지시문에 명시된 후보이나 실행/출력/권리 검증 없음. 프롬프트를 유료 작업으로 제출하거나 계정을 연결하거나 자산을 업로드하지 않았다. Meshy Bridge는 [공식 Roblox 소개](https://docs.meshy.ai/en/webapp/plugins/roblox/introduction)를 확인했지만 설치/연결된 Studio가 없어 실행되지 않았다. [Roblox Importer](https://create.roblox.com/docs/studio/importer), [Meshes](https://create.roblox.com/docs/parts/meshes), [EditableMesh](https://create.roblox.com/docs/reference/engine/classes/EditableMesh)와 실제 결과를 구분한다.
