"""Reproducible Studio + Rojo playtest download, only the active candidate."""
from pathlib import Path as P
import hashlib
import json
import sys
import zipfile
from io import BytesIO

version = "v0.23"
stem = "GalacticRacing-" + version
project = P("v023.project.json")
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
assert len(files) == 38
payload = {str(f): f.read_bytes() for f in files}
for ext in ("rbxl", "rbxlx"):
    filename = f"{stem}.{ext}"
    payload[filename] = (build / filename).read_bytes()
payload["PLAY-v0.23.txt"] = """Galactic Racing v0.23  ·  REDWASH CANYON · SINGLE CIRCUIT / 적풍 협곡
Roblox Studio에서 GalacticRacing-v0.23.rbxl을 열고 F5를 누르세요.
XML 형식으로 열려면 동일한 버전의 .rbxlx를 쓰세요. 둘 중 하나만 열면 됩니다.
별도 Rojo, 플러그인, 모델 설치가 필요 없습니다. 나머지 폴더는 편집용 소스입니다.

G  차고에서 기체 6종과 장착 기체의 성능 비교, 마우스 드래그로 회전
경기 시작(P) → 혼자 달리기 → 출격. 같은 서버 2~8인은 멀티플레이 → 매칭 시작.
상점에서 기체, 도장, 추진 잔광을 구매한 뒤 장착할 수 있습니다. 차고 강화는 드리프트 추가 충전량을 단계마다 10%씩 늘립니다.
신규 프로필은 12,500 CR로 시작합니다. 완주 보상은 1,000 CR와 뒤에 들어온 선수당 100 CR입니다.
Studio에서 진행도는 세션 종료 시 초기화됩니다. 구매는 게임 내 CR만 사용하며 실제 결제는 없습니다.
왼쪽 아래 두 슬롯은 각각 한 경기 1회입니다. 사용 성공 시에만 소모합니다.
기본 Q는 정면 충돌을 한 번 막는 5초 실드, E는 도약 가능한 1.5초 오버차지입니다.
블링크는 60 stud 전방 이동, 앵커는 5초 조향 보조, 페이즈는 2초간 기체와 이동 장치를 통과합니다.
블링크는 착지 공간이 있어야 발동합니다. 닫힌 격벽 10~50 stud 앞에서 사용해 보세요.
접속 중 종류별 3개를 지급합니다. 장비 메뉴에서 무료 보급을 누르면 3개씩 다시 채웁니다.
연두색 격벽은 8초 개방 후 5초 폐쇄됩니다. 닫히면 중앙 본선으로 가세요.
오른쪽 파란 송곳바위 틈새는 Shift와 조향으로 진입하고 왼쪽 폐광 갱도는 연두색 개방 표시를 확인하세요.
적풍 협곡은 본선 8,400 stud, 3랩입니다. 첫 주행은 중앙 본선을 따라가는 편이 쉽습니다.
1이 보일 때 W 또는 ↑를 눌러 출발 순간 90~100%에 맞추세요.
WASD 또는 방향키로 가속, 제동, 조향합니다. R은 안전 지점 복귀입니다.
왼쪽 Shift와 좌우 조향을 함께 누르면 드리프트합니다. 기체가 안쪽을 향하면서 이동 방향은 지연됩니다. 놓으면 빠르게 직진으로 복귀합니다.
접지 상태로 미끄러지면 부스터가 추가 충전됩니다.
하늘색은 가속, 연두색은 충전, 황금색은 점프대입니다. 붉은 경고등은 이동 장애물입니다.
낙조 절벽 진입 전 연두 패드를 밟고 왼쪽으로 이동한 뒤 황금색 화살표가 보일 때 왼쪽 Ctrl을 한 번 누르세요.
수동 부스터가 작동하고 전진 속도가 204 stud/s 이상일 때 점프대 중앙으로 진입하세요.
도약 후 W를 유지하고 금빛 고리 중심에 맞춰 짧게 조향하세요. 착지하면 에너지 22%p와 가속을 얻습니다.
부스터가 없으면 흰 화살표를 따라 중앙 본선으로 가세요.
K  키 설정, 음량, 화면 효과 조절
Enter  결과 후 메인 복귀

편집 빌드 명령
rojo build v023.project.json -o GalacticRacing-v0.23.rbxl

이 패키지는 소유자 시승용입니다. 실제 Studio와 기기별 프레임 속도 검수는 대기 중입니다.
""".replace("\n","\r\n").encode("utf-8-sig")
payload["SHA256-v0.23.txt"] = "".join(
    f"{hashlib.sha256(data).hexdigest()}  {name}\n" for name, data in sorted(payload.items())
).encode()
memory = BytesIO()
with zipfile.ZipFile(memory, "w") as archive:
    for name, data in sorted(payload.items()):
        info = zipfile.ZipInfo(stem + "/" + name, (2026, 12, 24, 0, 0, 0))
        info.external_attr = 0o100644 << 16
        archive.writestr(info, data, compress_type=zipfile.ZIP_DEFLATED)
if "--check" not in sys.argv:
    target.write_bytes(memory.getvalue())
with zipfile.ZipFile(target) as archive:
    assert archive.testzip() is None
    assert len(archive.namelist()) == len(payload)
    for name, data in payload.items():
        assert archive.read(stem + "/" + name) == data
print("PASS v0.23 Studio ZIP with guide and all sources", len(payload), "files")
