"""Reproducible Studio + Rojo playtest download, only the active candidate."""
from pathlib import Path as P
import hashlib
import json
import sys
import zipfile
from io import BytesIO

version = "v0.16"
stem = "GalacticRacing-" + version
project = P("v016.project.json")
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
payload["PLAY-v0.16.txt"] = """Galactic Racing v0.16  ·  HYBRID
Roblox Studio에서 GalacticRacing-v0.16.rbxl을 열고 F5를 누르세요.
XML 형식으로 열려면 동일한 버전의 .rbxlx를 쓰세요. 둘 중 하나만 열면 됩니다.
별도 Rojo, 플러그인, 모델 설치가 필요 없습니다. 나머지 폴더는 편집용 소스입니다.

G  차고에서 기체 6종과 장착 기체의 성능 비교, 마우스 드래그로 회전
P  적동 자오선 선택 → 참가. Studio 1인 또는 같은 서버 2~8인
1이 보일 때 W 또는 ↑를 눌러 출발 순간 90~100%에 맞추세요.
WASD 또는 방향키로 가속, 제동, 조향합니다. R은 안전 지점 복귀입니다.
왼쪽 Shift와 좌우 조향을 함께 누르면 드리프트합니다. 놓거나 반대로 꺾어 자세를 잡으세요.
접지 상태로 미끄러지면 부스터가 추가 충전됩니다. 빙판은 관성이 오래 남습니다.
하늘색은 가속, 연두색은 충전, 황금색은 점프대입니다. 붉은 경고등은 이동 장애물입니다.
적동 자오선에서 오른쪽 연두 패드를 밟고 황금색 화살표가 보일 때 왼쪽 Ctrl을 한 번 누르세요.
수동 부스터가 작동하고 전진 속도가 204 stud/s 이상일 때 점프대 중앙으로 진입하세요.
도약 후 W를 유지하고 금빛 고리 중심에 맞춰 짧게 조향하세요. 착지하면 에너지 22%p와 가속을 얻습니다.
부스터가 없으면 중앙 본선을 따라가세요. 청람 환승구의 분기는 왼쪽, 유리빙하 협만은 오른쪽입니다.
관측실은 격납고 정면의 두 단말기를 지나 원형 바닥을 향해 걸어가면 보입니다.
K  키 설정, 음량, 화면 효과 조절
Enter  결과 후 공용 격납고 복귀

편집 빌드 명령
rojo build v016.project.json -o GalacticRacing-v0.16.rbxl

이 패키지는 소유자 시승용입니다. 실제 Studio와 기기별 프레임 속도 검수는 대기 중입니다.
""".replace("\n","\r\n").encode("utf-8-sig")
payload["SHA256-v0.16.txt"] = "".join(
    f"{hashlib.sha256(data).hexdigest()}  {name}\n" for name, data in sorted(payload.items())
).encode()
memory = BytesIO()
with zipfile.ZipFile(memory, "w") as archive:
    for name, data in sorted(payload.items()):
        info = zipfile.ZipInfo(stem + "/" + name, (2026, 12, 14, 0, 0, 0))
        info.external_attr = 0o100644 << 16
        archive.writestr(info, data, compress_type=zipfile.ZIP_DEFLATED)
if "--check" not in sys.argv:
    target.write_bytes(memory.getvalue())
with zipfile.ZipFile(target) as archive:
    assert archive.testzip() is None
    assert len(archive.namelist()) == len(payload)
    for name, data in payload.items():
        assert archive.read(stem + "/" + name) == data
print("PASS v0.16 Studio ZIP with guide and all sources", len(payload), "files")
