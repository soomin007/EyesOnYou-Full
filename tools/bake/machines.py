"""기계 부품을 3D 로 굽고 기계마다 그림 두 장으로 모은다. 굽고 모으는 일은 인물의 도구(actors.py)를 그대로 부른다.

    python tools/bake/machines.py dummy [--only stand,sack] [--draft]     부품을 굽고 다시 모은다(--only 는 그 부품만 새로 굽는다)
    python tools/bake/machines.py dummy --pack                            굽지 않고 모으기만 한다
    python tools/bake/machines.py dummy --view <그림.png> [--only sack]   구운 부품을 빛을 비춰 크게 늘어놓은 표
    python tools/bake/machines.py --lamp 1,0.4,0.2                        켜진 등이 화면에서 이 색으로 보이게 할 바탕색

부품 모양은 기계마다 tools/bake/machines/<기계>.gdshaderinc 에 거리 함수로 적혀 있고, 재질과 볼트는 machine_parts.gdshaderinc 에 있다.
그림은 인물과 같은 곳(assets/baked/actors/<기계>.room)에 같은 뜻으로 담기고, 자리표는 scripts/gfx/BakedMachines.gd 에 적는다.

인물과 다른 점은 둘이다. 기계마다 촘촘함(게임 픽셀 하나에 그림 점 몇 개)이 다르다. 큰 기계를 인물만큼 촘촘하게 구우면 그림이 너무 커진다.
그리고 큰 기계는 셰이더 파일 맨 위의 UNIT 만큼 줄여서 굽는다. 표의 네모는 늘 게임 픽셀로 적으면 된다.
"""
from __future__ import annotations

import argparse
import contextlib
import io
import json
import re
import sys
from pathlib import Path

import numpy as np

import actors as A

CACHE = A.ROOT / "build" / "bake" / "machines"
TABLE = A.ROOT / "scripts" / "gfx" / "BakedMachines.gd"
HERE = Path(__file__).resolve().parent
STILL = [0.0]
PLAIN = [0, 0, 0, 0]
FOES = {"drone", "jammer"}       # 정예가 되는 기계. 빛무리가 잘리지 않게 네모를 넓혀 굽는다(actors.py 의 MARGIN)
ROUGH = {"chase"}                # 겉이 온통 거친 기계. 법선을 인물만큼 굵게 끊어도 티가 나지 않는다

# 기계: 이름 -> (촘촘함, 부품 표). 부품: 이름 -> (셰이더의 부품 이름, 찍을 네모 [왼쪽, 위, 너비, 높이], 굽힌 각도들, 변형)
MACHINES: dict[str, tuple] = {
    "dummy": (4, {
        "stand": ("DUMMY_STAND", [-13, -8, 26, 12], STILL, PLAIN),
        "spring": ("DUMMY_SPRING", [-6, -12, 12, 15], STILL, PLAIN),
        "sack": ("DUMMY_SACK", [-12, -24, 24, 28], STILL, PLAIN),
        "arms": ("DUMMY_ARMS", [-18, -6, 36, 12], STILL, PLAIN),
        "skull": ("DUMMY_SKULL", [-9, -15, 18, 20], STILL, PLAIN),
        "plate": ("DUMMY_PLATE", [-12, -21, 24, 22], STILL, PLAIN),
    }),
    "train": (2, {
        "wagon_a": ("TRAIN_WAGON", [-86, -130, 172, 128], STILL, PLAIN),
        "wagon_b": ("TRAIN_WAGON", [-86, -130, 172, 128], STILL, [1, 0, 0, 0]),
        "loco": ("TRAIN_LOCO", [78, -140, 190, 142], STILL, PLAIN),
        "bogie": ("TRAIN_BOGIE", [-32, -36, 64, 42], STILL, PLAIN),
        "joint": ("TRAIN_JOINT", [-18, -66, 36, 64], STILL, PLAIN),
    }),
    "drone": (4, {
        "hull": ("DRONE_HULL", [-18, -14, 36, 26], STILL, PLAIN),
        "motor": ("DRONE_MOTOR", [-6, -9, 12, 17], STILL, PLAIN),
        "blade": ("DRONE_BLADE", [-12, -4, 24, 8], STILL, PLAIN),
        "iris": ("DRONE_IRIS", [-6, -6, 12, 12], STILL, PLAIN),
        "bomb": ("DRONE_BOMB", [-8, -9, 16, 17], STILL, PLAIN),
        "claw_l": ("DRONE_CLAW", [-7, -5, 14, 16], STILL, [-1, 0, 0, 0]),
        "claw_r": ("DRONE_CLAW", [-7, -5, 14, 16], STILL, [1, 0, 0, 0]),
    }),
    "jammer": (4, {
        "base": ("JAMMER_BASE", [-26, -33, 52, 38], STILL, PLAIN),
        "core": ("JAMMER_CORE", [-10, -10, 20, 20], STILL, PLAIN),
        "mast": ("JAMMER_MAST", [-8, -17, 16, 22], STILL, PLAIN),
        "prong_l": ("JAMMER_PRONG", [-16, -24, 20, 30], STILL, [-1, 0, 0, 0]),
        "prong_r": ("JAMMER_PRONG", [-4, -24, 20, 30], STILL, [1, 0, 0, 0]),
        "ball": ("JAMMER_BALL", [-8, -8, 16, 16], STILL, PLAIN),
        "ball_off": ("JAMMER_BALL", [-8, -8, 16, 16], STILL, [1, 0, 0, 0]),
        "stand": ("JAMMER_STAND", [-25, -40, 50, 44], STILL, PLAIN),
        "cable": ("JAMMER_CABLE", [-32, -13, 62, 17], STILL, PLAIN),
    }),
    # 방에 놓여 움직이거나 쏘는 작은 기계들. 한 방에 여럿이 섞여 나오므로 한 벌로 굽는다.
    "gear": (4, {
        "gun_down": ("GEAR_GUN", [-19, -19, 38, 30], STILL, [0, 0, 0, 0]),
        "gun_up": ("GEAR_GUN", [-19, -11, 38, 30], STILL, [1, 0, 0, 0]),
        "gun_right": ("GEAR_GUN", [-19, -19, 30, 38], STILL, [2, 0, 0, 0]),
        "gun_left": ("GEAR_GUN", [-11, -19, 30, 38], STILL, [3, 0, 0, 0]),
        "barrel": ("GEAR_BARREL", [-1, -8, 17, 16], STILL, PLAIN),
        "stand": ("GEAR_STAND", [-13, -35, 26, 38], STILL, PLAIN),
        "arm": ("GEAR_ARM", [-3, -13, 48, 26], STILL, PLAIN),
        "lamp": ("GEAR_LAMP", [-23, -18, 42, 36], STILL, PLAIN),
        "hub": ("GEAR_HUB", [-11, -12, 22, 27], STILL, PLAIN),
        "pole": ("GEAR_POLE", [-9, -2, 18, 96], STILL, PLAIN),
        "foot": ("GEAR_FOOT", [-16, -17, 32, 20], STILL, PLAIN),
        "rail": ("GEAR_RAIL", [-73, -12, 146, 17], STILL, PLAIN),
        "splice": ("GEAR_SPLICE", [-10, -13, 20, 18], STILL, PLAIN),
        "hanger": ("GEAR_HANGER", [-10, -32, 20, 37], STILL, PLAIN),
        "stop": ("GEAR_STOP", [-8, -15, 16, 30], STILL, PLAIN),
        "trolley": ("GEAR_TROLLEY", [-20, -11, 40, 37], STILL, PLAIN),
        "eye": ("GEAR_EYE", [-3, -12, 18, 24], STILL, PLAIN),
        "rod": ("GEAR_ROD", [-2, -4, 24, 8], STILL, PLAIN),
        "catch": ("GEAR_CATCH", [-11, -8, 20, 20], STILL, PLAIN),
    }),
    # 막 3 의 보스. 껍질과 고리 조각은 깨진 정도마다 따로 굽는다. 싸우는 화면은 조금 물러나 있어 게임 픽셀 하나에 점 셋이면 넉넉하다.
    "sentinel": (3, {
        **{f"top{k}": ("SENTINEL_TOP", [-52, -46, 104, 50], STILL, [k, 0, 0, 0]) for k in range(3)},
        **{f"low{k}": ("SENTINEL_LOW", [-52, -6, 104, 46], STILL, [k, 0, 0, 0]) for k in range(3)},
        **{f"seg{k}": ("SENTINEL_SEG", [-50, -70, 100, 44], STILL, [k, 0, 0, 0]) for k in range(3)},
        **{f"eye{k}": ("SENTINEL_EYE", [-14, -14, 28, 28], STILL, [k, 0, 0, 0]) for k in range(3)},
        **{f"lamp{k}": ("SENTINEL_LAMP", [-6, -6, 12, 12], STILL, [k, 0, 0, 0]) for k in range(4)},
        "core": ("SENTINEL_CORE", [-48, -26, 96, 52], STILL, PLAIN),
        "iris": ("SENTINEL_IRIS", [-18, -18, 36, 36], STILL, PLAIN),
        "lid_t": ("SENTINEL_LID", [-24, -24, 48, 32], STILL, [-1, 0, 0, 0]),
        "lid_b": ("SENTINEL_LID", [-24, -12, 48, 36], STILL, [1, 0, 0, 0]),
        "pod_l": ("SENTINEL_POD", [-14, -16, 32, 32], STILL, [-1, 0, 0, 0]),
        "pod_r": ("SENTINEL_POD", [-18, -16, 32, 32], STILL, [1, 0, 0, 0]),
        "crest0": ("SENTINEL_CREST", [-20, -50, 40, 32], STILL, PLAIN),
        "crest2": ("SENTINEL_CREST", [-20, -50, 40, 32], STILL, [2, 0, 0, 0]),
        "sleeve": ("SENTINEL_SLEEVE", [-10, -50, 20, 32], STILL, PLAIN),
    }),
    # 막 5 의 가짜 VEIL. 화면 가운데에 크게 뜨는 얼굴이라 SENTINEL 보다 촘촘하게 굽는다.
    "false_veil": (4, {
        "top": ("VEIL_TOP", [-56, -50, 112, 54], STILL, PLAIN),
        "low": ("VEIL_LOW", [-54, -4, 108, 46], STILL, PLAIN),
        "slit": ("VEIL_SLIT", [-52, -5, 104, 10], STILL, PLAIN),
        "socket": ("VEIL_SOCKET", [-44, -33, 88, 66], STILL, PLAIN),
        "blades": ("VEIL_BLADES", [-41, -31, 82, 62], STILL, PLAIN),
        "iris": ("VEIL_IRIS", [-22, -22, 44, 44], STILL, PLAIN),
        "pupil": ("VEIL_PUPIL", [-10, -10, 20, 20], STILL, PLAIN),
        "lid_t": ("VEIL_LID_T", [-42, -42, 84, 46], STILL, PLAIN),
        "lid_m": ("VEIL_LID_M", [-38, -40, 76, 28], STILL, PLAIN),
        "lid_b": ("VEIL_LID_B", [-42, -4, 84, 46], STILL, PLAIN),
        "arc": ("VEIL_ARC", [-44, -64, 88, 42], STILL, PLAIN),
        "hand": ("VEIL_HAND", [-6, -56, 12, 32], STILL, PLAIN),
    }),
    # 라이벌의 안테나 탑. 꺾이는 마디와 떨어지는 접시를 따로 굽는다.
    "rival_antenna": (3, {
        "legs": ("ANTENNA_LEGS", [-54, -84, 108, 86], STILL, PLAIN),
        "horn": ("ANTENNA_HORN", [-11, -74, 22, 17], STILL, PLAIN),
        "mast_l": ("ANTENNA_MAST_L", [-14, -132, 28, 58], STILL, PLAIN),
        "mast_u": ("ANTENNA_MAST_U", [-12, -78, 24, 82], STILL, PLAIN),
        "dish": ("ANTENNA_DISH", [-36, -26, 72, 40], STILL, PLAIN),
        "feed": ("ANTENNA_FEED", [-26, -24, 52, 32], STILL, PLAIN),
    }),
    # 라이벌의 제어 코어가 앉은 받침
    "rival_socket": (4, {
        "base": ("SOCKET_BASE", [-74, -20, 148, 22], STILL, PLAIN),
        "out_l": ("SOCKET_OUT", [-12, -48, 34, 56], STILL, [-1, 0, 0, 0]),
        "out_r": ("SOCKET_OUT", [-22, -48, 34, 56], STILL, [1, 0, 0, 0]),
        "in_l": ("SOCKET_IN", [-10, -32, 26, 39], STILL, [-1, 0, 0, 0]),
        "in_r": ("SOCKET_IN", [-16, -32, 26, 39], STILL, [1, 0, 0, 0]),
        "core": ("SOCKET_CORE", [-17, -37, 34, 38], STILL, PLAIN),
        "mort_base": ("MORTAR_BASE", [-26, -50, 52, 52], STILL, PLAIN),
        "mort_in_l": ("MORTAR_INLET", [-16, -48, 24, 50], STILL, [-1, 0, 0, 0]),
        "mort_in_r": ("MORTAR_INLET", [-8, -48, 24, 50], STILL, [1, 0, 0, 0]),
        "mort_cheek": ("MORTAR_CHEEK", [-10, -10, 20, 34], STILL, PLAIN),
        "mort_tube": ("MORTAR_TUBE", [-22, -13, 49, 26], STILL, PLAIN),
    }),
    # 지켜야 할 코어. 움직이는 마디가 없어 한 덩어리로 굽는다.
    "defense_core": (3, {
        "body": ("CORE_BODY", [-66, -148, 132, 150], STILL, PLAIN),
    }),
    # 뒤쫓아 무너지는 잔해 더미. 어둡고 거친 것뿐이라 성기게 굽는다. 토막 셋을 겹쳐 이어 붙인다.
    "chase": (2, {
        "bank_a": ("CHASE_BANK", [-94, -24, 188, 128], STILL, [1, 0, 0, 0]),
        "bank_b": ("CHASE_BANK", [-94, -24, 188, 128], STILL, [2, 0, 0, 0]),
        "bank_c": ("CHASE_BANK", [-94, -24, 188, 128], STILL, [3, 1, 0, 0]),
        "rock_a": ("CHASE_ROCK", [-41, -41, 82, 82], STILL, [1, 0, 0, 0]),
        "rock_b": ("CHASE_ROCK", [-41, -41, 82, 82], STILL, [2, 0, 0, 0]),
        "rock_c": ("CHASE_ROCK", [-41, -41, 82, 82], STILL, [3, 0, 0, 0]),
        "girder_a": ("CHASE_GIRDER", [-3, -14, 142, 30], STILL, [136, 0, 0, 0]),
        "girder_b": ("CHASE_GIRDER", [-3, -14, 106, 48], STILL, [100, 0.18, 0, 0]),
        "slab": ("CHASE_SLAB", [-5, -26, 106, 52], STILL, PLAIN),
    }),
}


def unit_of(machine: str) -> float:
    """셰이더 파일에 적힌 줄이는 배율. 둘이나 넷처럼 딱 떨어지는 수만 쓴다. 그래야 그림의 점 수가 어긋나지 않는다."""
    m = re.search(r"const float UNIT = ([\d.]+);", (HERE / "machines" / f"{machine}.gdshaderinc").read_text(encoding="utf-8"))
    unit = float(m[1]) if m else 1.0
    assert unit in (1.0, 2.0, 4.0), f"{machine} 의 UNIT 은 1, 2, 4 가운데 하나여야 한다"
    return unit


COARSE = A.coarse


def fine(ch, step: int, blur: float = 0.0):
    """법선만 끊지 않고 그대로 둔다. 넓은 철판은 아주 천천히 휘어 있어서, 법선을 굵게 끊으면 빛이 갈리는 자리에 네모난 얼룩이 생긴다."""
    return ch if ch.ndim == 3 else COARSE(ch, step, blur)


def lend(machine: str) -> float:
    """인물 도구가 이 기계를 굽도록 표와 촘촘함을 바꿔 끼운다."""
    unit = unit_of(machine)
    dots, parts = MACHINES[machine]
    A.CACHE = CACHE
    A.coarse = COARSE if machine in ROUGH else fine
    if machine in FOES:
        A.WIDENED = A.WIDENED | {machine}
    A.DOTS = dots * unit
    A.REACH = 4.0 / unit
    A.ACTORS[machine] = (f"machines/{machine}.gdshaderinc", {k: (p, [v / unit for v in rect], angles, opt) for k, (p, rect, angles, opt) in parts.items()})
    return unit


def bake(machine: str, only: set[str], draft: bool) -> None:
    lend(machine)
    A.bake(machine, only, draft)


def pack(machine: str) -> dict:
    unit = lend(machine)
    said = io.StringIO()
    with contextlib.redirect_stdout(said):
        done = A.pack(machine)
    # 네모가 좁으면 정예의 빛무리가 잘린다고 알려 주는데, 정예가 되지 않는 기계에는 상관없는 말이다
    print("\n".join(ln for ln in said.getvalue().splitlines() if machine in FOES or "빛무리" not in ln))
    for row in done["parts"].values():
        row[6], row[7] = round(row[6] * unit, 3), round(row[7] * unit, 3)
    done["dots"] = MACHINES[machine][0]
    return done


def lamp(want: list[float]) -> list[float]:
    """게임은 켜진 등의 바탕색을 3.4배로 밝힌 다음 톤을 누른다(actor_baked.gdshader 의 own 과 to_screen). 보이길 바라는 색을
    그대로 칠하면 희거나 노랗게 날아가므로, 그 셈을 거꾸로 풀어 칠할 색을 구한다."""
    def shown(base: np.ndarray) -> np.ndarray:
        c = base * (base * (base * 0.305306011 + 0.682171111) + 0.012522878) * 3.4
        top = max(c.max(), 1e-4)
        squeeze = lambda v: v * (2.51 * v + 0.03) / (v * (2.43 * v + 0.59) + 0.14)
        return np.clip(squeeze(c) * 0.52 + c / top * squeeze(top) * 0.48, 0, 1) ** (1 / 2.2)
    base = np.full(3, 0.5)
    for _ in range(4000):
        base = np.clip(base + (np.array(want) - shown(base)) * 0.05, 0.004, 0.96)
    return [round(float(v), 3) for v in base]


def write_table(done: dict[str, dict]) -> None:
    # 다른 작업 폴더에서 구운 기계도 표에 남도록, 지금 있는 표를 읽어 이번 것만 갈아 끼운다.
    old: dict[str, dict] = {}
    if TABLE.exists():
        text = TABLE.read_text(encoding="utf-8")
        dots = dict(re.findall(r'\t"(\w+)": ([\d.]+),', text[text.index("const DOTS"):text.index("const SIZE")]))
        size = {k: [int(float(w)), int(float(h))] for k, w, h in re.findall(r'\t"(\w+)": Vector2\(([\d.]+), ([\d.]+)\),', text)}
        for name, body in re.findall(r'\n\t"(\w+)": \{\n(.*?)\n\t\},', text, re.S):
            rows = {k: json.loads(v) for k, v in re.findall(r'\t\t"(\w+)": (\[.*?\]),', body)}
            old[name] = {"dots": float(dots[name]), "size": size[name], "parts": rows}
    old.update(done)
    names = [k for k in MACHINES if k in old]
    ln = ["class_name BakedMachines", "", "# 구운 기계 그림의 자리표. tools/bake/machines.py 가 적으므로 손으로 고치지 않는다.",
          "# 한 줄의 뜻은 BakedParts.gd 와 같다. 기계마다 촘촘함(DOTS)이 다르다.", "",
          "const DOTS: Dictionary = {        # 게임 픽셀 하나에 그림 점 몇 개"]
    ln += [f"\t\"{k}\": {float(old[k]['dots'])}," for k in names]
    ln += ["}", "", "const SIZE: Dictionary = {"]
    ln += [f"\t\"{k}\": Vector2({old[k]['size'][0]}.0, {old[k]['size'][1]}.0)," for k in names]
    ln += ["}", "", "const PARTS: Dictionary = {"]
    for k in names:
        ln.append(f"\t\"{k}\": {{")
        ln += [f"\t\t\"{part}\": {json.dumps(row)}," for part, row in old[k]["parts"].items()]
        ln.append("\t},")
    ln += ["}", ""]
    TABLE.write_text("\n".join(ln), encoding="utf-8", newline="\n")


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("machine", nargs="?", choices=list(MACHINES))
    ap.add_argument("--only", default="")
    ap.add_argument("--draft", action="store_true", help="거칠게 굽는다. 모양을 고치는 동안 쓴다")
    ap.add_argument("--pack", action="store_true", help="굽지 않고 모으기만 한다")
    ap.add_argument("--view", default="", help="구운 부품을 늘어놓은 그림을 만든다(모으지 않는다)")
    ap.add_argument("--zoom", type=int, default=2)
    ap.add_argument("--every", type=int, default=3)
    ap.add_argument("--lamp", default="", help="화면에 보일 색 r,g,b(0에서 1)를 주면 칠할 바탕색을 찍는다")
    a = ap.parse_args()
    if a.lamp:
        print("바탕색", lamp([float(v) for v in a.lamp.split(",")]))
        return 0
    if a.machine is None:
        ap.error("기계 이름을 적는다")
    only = {s for s in a.only.split(",") if s}
    if a.view:
        lend(a.machine)
        A.view(a.machine, only, a.view, a.zoom, a.every)
        return 0
    if not a.pack:
        bake(a.machine, only, a.draft)
    write_table({a.machine: pack(a.machine)})
    return 0


if __name__ == "__main__":
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
