"""안내서(docs/design/gfx_guide.md)의 "방마다 쓸 부품" 토막으로 방의 첫 모습을 만든다.

    python tools/bake/start_room.py look back_alley_0 <그림을 둘 폴더>       반 해상도로 구워 본다. 저장소에는 아무것도 남기지 않는다
    python tools/bake/start_room.py look rooftops_0 <폴더> --eye 1300        세로 방은 눈높이를 골라 그 토막만 굽는다
    python tools/bake/start_room.py write back_alley_0                       rooms/back_alley_0.gd 와 look.json 과 words.json 을 만든다. 이미 있으면 그만둔다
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
        "layers": {"sky": {"sharp": 0.0}, "far": {"sharp": 0.0}, "near": {"sharp": 0.0}}}      # 먼 층은 날을 세우면 윤곽에 밝은 실선이 생긴다


def blocks() -> dict:
    """안내서의 토막들. 이름마다 (너비, 바닥, 천장, 코드, 낱말)"""
    out = {}
    for m in re.finditer(r"\*\*`(\w+)`\*\*([^\n]*)\n+```gdscript\n(.*?)```", GUIDE.read_text(encoding="utf-8"), re.S):
        size = {k: float(v) for k, v in re.findall(r"(너비|바닥|천장) (\d+)", m.group(2))}
        words = re.search(r"^# 낱말: (\{.*\})", m.group(3), re.M)
        out[m.group(1)] = (size["너비"], size["바닥"], size.get("천장", 0.0), m.group(3), json.loads(words.group(1)) if words else {})
    return out


def body(code: str) -> str:
    """s. 로 시작하는 줄(하늘과 먼 풍경)은 시차에 맞는 층에 넣는다."""
    out, now = [], "L.WALL"
    for line in code.rstrip("\n").split("\n"):
        want = "L.WALL"
        if line.startswith("s.") and "moonlight" not in line:
            want = "L.SKY" if line.startswith("s.sky") or "0.98" in line else "L.FAR" if "0.90" in line else "L.NEAR"
        if want != now:
            out.append(f"\tk.layer = {want}")
            now = want
        out.append("\t" + line)
    return "\n".join(out)


def script(name: str, block: tuple, eye: float | None) -> str:
    wide, ground, ceil, code, _ = block
    tall = wide <= 1280
    eye_y = ground - 350 if eye is None else eye
    route, _, seg = name.rpartition("_")
    known = seg.isdigit()      # 튜토리얼은 배치 자료가 다른 데 있다
    low, high = (360.0, ground - 240) if tall else (ground - 440, ground - 160)      # 카메라 가운데가 오르내리는 범위
    wall = (eye_y - 400, 800.0) if tall and eye is not None else (-24.0, ground + 144) if tall else (ground - 824, 1048.0)
    far = ""
    if "s.sky(" in code:
        far = '''
	var y: RefCounted = Night.new(null, setting())
	out.append(y.layer("sky", L.SKY, 0.98, _span(0.98), {"scale": 1.0}))
	out.append(y.layer("far", L.FAR, 0.90, _span(0.90)))
	out.append(y.layer("near", L.NEAR, 0.62, _span(0.62)))'''
    load_map = f'\n\tmap = MapData.room("route_{route}", {seg})' if known else ""
    device = f'''
	k.layer = L.WALL
	var dev: RefCounted = Devices.new(k)
	placed = dev.place(map, "{name}")      # 나가는 문, 레일, 셔터, 대피 칸처럼 움직이지 않는 틀
	dev.mount(map, "{name}", BACK)         # 그것들이 붙는 벽 덩어리''' if known else ""
    return f'''extends RefCounted

# {name}. tools/bake/start_room.py 가 안내서의 토막으로 만든 첫 모습이다. 여기서부터 고친다.
#     python tools/bake/bake.py shoot {name} --res 0.5 --spp 0.35
#     python tools/bake/bake.py view {name} <그림.jpg> --cam "640,{ground - 160:.0f}"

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
enum L {{ WALL = 1, SKY = 2, FAR = 4, NEAR = 8 }}

var k: RefCounted = null
var p: RefCounted = null
var map: Dictionary = {{}}
var placed: Array[String] = []

func setting() -> Dictionary:
	return {{
		"eye_y": {eye_y:.1f}, "eye_d": 1300.0, "home_x": WIDE * 0.5, "sway": 420.0, "anchor_x": 640.0, "anchor_y": GROUND - 160.0,
		"view": [640.0, {max(wide - 640, 641):.1f}, {low:.1f}, {high:.1f}], "lights": 0xFFFF, "fog_lights": 1,
		"fog": 0.00016, "fog_g": 0.42, "amb": Vector4(0.0040, 0.0070, 0.0125, 0.020),
		"fog_tint": Vector4(0.80, 0.92, 1.0, 0.0), "fog_room": Vector4(240.0, 900.0, 0.5, 0.6),
	}}

func layers() -> Array:
	var out: Array = []{far}
	out.append({{"name": "wall", "see": L.WALL, "par": 0.0, "box": Rect2(-24.0, {wall[0]:.1f}, WIDE + 48.0, {wall[1]:.1f}), "scale": 2.0, "spp": 48}})
	return out

# 시차 par 인 층에서 카메라가 닿는 데까지의 네모
func _span(par: float) -> Rect2:
	var v: Array = setting()["view"]
	var y0: float = (1.0 - par) * float(v[2]) + par * (GROUND - 160.0) - 380.0
	var y1: float = (1.0 - par) * float(v[3]) + par * (GROUND - 160.0) + 380.0
	return Rect2(-24.0, y0, WIDE + 48.0 - (WIDE - 1280.0) * par, y1 - y0)

func rig() -> Dictionary:
	return {{"devices": placed}}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit){load_map}
	k.kind = Kit.SOLID
	k.layer = L.WALL
	_room(){device}

func _room() -> void:
	var st: RefCounted = Street.new(k)
	var rl: RefCounted = Rail.new(k)
	var wt: RefCounted = Water.new(k)
	var ru: RefCounted = Ruin.new(k)
	var dr: RefCounted = Drill.new(k)
	var s: RefCounted = Night.new(k, setting())
	var D: Array[Vector3] = st.decks(map)
{body(code)}
'''


def save(name: str, block: tuple, eye: float | None, as_: str) -> None:
    (ROOMS / f"{as_}.gd").write_text(script(name, block, eye), encoding="utf-8", newline="\n")
    (ROOMS / f"{as_}.look.json").write_text(json.dumps(LOOK, indent=1) + "\n", encoding="utf-8", newline="\n")
    if block[4]:
        (ROOMS / f"{as_}.words.json").write_text(json.dumps(block[4], ensure_ascii=False, indent=1) + "\n", encoding="utf-8", newline="\n")


def clean() -> None:
    for tail in (".gd", ".gd.uid", ".look.json", ".words.json"):
        (ROOMS / f"{TRY}{tail}").unlink(missing_ok=True)


def bake(*args: str) -> str:
    r = subprocess.run([sys.executable, str(HERE / "bake.py"), *args], capture_output=True, text=True, encoding="utf-8", errors="replace")
    return r.stdout + r.stderr


def look(name: str, block: tuple, out: Path, eye: float | None, res: str, spp: str) -> bool:
    wide, ground = block[0], block[1]
    tall = wide <= 1280
    if tall and eye is None:
        eye = ground - 350
    try:
        clean()
        log = ""
        for at, only in ([(None, "sky,far,near"), (eye, "wall")] if tall and "s.sky(" in block[3] else [(eye, "")]):      # 먼 층은 눈높이와 상관없이 한 번만 굽는다
            save(name, block, at, TRY)
            log += bake("shoot", TRY, "--res", res, "--spp", spp, "--timeout", "500", *(["--only", only] if only else []))
        bad = [x.strip() for x in log.splitlines() if re.search(r"SCRIPT ERROR|Parse Error|Invalid|FAIL|붙을 벽이 없다", x)]
        took = re.findall(r"\[bake\] ([\d.]+)초", log)
        many = 1 if tall else max(1, round((wide - 1280) / 1240) + 1)
        cams = [f"640,{eye:.0f}"] if tall else [f"{640 + (wide - 1280) * i / max(many - 1, 1):.0f},{ground - 160:.0f}" for i in range(many)]
        shot = out / (f"{name}_{eye:.0f}.jpg" if tall else f"{name}.jpg")
        seen = bake("view", TRY, str(shot), "--cam", ";".join(cams), "--zoom", "1.0", "--size", "1280x720")
        print(f"{name}: {'+'.join(took) or '?'}초, {shot if shot.exists() else seen.strip()[-200:]}")
        for x in bad[:6]:
            print("   ", x[:220])
        return bool(took) and not bad
    finally:
        clean()


def main() -> int:
    a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    a.add_argument("what", choices=["look", "write", "list"])
    a.add_argument("rooms", nargs="?", default="", help="방의 이름. 쉼표로 여럿을 적거나 all")
    a.add_argument("out", nargs="?", default="", help="look 이 그림을 둘 폴더")
    a.add_argument("--eye", type=float, help="세로 방의 눈높이(y)")
    a.add_argument("--res", default="0.5")
    a.add_argument("--spp", default="0.4")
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
            if (ROOMS / f"{n}.gd").exists():
                print(f"이미 있다: {ROOMS / f'{n}.gd'}")
                return 1
            save(n, all_[n], None, n)
            print(f"만들었다: {ROOMS / f'{n}.gd'}")
        return 0
    if not o.out:
        print("그림을 둘 폴더를 적는다")
        return 1
    Path(o.out).mkdir(parents=True, exist_ok=True)
    return 0 if all([look(n, all_[n], Path(o.out), o.eye, o.res, o.spp) for n in names]) else 1


if __name__ == "__main__":
    sys.exit(main())
