"""안내서(docs/design/gfx_guide.md)의 "방마다 쓸 부품" 토막으로 방의 첫 모습을 만든다.

    python tools/bake/start_room.py look back_alley_0 <그림을 둘 폴더>       반 해상도로 구워 본다. 저장소에는 아무것도 남기지 않는다
    python tools/bake/start_room.py write back_alley_0                       rooms/back_alley_0.gd 와 look.json 과 words.json 을 만든다
    python tools/bake/start_room.py list                                     토막이 있는 방의 이름

토막은 방의 이름과 치수를 적은 줄과 코드로 되어 있다. 코드에 쓰인 이름(st, rl, wt, ru, dr, s, D, map, GROUND, BACK, CEIL)은 여기서 채운다.
안내서의 글을 그대로 읽으므로, 부품의 인자가 바뀌어 토막이 돌지 않으면 look 이 오류를 낸다. 부품을 고친 뒤에는 그 부품을 쓰는 방을 look 으로 한 번 본다."""
import argparse
import json
import re
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOMS = HERE / "rooms"
GUIDE = HERE.parent.parent / "docs" / "design" / "gfx_guide.md"
TRY = "zz_start"      # look 이 잠깐 쓰는 방의 이름
LOOK = {"exposure": 1.7, "lift": 0.012, "halo": 0.1, "halo_from": 1.2, "halo_top": 7.0, "sharp": 0.5,
        "layers": {"sky": {"sharp": 0.0}, "far": {"sharp": 0.0}}}      # 먼 층은 날을 세우면 윤곽에 밝은 실선이 생긴다


def blocks() -> dict:
    """안내서의 토막들. 이름마다 (너비, 바닥, 천장, 코드, 낱말)"""
    out = {}
    for m in re.finditer(r"\*\*`(\w+)`\*\*([^\n]*)\n+```gdscript\n(.*?)```", GUIDE.read_text(encoding="utf-8"), re.S):
        size = {k: float(v) for k, v in re.findall(r"(너비|바닥|천장) (\d+)", m.group(2))}
        words = re.search(r"^# 낱말: (\{.*\})", m.group(3), re.M)
        out[m.group(1)] = (size["너비"], size["바닥"], size.get("천장", 0.0), m.group(3), json.loads(words.group(1)) if words else {})
    return out


def script(name: str, block: tuple) -> str:
    wide, ground, ceil, code, _ = block
    route, _, seg = name.rpartition("_")
    known = seg.isdigit()      # 튜토리얼은 배치 자료가 다른 데 있다
    map_ = f'MapData.room("route_{route}", {seg})' if known else "{}"
    view = "Kit.view_of(map)" if known else f"[640.0, {wide - 640:.1f}, 160.0, GROUND - 160.0]"
    night = "s.sky(" in code
    # 판의 화소는 2,400만이 한도다. 실내는 너비 2600, 하늘이 트인 방은 3600 까지 1.9 배로 담기고 그보다 길면 너비를 따라 낮춘다.
    # 세로 방은 키를 너비로 바꾸어 같은 셈을 한다. 1.7 배쯤이 되어 물건을 더할 몫이 화소로 3할 가까이 남는다.
    # low 는 바닥판 아래의 흙과 천장 위의 어두운 채움이다. 볼 것이 적으므로 낮은 배율로 담는다
    tall = is_tall(wide, ground)
    long = ground * 1280.0 / 720.0 if tall else wide
    fine = round(1.9 * min(1.0, (3600.0 if tall or ceil == 0 else 2600.0) / long) ** 0.62, 2)
    dark = round(min(1.2, max(1.0, fine * 0.65)), 2)
    zones = f'{{"near": {{"scale": {fine}, "spp": 64}}, "low": {{"scale": {dark}, "spp": 64}}}}' + (".merged(Night.zones())" if night else "")
    floor = next((x for x in code.split("\n") if x.startswith("floor_ = ")), "")
    edge = re.search(r'"z1": ([\d.]+)', floor)
    thick = 13 if "st.road(" in floor else 26      # 경계석과 바닥판의 두께. 바닥 위에서 터진 빛을 이 판이 가린다
    lines = "\n".join("\t" + line for line in code.rstrip("\n").split("\n"))
    device = f'''
	# 나가는 문, 레일, 셔터, 대피 칸처럼 움직이지 않는 장치와 그것이 붙는 벽
	var dev: RefCounted = Devices.new(k)
	dev.base = floor_
	dev.mount(map, "{name}", BACK)
	placed = dev.place(map, "{name}")
	if not (map.get("spikes", []) as Array).is_empty():      # 가시는 바닥과 턱의 부품이 놓았다
		placed.append("spikes")''' if known else ""
    return f'''extends RefCounted

# {name}. tools/bake/start_room.py 가 안내서의 토막으로 만든 첫 모습이다. 여기서부터 고친다.
#     python tools/bake/bake.py shoot {name} --res 0.5 --spp 0.2
#     python tools/bake/bake.py view {name} <그림.jpg> --cam "{';'.join(cams(wide, ground)[:3])}"

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const Night: GDScript = preload("res://tools/bake/parts/Night.gd")
const Street: GDScript = preload("res://tools/bake/parts/Street.gd")
const Rail: GDScript = preload("res://tools/bake/parts/Rail.gd")
const Water: GDScript = preload("res://tools/bake/parts/Water.gd")
const Ruin: GDScript = preload("res://tools/bake/parts/Ruin.gd")
const Drill: GDScript = preload("res://tools/bake/parts/Drill.gd")

const WIDE: float = {wide:.1f}
const GROUND: float = {ground:.1f}      # 바닥의 윗면
const CEIL: float = {ceil:.1f}      # 천장의 아랫면. 0 이면 하늘이 트인 방이다
const BACK: float = -240.0      # 뒷벽의 앞면
const EDGE: float = {float(edge.group(1)) if edge else 9.0}         # 바닥 앞 끝이 게임 면보다 나온 길이

var k: RefCounted = null
var p: RefCounted = null
var map: Dictionary = {map_}
var placed: Array[String] = []
var floor_: int = -1             # 바닥의 덩어리 번호
var glow: Array = []             # 벽에서 먼 등의 번진 빛. 등의 인자에 "glow": glow 를 적으면 여기에 쌓인다

func setting() -> Dictionary:
	return {{
		"view": {view}, "fog_lights": 1,
		"fog": 0.00016, "fog_g": 0.42, "amb": Vector4(0.0040, 0.0070, 0.0125, 0.020),
		"fog_tint": Vector4(0.80, 0.92, 1.0, 0.0), "fog_room": Vector4(240.0, 900.0, 0.5, 0.6),
	}}

func zones() -> Dictionary:
	return {zones}

func beams() -> Array:
	return glow

func rig() -> Dictionary:
	return {{"devices": placed, "hosts": [], "ground": GROUND, "slab": [GROUND, GROUND + {thick:.1f}, EDGE], "moves": []}}

func spots() -> Dictionary:
	return {{}}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	k.zone = "near"
	_room(){device}

func _room() -> void:
	var st: RefCounted = Street.new(k)
	var rl: RefCounted = Rail.new(k)
	var wt: RefCounted = Water.new(k)
	var ru: RefCounted = Ruin.new(k)
	var dr: RefCounted = Drill.new(k)
	var s: RefCounted = Night.new(k, GROUND)
	var D: Array[Vector3] = st.decks(map)
{lines}
'''


def is_tall(wide: float, ground: float) -> bool:
    return wide <= 1280 and ground > 900


def cams(wide: float, ground: float) -> list[str]:
    """그 방을 훑어볼 카메라 자리들. 가로 방은 왼쪽 끝에서 오른쪽 끝까지, 세로 방은 꼭대기에서 바닥까지 화면이 이어지게 나눈다."""
    if is_tall(wide, ground):
        low = ground - 240                                         # 세로 방의 카메라가 내려가는 끝(Kit.view_of)
        n = max(2, round((low - 160) / 660) + 1)
        return [f"640,{160 + (low - 160) * i / (n - 1):.0f}" for i in range(n)]
    n = max(1, round((wide - 1280) / 1240) + 1)
    return [f"{640 + (wide - 1280) * i / max(n - 1, 1):.0f},{ground - 160:.0f}" for i in range(n)]


def save(name: str, block: tuple, as_: str) -> None:
    (ROOMS / f"{as_}.gd").write_text(script(name, block), encoding="utf-8", newline="\n")
    (ROOMS / f"{as_}.look.json").write_text(json.dumps(LOOK, indent=1) + "\n", encoding="utf-8", newline="\n")
    if block[4]:
        (ROOMS / f"{as_}.words.json").write_text(json.dumps(block[4], ensure_ascii=False, indent=1) + "\n", encoding="utf-8", newline="\n")


def clean() -> None:
    for tail in (".gd", ".gd.uid", ".look.json", ".words.json"):
        (ROOMS / f"{TRY}{tail}").unlink(missing_ok=True)


def bake(*args: str) -> str:
    r = subprocess.run([sys.executable, str(HERE / "bake.py"), *args], capture_output=True, text=True, encoding="utf-8", errors="replace")
    return r.stdout + r.stderr


def bare(path: Path) -> bool:
    """덩어리만 세워 원근을 재는 데 쓴 뼈대인가. 그런 방 파일은 머리말에 뼈대라고 적혀 있고, 토막이 대신해도 잃는 것이 없다."""
    return "지금은 뼈대다" in "\n".join(path.read_text(encoding="utf-8").splitlines()[:8])


def look(name: str, block: tuple, out: Path, res: str, spp: str) -> bool:
    try:
        clean()
        save(name, block, TRY)
        log = bake("shoot", TRY, "--res", res, "--spp", spp, "--timeout", "500")
        bad = [x.strip() for x in log.splitlines() if re.search(r"SCRIPT ERROR|Parse Error|Invalid|FAIL|붙을 벽이 없다", x)]
        took = re.findall(r"\[bake\] ([\d.]+)초", log)
        shot = out / f"{name}.jpg"
        seen = bake("view", TRY, str(shot), "--cam", ";".join(cams(block[0], block[1])))
        many = re.search(r"그림 (\d+)장, ([\d.]+) M", log)
        print(f"{name}: {took[0] if took else '?'}초, 그림 {many.group(1) if many else '?'}장, {shot if shot.exists() else seen.strip()[-200:]}", flush=True)
        for x in bad[:6]:
            print("   ", x[:220], flush=True)
        return bool(took) and not bad
    finally:
        clean()


def main() -> int:
    a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    a.add_argument("what", choices=["look", "write", "list"])
    a.add_argument("rooms", nargs="?", default="", help="방의 이름. 쉼표로 여럿을 적거나 all")
    a.add_argument("out", nargs="?", default="", help="look 이 그림을 둘 폴더")
    a.add_argument("--res", default="0.5")
    a.add_argument("--spp", default="0.3")
    o = a.parse_args()
    all_ = blocks()
    if o.what == "list":
        print("\n".join(f"{n}  너비 {b[0]:.0f}, 바닥 {b[1]:.0f}" for n, b in all_.items()))
        return 0
    names = list(all_) if o.rooms == "all" else [n for n in o.rooms.split(",") if n]
    missing = [n for n in names if n not in all_]
    if missing or not names:
        print("안내서에 토막이 없는 방:", ", ".join(missing) or "(이름을 적지 않았다)")
        return 1
    if o.what == "write":
        for n in names:
            to = ROOMS / f"{n}.gd"
            old = to.exists()
            if old and not bare(to):      # 누가 짓던 방이면 건드리지 않는다
                print(f"이미 있다: {to}")
                return 1
            save(n, all_[n], n)
            print(f"{'뼈대를 바꾸었다' if old else '만들었다'}: {to}")
        return 0
    if not o.out:
        print("그림을 둘 폴더를 적는다")
        return 1
    Path(o.out).mkdir(parents=True, exist_ok=True)
    return 0 if all([look(n, all_[n], Path(o.out), o.res, o.spp) for n in names]) else 1


if __name__ == "__main__":
    sys.exit(main())
