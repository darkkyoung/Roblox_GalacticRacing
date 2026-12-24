"""Reproducible Studio + Rojo playtest download, only the active candidate."""
from pathlib import Path as P
import hashlib
import json
import sys
import zipfile
from io import BytesIO

version = "v0.20"
stem = "GalacticRacing-" + version
project = P("v020.project.json")
build = P("build")
target = build / (stem + ".zip")
files = {project}


def dependencies(node):
    if not isinstance(node, dict):
        return
    for key, value in node.items():
        if key == "$path":
            src = P(value)
            assert src.is_file() and not src.is_absolute() and ".." not in src.parts
            files.add(src)
        else:
            dependencies(value)


dependencies(json.loads(project.read_bytes()))
assert len(files) == 21
payload = {str(f): f.read_bytes() for f in files}
for ext in ("rbxl", "rbxlx"):
    filename = f"{stem}.{ext}"
    payload[filename] = (build / filename).read_bytes()
payload["PLAY-v0.20.txt"] = """Galactic Racing v0.20  ·  SAFFRON RIFT · REFORGED / 황금 균열
Roblox Studio에서 GalacticRacing-v0.20.rbxl을 열고 F5를 누르세요.
XML 형식으로 열려면 동일한 버전의 .rbxlx를 쓰세요. 둘 중 하나만 열면 됩니다.
별도 Rojo, 플러그인, 모델 설치가 필요 없습니다. 나머지 폴더는 편집용 소스입니다.

G  차고에서 기체 6종과 장착 기체의 성능 비교, 마우스 드래그로 회전
P  황금 균열 선택 → 참가. Studio 1인 또는 같은 서버 2~8인
왼쪽 아래 두 슬롯은 각각 한 경기 1회입니다. 사용 성공 시에만 소모합니다.
기본 Q는 정면 충돌을 한 번 막는 5초 실드, E는 도약 가능한 1.5초 오버차지입니다.
블링크는 60 stud 전방 이동, 앵커는 5초 조향 보조, 페이즈는 2초간 기체와 이동 장치를 통과합니다.
블링크는 착지 공간이 있어야 발동합니다. 닫힌 격벽 10~50 stud 앞에서 사용해 보세요.
접속 중 종류별 3개를 지급합니다. 장비 메뉴에서 무료 보급을 누르면 3개씩 다시 채웁니다.
연두색 격벽은 8초 개방 후 5초 폐쇄됩니다. 닫히면 중앙 본선으로 가세요.
오른쪽 파란 암석 틈새는 Shift와 조향으로 진입하고 왼쪽 폐수로는 연두색 개방 표시를 확인하세요.
황금 균열은 본선 8,400 stud, 3랩입니다. 첫 주행은 중앙 본선을 따라가는 편이 쉽습니다.
1이 보일 때 W 또는 ↑를 눌러 출발 순간 90~100%에 맞추세요.
WASD 또는 방향키로 가속, 제동, 조향합니다. R은 안전 지점 복귀입니다.
왼쪽 Shift와 좌우 조향을 함께 누르면 드리프트합니다. 기체가 안쪽을 향하면서 이동 방향은 지연됩니다. 놓으면 빠르게 직진으로 복귀합니다.
접지 상태로 미끄러지면 부스터가 추가 충전됩니다. 
하늘색은 가속, 연두색은 충전, 황금색은 점프대입니다. 붉은 경고등은 이동 장애물입니다.
건조 호수에서 연두 패드를 밟고 왼쪽으로 이동한 뒤 황금색 화살표가 보일 때 왼쪽 Ctrl을 한 번 누르세요.
수동 부스터가 작동하고 전진 속도가 204 stud/s 이상일 때 점프대 중앙으로 진입하세요.
도약 후 W를 유지하고 금빛 고리 중심에 맞춰 짧게 조향하세요. 착지하면 에너지 22%p와 가속을 얻습니다.
부스터가 없으면 흰 화살표를 따라 중앙 본선으로 가세요. 청람 환승구의 분기는 왼쪽, 유리빙하 협만은 오른쪽입니다.
관측실은 격납고 정면의 두 단말기를 지나 원형 바닥을 향해 걸어가면 보입니다.
K  키 설정, 음량, 화면 효과 조절
Enter  결과 후 공용 격납고 복귀

편집 빌드 명령
rojo build v020.project.json -o GalacticRacing-v0.20.rbxl

이 패키지는 소유자 시승용입니다. 실제 Studio와 기기별 프레임 속도 검수는 대기 중입니다.
""".replace("\n","\r\n").encode("utf-8-sig")
payload["SHA256-v0.20.txt"] = "".join(
    f"{hashlib.sha256(data).hexdigest()}  {name}\n" for name, data in sorted(payload.items())
).encode()
memory = BytesIO()
with zipfile.ZipFile(memory, "w") as archive:
    for name, data in sorted(payload.items()):
        info = zipfile.ZipInfo(stem + "/" + name, (2026, 12, 22, 0, 0, 0))
        info.external_attr = 0o100644 << 16
        archive.writestr(info, data, compress_type=zipfile.ZIP_DEFLATED)
if "--check" not in sys.argv:
    target.write_bytes(memory.getvalue())
with zipfile.ZipFile(target) as archive:
    assert archive.testzip() is None
    assert len(archive.namelist()) == len(payload)
    for name, data in payload.items():
        assert archive.read(stem + "/" + name) == data
print("PASS v0.20 Studio ZIP with guide and all sources", len(payload), "files")
