# Zenith · 코스 미리보기와 편집용 모델

| 코스 | Blender 렌더 | GLB 압축 파일 |
| --- | --- | --- |
| 쉬움 · 적동 자오선 | [Sable로 귀환 분지에서 결승선까지](Loop.jpg) | [Loop.zip](Loop.zip) |
| 보통 · 청람 환승구 | [Manta로 천문교 통과](Metro.jpg) | [Metro.zip](Metro.zip) |
| 어려움 · 유리빙하 협만 | [Vector로 푸른 능선에서 강하](Fjord.jpg) | [Fjord.zip](Fjord.zip) |

JPG는 게임의 코스·기체 생성 코드를 사용해 Blender에서 연출한 장면입니다. 기체 배치, 추진광, 조명과 카메라는 촬영용으로 설정했습니다. Studio 실기 화면이나 주행 기록은 별도 검수가 필요합니다.

ZIP을 풀고 Blender의 **파일 → 가져오기 → glTF 2.0**에서 GLB를 여세요. 모델은 노면, 구조물, 표식, 지형, 암석, 랜드마크, 조명 표지의 7개 오브젝트로 나뉩니다. 1단위는 1 stud입니다. 지형은 전체 범위를 96 stud 간격으로 샘플링해 게임의 구역별 로딩과 세부 묘사가 다릅니다. 구조물의 앞뒷면은 양면 재질로 합쳤습니다. 주행 코드와 기체는 GLB에 포함하지 않습니다. 게임은 이 파일을 설치하지 않고도 실행됩니다.

## 다시 생성하기

저장소 루트에서 `.tools/luau`와 Blender 4.3.2를 사용했습니다. 아래 명령은 각 코스의 GLB, ZIP, JPG를 이 디렉터리에 생성합니다.

```sh
for key in Loop Metro Fjord
do
  blender -b -t 4 --python-exit-code 1 -P scripts/zenith_views.py -- "$key"
done
```

경로와 높이는 [Series](../shared/Series.luau), 도로는 [RoadArt](../shared/RoadArt.luau), 배경과 기체는 [Art](../shared/Art.luau)를 수정한 뒤 다시 생성합니다. GLB 편집 내용은 게임에 자동 반영되지 않습니다.

압축 파일의 GLB를 Blender로 다시 열고 레이어별 삼각형 수와 메시 유효성을 검사합니다.

```sh
blender -b -t 1 --python-exit-code 1 -P tests/zenith_export.py
```
