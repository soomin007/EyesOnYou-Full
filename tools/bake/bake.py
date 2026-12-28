"""방 하나를 3D 로 짓고 빛을 추적해 구워, 게임이 쓰는 그림으로 싼다.

    python tools/bake/bake.py shoot <방> [--only 이름,이름] [--res 0.5] [--spp 0.5] [--crop x,y,w,h] [--noisy] [--dry]
    python tools/bake/bake.py view  <방> <그림.jpg> [--cam x,y;x,y] [--zoom 1]      게임을 띄우지 않고 그림을 포개 본다
    python tools/bake/bake.py truth <방> [--cam x,y;x,y] [--spp 1]                  카메라 자리마다 한 번에 쏜 정답 그림을 굽는다
    python tools/bake/bake.py check <방> [--cam x,y;x,y] [--out 폴더]                포갠 그림의 깊이가 정답과 맞는지 온 방을 훑으며 잰다
    python tools/bake/bake.py match <방> [--out 폴더]                              게임 화면의 모서리가 정답 그림(truth)과 몇 px 다른지 잰다
    python tools/bake/bake.py seams <방> [--out 폴더]                              게임 화면에서 면과 면 사이가 벌어진 데를 찾는다
    python tools/bake/bake.py pack  <방>                                          assets/baked/rooms/<방>.room 하나로 묶는다

방의 생김새는 tools/bake/rooms/<방>.gd 가 적는다. 굽는 일은 Godot 의 계산 셰이더(tools/bake/gl)가 하고, 창은 숨은 데스크톱에만 생긴다.
날것(반 정밀도 실수)은 저장소 밖에 둔다. 폴더는 --raw 나 환경 변수 BAKE_RAW 로 정하고, 없으면 임시 폴더의 eoy_bake 다.

그림은 세 가지다(tools/bake/Kit.gd 가 나눈다).
  앞면(card)   한 깊이에 있는 것. 어느 자리에서나 바로 앞에서 본 그림이라 옆면이 없다. 게임에서는 제 깊이만큼 밀리기만 한다.
  접힌 면(fold) 덩어리의 옆면, 윗면, 아랫면과 비스듬한 것. 그림의 자리마다 깊이가 다르다. 평면은 눈이 옮겨 가도 늘고 기울기만 하므로
               네모의 꼭짓점마다 제 깊이의 시차를 주면 진짜 원근과 똑같아진다.
  더하는 빛     등마다의 빛줄기와 눈부심. 낮은 해상도로 굽고 더하기로 얹는다.
게임이 켜고 끄는 등이 있는 방(방 파일의 setting()["again"])에서는 그 등이 켜진 모습을 한 벌 더 굽는다. 그런 그림은 짝이 되는 평소의 그림 바로 위에 놓이고(lit),
게임 셰이더가 켜진 등에 가까운 만큼만 비쳐 보이게 한다. view 에 --lit 을 적으면 다 켜진 모습을 본다. check, match, seams 는 평소의 모습으로 잰다.

현상하는 순서는 이렇다. 화소에서 광선을 쏘아 등에서 곧장 온 빛, 튕겨 온 빛, 번들거림, 안개를 따로 모은다. 바탕색을 곱하기 전에 잡음을 걷고
합친 다음, 카메라의 톤 곡선을 입혀 화면 색으로 바꾼다. 어두운 색이 뭉개지지 않게 제곱근으로 펴서 저장하고 게임 셰이더가 되돌린다.
"""

import argparse
import base64
import heapq
import io
import json
import math
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time
import zlib
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
from hidden_desktop import ROOT, isolated_env, run_hidden  # noqa: E402
import roomfile  # noqa: E402

BAKE_ARGS = ["--path", str(ROOT), "--audio-driver", "Dummy", "--rendering-method", "forward_plus", "--rendering-driver", "vulkan",
             "--windowed", "--resolution", "320x180", "res://tools/bake/bake.tscn"]

EYE_D = 1300.0                 # 눈이 게임 면에서 떨어진 거리. Kit.gd 와 게임 셰이더의 값과 같아야 한다
EYE_UP = 190.0                 # 눈이 화면 가운데보다 높은 만큼
SCREEN = (1280.0, 720.0)       # 배율이 1일 때 한 화면에 드는 넓이. 싸움터처럼 화면을 넓게 잡으면 이것을 배율로 나눈 만큼 든다
CAMS = "640,440;970,440;1300,440;1630,440;1960,440"      # 낮은 가로 방을 정답과 견줄 때 보는 자리
BEHIND = 0.2                   # 이보다 시차가 크면(z -325 너머) 방 뒤로 트인 데의 풍경으로 본다. 틈을 찾을 때 쓴다. MapShots.gd 의 값과 같아야 한다


def raw_dir(a: argparse.Namespace) -> Path:
    base = Path(a.raw or os.environ.get("BAKE_RAW") or Path(tempfile.gettempdir()) / "eoy_bake")
    d = base / a.room
    d.mkdir(parents=True, exist_ok=True)
    return d


# ── 글자판. 벽에 칠하는 숫자와 표지는 스텐실이라 글자마다 이음새가 끊겨 있다 ─────────

def glyph_sheet(words: dict, path: Path) -> dict:
    """벽에 쓸 낱말을 한 장에 적는다. 낱말마다 (글자, 크기, 스텐실인가)이고, 그 뒤에 획에 덧대는 두께를 더 적을 수 있다. 적지 않으면 크기의 14분의 1이다."""
    sheet = Image.new("L", (1024, 512), 0)
    d = ImageDraw.Draw(sheet)
    x, y, row = 8, 8, 0
    table = {}
    for key, (word, px, stencil, *more) in words.items():
        fat = int(more[0]) if more else max(1, px // 14)
        font = ImageFont.truetype(str(ROOT / "assets/fonts/Pretendard-Regular.otf"), px)
        l, t, r, b = d.textbbox((0, 0), word, font=font, stroke_width=fat)
        w, h = r - l, b - t
        if x + w + 8 > 1024:
            x, y, row = 8, y + row + 12, 0
        d.text((x - l, y - t), word, fill=255, font=font, stroke_width=fat)
        if stencil:
            bar = max(2, px // 12)
            d.rectangle((x - 2, y + h * 0.5 - bar / 2, x + w + 2, y + h * 0.5 + bar / 2), fill=0)
        table[key] = [x, y, w, h]
        x += w + 14
        row = max(row, h)
    a = cv2.GaussianBlur(np.asarray(sheet), (0, 0), 0.9)
    Image.fromarray(a).save(path)
    return table


def shoot(a: argparse.Namespace, what: list[str], cams: list[tuple[float, float]] | None = None, more: dict | None = None) -> int:
    """굽는 장면을 숨은 데스크톱에서 띄운다. what 은 parts, truth, depth 가운데 할 일들이다(Bake.gd)."""
    d = raw_dir(a)
    words = {"1": ("1", 150, True), "2": ("2", 150, True)}
    extra = HERE / "rooms" / f"{a.room}.words.json"
    if extra.exists():
        words.update({k: tuple(v) for k, v in json.loads(extra.read_text(encoding="utf-8")).items()})
    table = glyph_sheet(words, d / "glyphs.png")
    only = getattr(a, "only", None)
    crop = getattr(a, "crop", None)
    job = {"room": a.room, "do": what, "only": [s for s in (only or "").split(",") if s], "res": getattr(a, "res", 1.0), "spp": getattr(a, "spp", 1.0),
           "clean": not getattr(a, "noisy", False), "dry": bool(getattr(a, "dry", False)), "crop": [float(v) for v in crop.split(",")] if crop else [],
           "cams": [list(c) for c in cams or []], "cam_scale": 1.5, "depth_scale": 1.0, "out": str(d).replace("\\", "/"),
           "glyphs": str(d / "glyphs.png").replace("\\", "/"), "glyph_table": table, **(more or {})}
    (d / "job.json").write_text(json.dumps(job), encoding="utf-8")
    t0 = time.time()
    with tempfile.TemporaryDirectory(prefix="bake_", ignore_cleanup_errors=True) as td:
        env = isolated_env(Path(td), {"BAKE_JOB": str(d / "job.json").replace("\\", "/")})
        rc, log = run_hidden(BAKE_ARGS, env, a.timeout)
    # 게임의 자동 로드가 이 렌더러에서 내는 파이프라인 경고는 굽기와 상관없다.
    # 스크립트 오류는 다르다. 함수가 도중에 그쳐도 굽기는 끝까지 가서 까만 그림이 나오므로, 오류를 보이고 실패로 끝낸다.
    keep = [ln for ln in log.splitlines() if ln.startswith("[BAKE]")]
    if rc != 0 or "[BAKE] DONE" not in log or "SCRIPT ERROR" in log:
        bad = [ln for ln in log.splitlines() if any(k in ln for k in ("SCRIPT ERROR", "Parse Error", "ERROR: ", "at: ", "error:", "[BAKE]"))]
        bad = list(dict.fromkeys(bad))                             # 같은 오류가 그림마다 되풀이된다
        first = next((i for i, ln in enumerate(bad) if "SCRIPT ERROR" in ln or "Parse Error" in ln), 0)
        print("\n".join(bad[max(0, first - 2):first + 40]) or log[-3000:])
        return 1
    print("\n".join(keep))
    print(f"[bake] {time.time() - t0:.1f}초 -> {d}")
    return 0


def cmd_shoot(a: argparse.Namespace) -> int:
    if not a.only and not a.dry and not a.crop:
        for f in raw_dir(a).glob("*.bin"):                          # 방을 고쳐 그림의 이름이 바뀌면 지난 그림이 남아 섞인다
            if not f.name.startswith(("truth_", "depth_")):
                f.unlink()
    return shoot(a, ["parts"])


# ── 카메라가 다니는 자리 ────────────────────────────────────
# 자리 하나는 (x, y, 배율)이고 눈은 거기서 EYE_UP 만큼 위에 있다. 낮은 가로 방은 카메라가 네모 하나를 다니고 눈높이 하나(rest)에서 구웠다.
# plan.json 에는 다음이 적혀 있다(Kit.gd 의 _aim). 위의 셋은 낮은 가로 방이 아닐 때만 있다.
#   seats   카메라가 다니는 네모들 [왼쪽, 오른쪽, 위, 아래, 배율]. 배율이 둘인 싸움터나 단을 오르내리는 방은 여럿이다
#   level   카메라가 옆으로 다니지 않는가. 그러면 앞면도 그 자리에서 본 원근으로 구웠다
#   lift    비어 있지 않으면 그림의 줄마다 눈높이를 따로 잡아 구웠다(eye_at). [가장 높은 눈, 가장 낮은 눈, 화면에서 눈 아래로 보이는 길이, 눈 위로 보이는 길이]
#   rest    앞면 그림의 좌표를 재는 눈자리. 낮은 가로 방에서는 바닥에 서 있을 때의 눈높이다(바닥이 600 이면 250)

def seats_of(plan: dict) -> list[list[float]]:
    return plan.get("seats") or [[*plan["view"][:4], 1.0]]


def eye_at(y: np.ndarray, q: np.ndarray, s: list[float]) -> np.ndarray:
    """시차 q 의 그림에서 높이 y 의 줄을 구운 눈높이. Kit.gd 의 eye_at 과 같은 셈이다."""
    return (np.clip(y - s[2] / (1.0 - q), s[0], s[1]) + np.clip(y + s[3] / (1.0 - q), s[0], s[1])) / 2.0


def half_of(plan: dict) -> np.ndarray:
    """가장 넓게 잡을 때 화면의 반"""
    return np.array(SCREEN) / 2 / min(s[4] for s in seats_of(plan))


def stops(plan: dict, gx: float, gy: float, lo: tuple | np.ndarray = (-1e9, -1e9), hi: tuple | np.ndarray = (1e9, 1e9)) -> list[tuple[float, float, float]]:
    """카메라가 다니는 자리 가운데 [lo, hi] 에 드는 데를 옆으로 gx, 위아래로 gy 마다 훑는다. 네모의 가장자리는 늘 넣는다."""
    out, last = [], -1e9
    seats = seats_of(plan)
    zooms = [s[4] for s in seats]
    for n, (x0, x1, y0, y1, zoom) in enumerate(seats):
        a, b, c, d = max(x0, lo[0]), min(x1, hi[0]), max(y0, lo[1]), min(y1, hi[1])
        if a > b or c > d:
            continue
        if len(set(zooms)) == 1 and len(seats) > 1:               # 단을 따라 잘게 나눈 네모들. 촘촘히 붙어 있으므로 gx 마다 하나씩만 본다
            if a < last + gx and n < len(seats) - 1:
                continue
            last = a
            xs = [a] if n < len(seats) - 1 else [b]
        else:
            xs = np.linspace(a, b, 1 if b - a < 1.0 else int(np.ceil((b - a) / gx)) + 1)
        ys = np.linspace(c, d, 1 if d - c < 1.0 else int(np.ceil((d - c) / gy)) + 1)
        out += [(float(x), float(y), float(zoom)) for y in ys for x in xs]
    return out


# ── 날것 읽기와 톤 곡선 ─────────────────────────────────────

def read(d: Path, name: str, tag: str) -> np.ndarray:
    meta = json.loads((d / f"{name}.json").read_text(encoding="utf-8"))
    w, h = int(meta["w"]), int(meta["h"])
    return np.fromfile(d / f"{name}_{tag}.bin", dtype=np.float16).reshape(h, w, 4).astype(np.float32)


LUM = np.array([0.2126, 0.7152, 0.0722], np.float32)


def curve(x: np.ndarray) -> np.ndarray:
    """필름처럼 발이 깊고 어깨가 둥근 곡선(ACES 근사)."""
    return (x * (2.51 * x + 0.03)) / (x * (2.43 * x + 0.59) + 0.14)


def tone(c: np.ndarray, look: dict) -> np.ndarray:
    """선형 빛을 화면 색(0~1, sRGB)으로. 색마다 따로 누른 것과 밝기로만 누른 것을 섞어, 밝은 빛은 희게 빠지되 어두운 색은 물이 빠지지 않는다."""
    c = np.maximum(c, 0.0) * float(look.get("exposure", 1.0)) * np.array(look.get("white", [1.0, 1.0, 1.0]), np.float32)
    l = (c @ LUM)[..., None]
    each = curve(c)
    whole = c * (curve(l) / np.maximum(l, 1e-6))
    out = np.clip(each * 0.6 + np.minimum(whole, 1.0) * 0.4, 0.0, 1.0)
    # 그늘은 차갑게, 밝은 곳은 따뜻하게. 잿빛 방에서도 빛과 그늘의 온도가 달라 보인다.
    g = np.clip((out @ LUM)[..., None] * 2.2, 0.0, 1.0)
    out = out * (np.array(look.get("cool", [1.0, 1.0, 1.0]), np.float32) * (1.0 - g) + np.array(look.get("warm", [1.0, 1.0, 1.0]), np.float32) * g)
    s = np.where(out <= 0.0031308, out * 12.92, 1.055 * np.power(np.maximum(out, 1e-8), 1.0 / 2.4) - 0.055)
    s = np.power(np.maximum(s, 0.0), float(look.get("open", 1.0)))      # 1 보다 작으면 그늘이 열린다. 흰 데와 검은 데는 그대로다
    lift = float(look.get("lift", 0.0))                           # 가장 어두운 곳도 새카맣게 죽지 않게 조금 띄운다
    return np.clip(s * (1.0 - lift) + lift * np.array([0.9, 1.0, 1.15], np.float32), 0.0, 1.0)


def halo(lit: np.ndarray, scale: float, look: dict) -> tuple[np.ndarray, float, float]:
    """눈부심. 아주 밝은 자리의 빛이 렌즈에서 번진 만큼을 반 해상도(1px 에 0.5 화소)로 돌려준다. 그림 밖으로 번지는 몫까지 담으려고 둘레를 넓힌다.
    돌려주는 것은 (그림, 넓힌 너비(px), 화소 배율)이다. 밝은 자리가 없으면 그림은 빈 배열이다."""
    top = float(look.get("halo_top", 6.0))
    cut = float(look.get("halo_from", 0.9))
    l = (lit @ LUM)[..., None]
    hot = lit * (np.maximum(np.minimum(l, top) - cut, 0.0) / np.maximum(l, 1e-6))
    k, pad = 0.5, 112
    if float(hot.max()) <= 0.0 or float(look.get("halo", 0.0)) <= 0.0:
        return np.zeros((0, 0, 3), np.float32), pad, k
    h, w = int(np.ceil(lit.shape[0] / scale * k)), int(np.ceil(lit.shape[1] / scale * k))
    small = cv2.resize(hot, (max(1, w), max(1, h)), interpolation=cv2.INTER_AREA)
    m = int(pad * k)
    small = cv2.copyMakeBorder(small, m, m, m, m, cv2.BORDER_CONSTANT, value=0.0)
    out = np.zeros_like(small)
    for r, share in ((5.0, 0.50), (16.0, 0.32), (52.0, 0.18)):
        out += cv2.GaussianBlur(small, (0, 0), max(0.6, r * k), borderType=cv2.BORDER_CONSTANT) * share
    return np.maximum(out, 0.0) * float(look["halo"]), pad, k


def look_of(room: str) -> dict:
    p = HERE / "rooms" / f"{room}.look.json"
    return json.loads(p.read_text(encoding="utf-8")) if p.exists() else {}


FAINT = 0.009                                                      # 화면 색으로 두 단계 남짓
AWAY = ("sky", "far")                                              # 초점 밖의 먼 자리. 여러 깊이를 한 장에 모으고, 게임에서 안개가 천천히 흐른다
FRONT = "front"                                                    # 사람보다 앞에 놓는 자리. 화면 맨 아래의 어두운 것만 둔다
PLAIN = {"lift": 0.0, "open": 1.0}                                 # 더하는 빛은 그늘을 띄우지 않는다. 띄우면 빛줄기의 둘레가 뿌옇게 넓어진다


def par(z: float) -> float:
    return 1.0 - EYE_D / (EYE_D - z)


class Part:
    """구운 그림 한 장. rgba 는 투명도를 미리 곱한 화면 색이고, 더하는 빛이면 a 가 0 이다."""

    def __init__(self, e: dict, meta: dict) -> None:
        self.name, self.kind, self.zone, self.sprite = e["name"], e["kind"], e["zone"], e["sprite"]
        self.side, self.look, self.own = e.get("side", ""), e.get("look", ""), int(e.get("own", -1))
        self.eye = np.array(e["eye"], float)
        self.solids = np.array(e.get("solids", []), float).reshape(-1, 7)
        self.order = e.get("order")                                # 빛줄기를 놓는 [깊이, 몫]들
        self.x, self.y, self.scale = float(meta["x"]), float(meta["y"]), float(meta["scale"])
        self.w, self.h = int(meta["w"]), int(meta["h"])
        self.rgba: np.ndarray | None = None
        self.core: tuple[np.ndarray, np.ndarray] | None = None     # 칠해진 자리와, 거기서 가장자리를 깎은 것(cover)
        self.add = self.kind in ("beam", "glow")
        self.twin = str(e.get("twin", ""))                         # 등이 켜진 모습이면 짝이 되는 평소 그림의 이름
        self.lit = bool(self.twin) or bool(e.get("lit", False))    # 등이 켜졌을 때만 보이는 것
        self.dim = False                                           # 평소의 눈부심. 켜진 모습에 제 눈부심이 따로 있으므로 등이 켜지는 만큼 물러난다
        self.axis = int(e["axis"]) if "axis" in e else -1          # 0 이면 x 를 따라, 1 이면 y 를 따라 깊이가 바뀐다
        self.span = [float(v) for v in e.get("span", [0.0, 0.0])]
        self.z = float(e.get("z", 0.0))
        self.panels: list[dict] = []                               # 앞에서 뒤로. 자리 t0 에서 t1 까지 시차가 p0 에서 p1 로 바뀐다
        if self.axis >= 0:
            r = self.eye[self.axis]
            k = [(float(u), float(z)) for u, z in e["knots"]]
            sees = e.get("sees") or [[0.0, 0.0, 1.0]] * (len(k) - 1)
            for i in range(len(k) - 1):
                (u0, z0), (u1, z1) = k[i], k[i + 1]
                p0, p1 = par(z0), par(z1)
                t0, t1 = u0 * (1 - p0) + r * p0, u1 * (1 - p1) + r * p1
                if abs(t1 - t0) > 1e-4:
                    self.panels.append({"t0": t0, "t1": t1, "p0": p0, "p1": p1, "u0": u0, "u1": u1, "z0": z0, "z1": z1, "see": [float(v) for v in sees[i]],
                                        "lip": self.side != "x" and self.kind == "fold" and i == 0})
            if not self.panels:                                    # 카메라가 한 자리에만 서는 방(세로 방의 x 640)에서, 바로 그 자리에 놓은 옆면
                raise SystemExit(f"[bake] {self.name}: 카메라가 서는 {'xy'[self.axis]} {r:.0f} 에 옆면이 놓여 모로만 보인다. 그 부품을 20px 넘게 비켜 놓는다")
        else:
            self.panels.append({"t0": self.x, "t1": self.x + self.w / self.scale, "p0": par(self.z), "p1": par(self.z), "z0": self.z, "z1": self.z, "see": [0.0, 0.0, 1.0], "lip": False})
        if self.kind == "beam":                                    # 빛줄기는 면이 아니라 부피라서 겨눈 자리를 지나서도 같은 기울기로 잇는다
            q = self.panels[0]
            b = (q["p1"] - q["p0"]) / (q["t1"] - q["t0"])
            lo, hi = self.y, self.y + self.h / self.scale
            self.panels = [{**q, "t0": lo, "t1": hi, "p0": q["p0"] + b * (lo - q["t0"]), "p1": q["p0"] + b * (hi - q["t0"])}]

    def z_far(self) -> float:
        return min(min(q["z0"], q["z1"]) for q in self.panels)

    def z_near(self) -> float:
        return max(max(q["z0"], q["z1"]) for q in self.panels)

    def seen(self, q: dict, eye: np.ndarray, shift: tuple[float, float] = (0.0, 0.0)) -> bool:
        nx, ny, c = q["see"]
        return nx * (eye[0] - shift[0]) + ny * (eye[1] - shift[1]) + c > 0.0


def soft_edge(n: int, a: float, b: float) -> np.ndarray:
    """0 에서 1 로 올랐다가 다시 0 으로 내리는 줄. a 와 b 는 앞과 뒤에서 오르내리는 너비(화소)다."""
    i = np.arange(n, dtype=np.float32) + 0.5
    t = np.minimum(np.clip(i / max(a, 1e-3), 0.0, 1.0), np.clip((n - i) / max(b, 1e-3), 0.0, 1.0))
    return t * t * (3.0 - 2.0 * t)


def one_part(d: Path, e: dict, look: dict) -> list[Part]:
    """날것 한 장을 화면 색으로 현상한다. 등처럼 아주 밝은 것이 있으면 밖으로 번진 눈부심을 더하는 빛 한 장으로 함께 돌려준다."""
    name = e["name"]
    meta = json.loads((d / f"{name}.json").read_text(encoding="utf-8"))
    p = Part(e, meta)
    layers = look.get("layers", {})
    own = {**look, **layers.get(p.zone, {}), **layers.get(f"{p.zone}.{p.side}", {}), **layers.get(p.look or "-", {}), **layers.get(p.sprite or "-", {})}
    raw = read(d, name, "color")
    if p.kind == "beam":
        lit = tone(raw[..., :3] * float(own.get("gain", 1.0)), {**own, **PLAIN})
        # 그림의 테두리에서 빛이 뚝 끊기면 네모난 줄이 선다. 서서히 지운다. 등이 있는 위쪽만 짧게 한다. 방 파일이 빛줄기마다 다른 길이를 적을 수 있다(Bake.gd 의 _beam)
        top, foot, side = [float(v) * p.scale for v in e.get("soft", [10.0, 26.0, 30.0])]
        lit = lit * soft_edge(lit.shape[0], top, foot)[:, None, None] * soft_edge(lit.shape[1], side, side)[None, :, None]
        lit = np.maximum(lit - FAINT, 0.0)                         # 보이지 않게 옅은 데는 0 으로 깎아 그 조각을 버린다
        p.rgba = np.concatenate([lit, np.zeros_like(raw[..., 3:4])], -1)
        return [p]
    al = np.clip(raw[..., 3:4], 0.0, 1.0)
    c = raw[..., :3]
    out = [p]
    if p.kind == "card" and not p.sprite:
        glow, pad, k = halo(c * al, p.scale, own)
        if glow.size:
            m = int(pad * k)
            hh, ww = glow.shape[0] - 2 * m, glow.shape[1] - 2 * m
            c = c + cv2.resize(glow[m:m + hh, m:m + ww], (c.shape[1], c.shape[0]), interpolation=cv2.INTER_LINEAR)
            shut = cv2.copyMakeBorder(cv2.resize(al, (ww, hh), interpolation=cv2.INTER_AREA), m, m, m, m, cv2.BORDER_CONSTANT, value=0.0)
            more = np.maximum(tone(glow * (1.0 - shut)[..., None], {**own, **PLAIN}) - FAINT, 0.0)
            if float(more.max()) > 0.012:
                g = Part({"name": f"{name}_glow", "kind": "glow", "zone": p.zone, "sprite": "", "eye": e["eye"], "z": p.z, "solids": e.get("solids", []), "lit": p.lit},
                         {"x": p.x - pad, "y": p.y - pad, "w": glow.shape[1], "h": glow.shape[0], "scale": k})
                g.rgba = np.concatenate([more, np.zeros_like(more[..., :1])], -1)
                out.append(g)
    if float(own.get("calm", 0.0)) > 0.0:                         # 초점 밖의 작은 등은 표본이 모자라 톱니처럼 튄다. 밝은 자리만 로그 밝기로 풀어 매끈하게 한다
        soft = np.expm1(cv2.GaussianBlur(np.log1p(c), (0, 0), float(own["calm"])))
        near = cv2.GaussianBlur((cv2.dilate((c * al).max(-1), np.ones((5, 5), np.uint8)) > 0.8).astype(np.float32), (0, 0), 2.0)[..., None]
        c = c + (soft - c) * np.clip(near * 1.4, 0.0, 1.0)
    p.light = c                                                   # 톤 곡선을 입히기 전의 빛. 안개를 덮을 때(mist) 쓰고 버린다
    p.alpha = al
    p.style = own
    return out


def finish(p: Part) -> None:
    """현상의 뒷부분. 자리를 가라앉히고 톤 곡선을 입힌다."""
    if p.add:
        return
    c, al, own = p.light, p.alpha, p.style
    if own.get("shade"):                                          # 인물이 서는 앞쪽을 가라앉힌다: [위 y, 아래 y, 위 배율, 아래 배율]
        y0, y1, k0, k1 = own["shade"]
        # 그림 좌표는 구운 눈높이에 따라 달라진다. 낮은 방은 눈높이 250 에서 보이는 자리로 옮겨 잰다
        t = np.clip(((p.at_height(250.0) if p.low else p.at_look()) - y0) / (y1 - y0), 0.0, 1.0)
        c = c * (k0 + (k1 - k0) * t * t * (3.0 - 2.0 * t))[:, None, None]
    s = tone(c, own)
    if own.get("knee"):                                           # 밝은 데를 눌러 인물이 묻히지 않게 한다: [누르기 시작하는 밝기, 남기는 기울기]
        k0, k1 = own["knee"]
        top = s.max(-1, keepdims=True)
        s = s * (np.minimum(top, k0) + np.maximum(top - k0, 0.0) * k1) / np.maximum(top, 1e-4)
    if float(own.get("sharp", 0.0)) > 0.0:                        # 큰 화면으로 늘려도 흐릿하지 않게 잔 결을 조금 세운다
        k = float(own["sharp"])
        s = np.clip(s + np.clip(s - cv2.GaussianBlur(s, (0, 0), 0.9), -0.06, 0.06) * k, 0.0, 1.0)
    p.rgba = np.concatenate([s * al, al], -1).astype(np.float32)
    del p.light, p.alpha


def rows_of(self: Part) -> tuple[np.ndarray, np.ndarray | float]:
    """그림의 줄마다의 (그림 좌표 y, 시차)"""
    y = self.y + (np.arange(self.h, dtype=np.float32) + 0.5) / self.scale
    if self.axis != 1:
        return y, self.panels[0]["p0"]
    q = sorted(((e["t0"], e["p0"]) if e["t0"] < e["t1"] else (e["t1"], e["p1"]) for e in self.panels), key=lambda v: v[0])
    last = max(self.panels, key=lambda e: max(e["t0"], e["t1"]))
    q.append((last["t1"], last["p1"]) if last["t1"] > last["t0"] else (last["t0"], last["p0"]))
    return y, np.interp(y, [v[0] for v in q], [v[1] for v in q]).astype(np.float32)


def at_height(self: Part, ey: float) -> np.ndarray:
    """그림의 줄마다, 눈높이가 ey 일 때 화면의 어느 y 에 보이는지"""
    y, q = self.rows_of()
    return y + (ey - self.eye[1]) * q


def at_look(self: Part) -> np.ndarray:
    """그림의 줄마다, 낮은 방이 아닌 데서 look.json 의 높이(shade, mist)와 견줄 자리. 견본 방의 값을 그대로 쓸 수 있도록 바닥이 y 600 에 있는 방으로 옮겨 잰다.
    누운 면은 어느 높이에 있든 바닥처럼 앞에서 뒤로 잰다. 나머지는 세로로 긴 방이면 월드의 높이, 카메라가 서 있는 방이면 화면의 높이다."""
    y, q = self.rows_of()
    if self.axis == 1 and self.kind == "fold":
        return 600.0 - 350.0 * q
    if self.tall:
        y = self.eye[1] + (y - self.eye[1]) / (1.0 - q)
    return (y + 600.0 - self.ground).astype(np.float32)


Part.rows_of, Part.at_height, Part.at_look = rows_of, at_height, at_look


def mist(parts: list[Part]) -> None:
    """인물이 다니는 높이의 먼 풍경을 안개로 덮는다. 아래로 갈수록 무늬가 흐려지고 조금 어두워져 인물과 탄이 또렷이 떨어져 보인다.
    깊이마다 나뉜 그림이 같은 안개에 잠기도록, 먼저 모두 포개어 한 장으로 만들고 그것을 크게 흐린 색으로 덮는다."""
    got = [p for p in parts if not p.add and p.style.get("mist")]
    if not got:
        return
    m = got[0].style["mist"]
    k = 0.25
    if not got[0].low:
        mist_far(got, m, k)
        return
    x0, y0 = min(p.x for p in got), min(p.y for p in got)
    x1, y1 = max(p.x + p.w / p.scale for p in got), max(p.y + p.h / p.scale for p in got)
    W, H = int((x1 - x0) * k) + 1, int((y1 - y0) * k) + 1
    all_ = np.zeros((H, W, 3), np.float32)
    for p in sorted(got, key=lambda p: (p.z_far(), p.kind == "card")):
        sx, sy = p.scale / k, p.scale / k
        small = cv2.resize(np.concatenate([p.light * p.alpha, p.alpha], -1), (max(1, round(p.w / sx)), max(1, round(p.h / sy))), interpolation=cv2.INTER_AREA)
        i, j = int(round((p.x - x0) * k)), int(round((p.y - y0) * k))
        i, j = max(0, i), max(0, j)
        small = small[:H - j, :W - i]
        part = all_[j:j + small.shape[0], i:i + small.shape[1]]
        part[:] = part * (1.0 - small[..., 3:4]) + small[..., :3]
    soft = cv2.GaussianBlur(all_, (0, 0), float(m["blur"]) * k, borderType=cv2.BORDER_REPLICATE)
    for p in got:
        yy, xx = np.arange(p.h, dtype=np.float32) + 0.5, np.arange(p.w, dtype=np.float32) + 0.5
        y = p.y + yy / p.scale
        t = np.clip((y - m["from"]) / (m["to"] - m["from"]), 0.0, 1.0)
        t = (t * t * (3.0 - 2.0 * t))[:, None, None]
        if float(t.max()) <= 0.0:
            continue
        mx = np.repeat(((p.x + xx / p.scale - x0) * k - 0.5)[None, :], p.h, 0).astype(np.float32)
        my = np.repeat(((y - y0) * k - 0.5)[:, None], p.w, 1).astype(np.float32)
        fog = cv2.remap(soft, mx, my, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
        a = t * float(m["amount"])
        p.light = (p.light * (1.0 - a) + fog * a) * (1.0 - t * float(m["dim"]))


def mist_far(got: list[Part], m: dict, k: float) -> None:
    """낮은 방이 아닌 데의 안개. 하는 일은 mist 와 같은데, 그림마다 줄의 높이가 다르므로 at_look 의 높이에 맞춰 포갠다."""
    x0, x1 = min(p.x for p in got), max(p.x + p.w / p.scale for p in got)
    rows = [p.at_look() for p in got if p.axis < 0] or [p.at_look() for p in got]
    y0, y1 = max(min(float(r[0]) for r in rows), -4000.0), min(max(float(r[-1]) for r in rows), 8000.0)
    W, H = int((x1 - x0) * k) + 1, int((y1 - y0) * k) + 1
    all_ = np.zeros((H, W, 3), np.float32)
    ys = y0 + (np.arange(H, dtype=np.float32) + 0.5) / k
    xs = x0 + (np.arange(W, dtype=np.float32) + 0.5) / k
    for p in sorted(got, key=lambda p: (p.z_far(), p.kind == "card")):
        if p.axis >= 0:                                            # 접힌 면은 앞면의 가장자리를 두르는 좁은 띠라 안개의 색을 바꾸지 않는다
            continue
        h = max(1, round(p.h / p.scale * k))
        small = cv2.resize(np.concatenate([p.light * p.alpha, p.alpha], -1), (max(1, round(p.w / p.scale * k)), h), interpolation=cv2.INTER_AREA)
        row = p.at_look()
        my = np.interp(ys, row, np.arange(p.h, dtype=np.float32), left=-9.0, right=p.h + 9.0) * (h / p.h)
        mx = (xs - p.x) * k - 0.5
        part = cv2.remap(small, np.repeat(mx[None, :], H, 0).astype(np.float32), np.repeat(my[:, None], W, 1).astype(np.float32), cv2.INTER_LINEAR, borderMode=cv2.BORDER_CONSTANT)
        all_ = all_ * (1.0 - part[..., 3:4]) + part[..., :3]
    soft = cv2.GaussianBlur(all_, (0, 0), float(m["blur"]) * k, borderType=cv2.BORDER_REPLICATE)
    for p in got:
        y = p.at_look()
        t = np.clip((y - m["from"]) / (m["to"] - m["from"]), 0.0, 1.0)
        t = (t * t * (3.0 - 2.0 * t))[:, None, None]
        if float(t.max()) <= 0.0:
            continue
        mx = np.repeat(((p.x + (np.arange(p.w, dtype=np.float32) + 0.5) / p.scale - x0) * k - 0.5)[None, :], p.h, 0).astype(np.float32)
        my = np.repeat(((y - y0) * k - 0.5)[:, None], p.w, 1).astype(np.float32)
        fog = cv2.remap(soft, mx, my, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
        a = t * float(m["amount"])
        p.light = (p.light * (1.0 - a) + fog * a) * (1.0 - t * float(m["dim"]))


def develop(d: Path, room: str, only: list[str] | None = None) -> tuple[list[Part], dict]:
    """날것을 모두 읽어 현상한다. 돌려주는 것은 (그림들, plan.json)이다."""
    look = look_of(room)
    plan = json.loads((d / "plan.json").read_text(encoding="utf-8"))
    todo = [e for e in plan["parts"] if (d / f"{e['name']}_color.bin").exists() and (not only or any(s in (e["name"], e["zone"], e["sprite"]) for s in only))]
    with ThreadPoolExecutor(max_workers=5) as pool:
        parts = [p for got in pool.map(lambda e: one_part(d, e, look), todo) for p in got]
        two = {f"{e['twin']}_glow" for e in plan["parts"] if "twin" in e}
        for p in parts:
            p.dim = p.name in two
            p.low, p.tall, p.ground = "seats" not in plan, bool(plan.get("lift")), float(plan["rig"].get("ground", 600.0))
        mist(parts)
        list(pool.map(finish, parts))
    return parts, plan


# ── 그리는 순서 ────────────────────────────────────────────
# 앞면은 먼 것부터 그리면 된다. 접힌 면은 깊이가 넓어서 어느 앞면보다는 앞에, 어느 앞면보다는 뒤에 있을 수 있다. 그래서 카메라 자리마다
# 접힌 면 위의 점들이 다른 그림과 겹치는지 보고, 누가 누구를 가리는지로 줄을 세운다. 한 앞면을 가리기도 하고 그 앞면에 가려지기도 하면
# (기둥의 옆면이 벽을 뚫고 지나는 경우) 접힌 면을 그 앞면의 깊이에서 둘로 나눈다.

CHAIN = 9                      # 차례가 맞물린 까닭을 찾을 때 접힌 면을 몇 장까지 거쳐 가 보는가(lay)
SMALL = 5.0                    # 어겨도 이만큼(px²)밖에 틀리지 않는 것은 따지지 않는다. 맞닿은 모서리의 셈 오차가 이 안에 든다


class Piece:
    """그리는 단위. 앞면은 통째로, 접힌 면은 나눈 만큼이다."""

    def __init__(self, part: Part, panels: list[dict], key: float, share: float = 1.0) -> None:
        self.part, self.panels, self.key, self.share = part, panels, key, share
        self.cut = False                                           # 뒤 끝이 앞면과 만나는 자리에서 잘렸다. 그 끝을 부드럽게 지운다
        self.begun = False                                         # 앞 끝이 잘린 자리에서 시작한다. 앞 조각의 지워진 끝 밑으로 조금 들어간다
        self.after: float | None = None                            # 빛줄기가 놓이는 깊이

    def z_range(self) -> tuple[float, float]:
        return min(min(q["z0"], q["z1"]) for q in self.panels), max(max(q["z0"], q["z1"]) for q in self.panels)

    def t_range(self) -> tuple[float, float]:
        t = [v for q in self.panels for v in (q["t0"], q["t1"])]
        return min(t), max(t)


def eyes_of(view: list, nx: int, ny: int) -> list[np.ndarray]:
    return [np.array([x, y - EYE_UP]) for y in np.linspace(view[2], view[3], ny) for x in np.linspace(view[0], view[1], nx)]


def eyes_for(part: Part, moves: list[np.ndarray], plan: dict) -> list[np.ndarray]:
    """그 그림이 화면에 들어오는 카메라 자리들. 자리가 좁은 그림일수록 촘촘히 본다."""
    if "seats" in plan:
        a, b = np.array([part.x, part.y]), np.array([part.x + part.w / part.scale, part.y + part.h / part.scale])
        lo, hi = np.full(2, 1e9), np.full(2, -1e9)
        for q in part.panels:
            for p in (q["p0"], q["p1"]):
                for m in moves:
                    far = (half_of(plan) + 10.0) / (1.0 - p)
                    for t in (a, b):                                # 화면 한가운데에 오는 카메라 자리에서 화면의 반만큼 양쪽으로
                        at = (t - (part.eye + m) * p + m - [0.0, EYE_UP]) / (1.0 - p) + [0.0, EYE_UP]
                        lo, hi = np.minimum(lo, at - far), np.maximum(hi, at + far)
        return [np.array([x, y - EYE_UP]) for x, y, _ in stops(plan, 160.0, 160.0, lo, hi)]
    view = plan["view"]
    lo, hi = 1e9, -1e9
    for q in part.panels:
        for t in (part.x, part.x + part.w / part.scale):
            for p in (q["p0"], q["p1"]):
                for m in moves:
                    at = (t - (part.eye[0] + m[0]) * p + m[0]) / (1.0 - p)      # 화면 한가운데에 오는 카메라의 x
                    lo, hi = min(lo, at - 650.0 / (1.0 - p)), max(hi, at + 650.0 / (1.0 - p))
    lo, hi = max(lo, view[0]), min(hi, view[1])
    if lo > hi:
        return []
    n = max(4, int(np.ceil((hi - lo) / 160.0)) + 1)
    return [np.array([x, y - EYE_UP]) for y in (view[2], view[3]) for x in np.linspace(lo, hi, n)]


def moves_of(plan: dict, sprite: str) -> list[np.ndarray]:
    return [np.array(m, float) for m in plan.get("spots", {}).get(sprite, {}).get("moves", [[0.0, 0.0]])] if sprite else [np.zeros(2)]


def solve(part: Part, q: dict, w: np.ndarray, eye: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    """화면의 자리 w 에 보이는 그림의 자리와 시차. 평면이라 식 하나로 풀린다."""
    d = eye - part.eye
    if part.axis < 0:
        p = np.full(len(w), q["p0"])
        return w - d * q["p0"], p
    b = (q["p1"] - q["p0"]) / (q["t1"] - q["t0"])
    a = q["p0"] - b * q["t0"]
    k = part.axis
    t = np.empty_like(w)
    t[:, k] = (w[:, k] - d[k] * a) / (1.0 + d[k] * b)
    p = a + b * t[:, k]
    t[:, 1 - k] = w[:, 1 - k] - d[1 - k] * p
    return t, p


def cover(part: Part, t: np.ndarray, thin: bool = False) -> np.ndarray:
    """그림의 그 자리가 칠해져 있는가. thin 이 거짓이면 가장자리에서 1.2px 안쪽만 친다. 맞닿은 모서리끼리 겹친 것으로 잘못 보지 않으려는 것이다."""
    if part.core is None:
        full = part.rgba[..., 3] > 0.5
        k = 2 * int(round(1.2 * part.scale)) + 1
        ink = full.astype(np.uint8)
        core = cv2.erode(ink, np.ones((k, k), np.uint8), borderType=cv2.BORDER_CONSTANT, borderValue=0)
        for q in part.panels if part.axis >= 0 else []:
            # 격자 발판은 살이 가늘어 깎고 나면 남는 것이 없다. 그대로 두면 아무것도 가리지 않는 것으로 쳐서 발판 밑의 보가 발판 위에 그려진다. 구멍을 메운 모양으로 따진다
            at = [slice(None), slice(None)]
            o = part.x if part.axis == 0 else part.y
            u, v = sorted(int((q[t] - o) * part.scale) for t in ("t0", "t1"))
            at[1 - part.axis] = slice(max(u, 0), max(v, 0))
            if q["lip"] or core[tuple(at)].sum() >= 0.3 * full[tuple(at)].sum():
                continue
            hole = int(7.0 * part.scale) | 1
            shut = cv2.morphologyEx(np.pad(ink, hole), cv2.MORPH_CLOSE, np.ones((hole, hole), np.uint8))[hole:-hole, hole:-hole]
            core = cv2.erode(shut, np.ones((k, k), np.uint8), borderType=cv2.BORDER_CONSTANT, borderValue=0)
            break
        # 난간이나 전선처럼 가는 것도 깎으면 통째로 사라진다. 깎고 남은 데서 멀리 있는 가는 것은 한 줄만 깎아 남긴다
        slim = cv2.erode(ink, np.ones((3, 3), np.uint8), borderType=cv2.BORDER_CONSTANT, borderValue=0) & (1 - cv2.dilate(core, np.ones((k + 4, k + 4), np.uint8)))
        part.core = (full, (core | slim) > 0)
    x = np.floor((t[:, 0] - part.x) * part.scale).astype(int)
    y = np.floor((t[:, 1] - part.y) * part.scale).astype(int)
    ok = (x >= 0) & (x < part.w) & (y >= 0) & (y < part.h)
    out = np.zeros(len(t), bool)
    out[ok] = part.core[0 if thin else 1][y[ok], x[ok]]
    return out


def dots(part: Part, phase: float = 0.5) -> tuple[np.ndarray, np.ndarray, np.ndarray, np.ndarray]:
    """접힌 면 위에 고루 뿌린 점의 (그림 자리, 시차, 칸 번호, 점 하나가 맡은 넓이). 투명한 데는 뺀다. phase 는 점들을 칸 속에서 옮기는 몫(0~1)이다."""
    ts, ps, ids, ws = [], [], [], []
    for i, q in enumerate(part.panels):
        if q["lip"]:
            continue
        n = int(np.clip(abs(q["t1"] - q["t0"]) / 5.0, 5, 24))
        s = (np.arange(n) + phase) / n
        ta, p = q["t0"] + (q["t1"] - q["t0"]) * s, q["p0"] + (q["p1"] - q["p0"]) * s
        lo, hi = (part.y, part.y + part.h / part.scale) if part.axis == 0 else (part.x, part.x + part.w / part.scale)
        m = int(np.clip((hi - lo) / 14.0, 4, 240))
        o = lo + (np.arange(m) + 0.5) / m * (hi - lo)
        A, O = np.meshgrid(ta, o)
        t = np.empty((A.size, 2))
        t[:, part.axis], t[:, 1 - part.axis] = A.ravel(), O.ravel()
        ts.append(t)
        ps.append(np.repeat(p[None, :], m, 0).ravel())
        ids.append(np.full(A.size, i))
        ws.append(np.full(A.size, abs(q["t1"] - q["t0"]) / n * (hi - lo) / m))
    if not ts:
        return np.zeros((0, 2)), np.zeros(0), np.zeros(0, int), np.zeros(0)
    t, p, i, w = np.concatenate(ts), np.concatenate(ps), np.concatenate(ids), np.concatenate(ws)
    ok = cover(part, t)
    return t[ok], p[ok], i[ok], w[ok]


def spread(part: Part, view: list, moves: list[np.ndarray]) -> np.ndarray:
    """카메라가 다니는 동안 그 그림이 놓이는 화면 자리의 네모(화면 가운데에서 잰 x0, y0, x1, y1). 겹칠 일이 없는 짝을 미리 거른다."""
    out = np.array([1e9, 1e9, -1e9, -1e9])
    for e in eyes_of(view, 2, 2):
        for m in moves:
            for q in part.panels:
                for p in (q["p0"], q["p1"]):
                    d = (e - m - part.eye) * p + m - e
                    out[:2] = np.minimum(out[:2], np.array([part.x, part.y]) + d)
                    out[2:] = np.maximum(out[2:], np.array([part.x + part.w / part.scale, part.y + part.h / part.scale]) + d)
    return out


def split(solid: list[Part], cuts: dict[int, set[float]]) -> tuple[list[Piece], dict[int, list[int]]]:
    """그림마다 그리는 단위를 만든다. 접힌 면은 cuts 에 적힌 깊이에서 나눈다. 돌려주는 것은 (단위들, 그림 번호 → 단위 번호들)이다."""
    pieces: list[Piece] = []
    of: dict[int, list[int]] = {}
    for i, p in enumerate(solid):
        top = 5000.0 if p.zone == FRONT else 1000.0 if p.sprite else 0.0      # 움직이는 것은 되도록 나중에 그린다. 붙박이를 덜 나누게 된다
        if p.axis < 0:
            of[i] = [len(pieces)]
            pieces.append(Piece(p, p.panels, p.z + top))
            continue
        rest, mine = p.panels, []
        for z in sorted(cuts.get(i, ()), reverse=True):
            for n, q in enumerate(rest):
                if q["z1"] + 0.5 < z < q["z0"] - 0.5:
                    u = q["u0"] + (q["u1"] - q["u0"]) * (z - q["z0"]) / (q["z1"] - q["z0"])
                    k = par(z)
                    t = u * (1 - k) + p.eye[p.axis] * k
                    a = {**q, "t1": t, "p1": k, "u1": u, "z1": z}
                    b = {**q, "t0": t, "p0": k, "u0": u, "z0": z}
                    mine.append((rest[:n] + [a], True))
                    rest = [b] + rest[n + 1:]
                    break
        mine.append((rest, False))
        of[i] = []
        for n, (q, cut) in enumerate(mine):
            c = Piece(p, q, 0.0)
            c.begun = n > 0
            c.key = c.z_range()[0] + 0.01 + top
            c.cut = cut
            of[i].append(len(pieces))
            pieces.append(c)
    return pieces, of


def lay(parts: list[Part], plan: dict) -> list[Piece]:
    """그림들을 그릴 차례로 세운다. 필요하면 접힌 면을 나눈다."""
    lit = {p.twin: p for p in parts if p.twin and not p.add}       # 등이 켜진 모습은 짝과 자리도 깊이도 같다. 짝의 차례를 정한 다음 바로 위에 놓는다
    parts = [p for p in parts if not p.twin or p.add]
    solid = [p for p in parts if not p.add]
    apart = set(plan.get("rig", {}).get("loose", []))              # 방에 놓지 않고 게임이 꺼내 놓는 것(달리는 열차, 보스를 가린 덧문)

    def strange(a: Part, b: Part) -> bool:
        """앞뒤를 따질 일이 없는 짝인가. 게임이 꺼내 놓는 것은 방과 따로 그려지므로 저희끼리만 따진다. 함께 따지면 그것이 지나는 깊이마다 바닥과 벽의 옆면이 잘게 나뉜다."""
        return a.sprite != b.sprite and (a.sprite in apart or b.sprite in apart)

    moves = {id(p): moves_of(plan, p.sprite) for p in parts}
    near = 0.00055                                                 # 시차가 이만큼 안에서 같으면 맞닿은 것으로 본다
    edge = half_of(plan) + 20.0

    # 카메라 자리마다 어느 그림이 화면의 어디쯤 있는지를 한꺼번에 셈하려고 모아 둔다: 그림 네모, 구운 눈자리, 시차의 처음과 끝, 움직이는 범위
    def table(ps: list[Part]) -> tuple:
        return (np.array([[p.x, p.y, p.x + p.w / p.scale, p.y + p.h / p.scale] for p in ps]), np.array([p.eye for p in ps]),
                np.array([[min(min(q["p0"], q["p1"]) for q in p.panels), max(max(q["p0"], q["p1"]) for q in p.panels)] for p in ps]),
                np.array([[*np.min(moves[id(p)], 0), *np.max(moves[id(p)], 0)] for p in ps]))

    def boxes(e: np.ndarray, box: np.ndarray, seat: np.ndarray, pars: np.ndarray, ways: np.ndarray) -> np.ndarray:
        lo, hi = np.full((len(box), 2), 1e9), np.full((len(box), 2), -1e9)
        for m in (ways[:, :2], ways[:, 2:]):
            for k in (0, 1):
                d = (e - m - seat) * pars[:, k:k + 1] + m
                lo, hi = np.minimum(lo, box[:, :2] + d), np.maximum(hi, box[:, 2:] + d)
        return np.concatenate([lo, hi], 1)

    if "seats" in plan:                                            # 카메라가 멀리 다니면 한 화면에 함께 들지 않는 짝이 많다. 자리마다 화면에서 겹치는지 본다
        n_of = {id(p): i for i, p in enumerate(parts)}
        touch = np.zeros((len(parts), len(parts)), bool)
        all_ = table(parts)
        for x, y, zoom in stops(plan, 160.0, 160.0):
            h = np.array(SCREEN) / 2 / zoom + 20.0
            b = boxes(np.array([x, y - EYE_UP]), *all_)
            b = np.concatenate([np.maximum(b[:, :2], [x, y] - h), np.minimum(b[:, 2:], [x, y] + h)], 1)
            on = (b[:, 0] < b[:, 2]) & (b[:, 1] < b[:, 3])
            touch |= on[:, None] & on[None, :] & (b[:, None, 0] < b[None, :, 2]) & (b[None, :, 0] < b[:, None, 2]) & (b[:, None, 1] < b[None, :, 3]) & (b[None, :, 1] < b[:, None, 3])

        def meet(a: Part, b: Part) -> bool:
            return bool(touch[n_of[id(a)], n_of[id(b)]])
    else:
        where = {id(p): spread(p, plan["view"], moves[id(p)]) for p in parts}

        def meet(a: Part, b: Part) -> bool:
            x, y = where[id(a)], where[id(b)]
            return bool(x[0] < y[2] and y[0] < x[2] and x[1] < y[3] and y[1] < x[3])

    here = table(solid)
    seats: dict[tuple[float, float], np.ndarray] = {}
    hits: dict[tuple[int, int], np.ndarray] = {}                    # 짝마다 겹친 점들의 [시차, 상대의 시차, 넓이, 몇 번째 장면인가]
    many = max(len(m) for m in moves.values())
    for i, f in enumerate(solid):
        if f.axis < 0:
            continue
        spray = [dots(f, k) for k in (0.5, 0.125, 0.75, 0.3125)]      # 가는 기둥이 점 사이로 빠지지 않게 카메라 자리마다 점을 조금씩 옮긴다
        steep = np.array([(q["p1"] - q["p0"]) / (q["t1"] - q["t0"]) for q in f.panels])
        got: dict[int, list] = {}
        for c, e in enumerate(eyes_for(f, moves[id(f)], plan)):
            key = (float(e[0]), float(e[1]))
            if key not in seats:
                seats[key] = boxes(e, *here)
            at = seats[key]
            t, p, which, area = spray[c % len(spray)]
            if not len(t):
                continue
            slope = steep[which]
            for a, m in enumerate(moves[id(f)]):
                d = e - m - f.eye
                w = t + d * p[:, None] + m
                on = np.array([f.seen(q, e, m) for q in f.panels])[which] & (np.abs(w - e - np.array([0.0, EYE_UP])) < edge).all(1)
                if not on.any():
                    continue
                w, pf, size = w[on], p[on], (area * np.abs(1.0 + d[f.axis] * slope))[on]
                lo, hi = w.min(0), w.max(0)
                for j in np.where((at[:, 0] < hi[0]) & (at[:, 2] > lo[0]) & (at[:, 1] < hi[1]) & (at[:, 3] > lo[1]))[0]:
                    g = solid[j]
                    if g is f or strange(f, g):
                        continue
                    for b, n in enumerate(moves[id(g)]) if g.sprite != f.sprite else [(a, m)]:
                        for q in g.panels:
                            if q["lip"] or not g.seen(q, e, n):
                                continue
                            tg, pg = solve(g, q, w - n, e - n)
                            ok = cover(g, tg) & (np.abs(pg - pf) > near)
                            if g.axis >= 0:
                                u, v = min(q["t0"], q["t1"]), max(q["t0"], q["t1"])
                                ok &= (tg[:, g.axis] > u) & (tg[:, g.axis] < v)
                            if ok.any():
                                got.setdefault(int(j), []).append(np.stack([pf[ok], pg[ok], size[ok], np.full(int(ok.sum()), (c * many + a) * many + b)], 1))
        for j, h in got.items():
            hits[(i, j)] = np.concatenate(h)

    def worst(h: np.ndarray, pick: np.ndarray) -> float:
        """고른 점들이 잘못 가려지면 가장 나쁜 장면에서 몇 px² 이 틀리는가"""
        return float(np.bincount(h[pick, 3].astype(int), h[pick, 2]).max()) if pick.any() else 0.0

    def of_z(pieces: list[Piece], ids: list[int], p: np.ndarray) -> np.ndarray:
        """한 그림을 나눈 단위들 가운데 그 시차가 들어 있는 것의 번호"""
        if len(ids) == 1:
            return np.full(len(p), ids[0])
        z = EYE_D - EYE_D / (1.0 - p)
        out = np.full(len(p), ids[-1])
        for n in reversed(ids):
            lo, hi = pieces[n].z_range()
            out[(z >= lo - 1e-6) & (z <= hi + 1e-6)] = n
        return out

    kept: dict[tuple[int, int], tuple] = {}                         # 짝마다 지난번에 셈한 것. 두 그림이 나뉜 자리와 점이 그대로면 다시 셈하지 않는다

    def rank(pieces: list[Piece], of: dict[int, list[int]]) -> dict[tuple[int, int], float]:
        """누구를 먼저 그려야 하는가. (먼저, 나중) → 어기면 틀리는 넓이(px²)"""
        n = len(pieces)
        ends = {i: tuple(pieces[k].z_range() for k in ids) for i, ids in of.items()}
        got, base, size = [], [], []
        for (i, j), h in hits.items():
            sign = (len(h), ends[i], ends[j])
            had = kept.get((i, j))
            if had is None or had[0] != sign:
                a, b = of_z(pieces, of[i], h[:, 0]) - of[i][0], of_z(pieces, of[j], h[:, 1]) - of[j][0]
                many_a, many_b = len(of[i]), len(of[j])
                some, which = np.unique(((h[:, 0] < h[:, 1]).astype(np.int64) * many_a + a) * many_b + b, return_inverse=True)
                scene = h[:, 3].astype(np.int64)
                wide = int(scene.max()) + 1
                w = np.bincount(which.ravel() * wide + scene, h[:, 2], len(some) * wide).reshape(len(some), wide).max(1)
                some, w = some[w > SMALL], w[w > SMALL]
                rest = some // many_b
                had = (sign, np.stack([rest >= many_a, rest % many_a, some % many_b, w], 1))
                kept[(i, j)] = had
            if len(had[1]):
                got.append(had[1])
                base.append((of[i][0], of[j][0]))
                size.append(len(had[1]))
        edges: dict[tuple[int, int], float] = {}
        if got:
            all_of, start = np.concatenate(got), np.repeat(np.array(base, np.int64), size, axis=0)
            a, b, front = all_of[:, 1].astype(np.int64) + start[:, 0], all_of[:, 2].astype(np.int64) + start[:, 1], all_of[:, 0] > 0.5
            code = np.where(front, b, a) * n + np.where(front, a, b)      # 뒤에 있는 것을 먼저 그린다
            line = np.lexsort((code, np.repeat(np.arange(len(size)), size)))
            code, w = code[line], all_of[line, 3]
            some, first, which = np.unique(code, return_index=True, return_inverse=True)
            most = np.zeros(len(some))
            np.maximum.at(most, which.ravel(), w)
            line = np.argsort(first, kind="stable")
            some, most = some[line], most[line]
            edges = dict(zip(zip((some // n).tolist(), (some % n).tolist()), most.tolist()))
        for x, y in flat:
            edges[(of[x][0], of[y][0])] = 1e6
        for i in range(len(solid)):                                # 나눈 면은 뒤쪽부터. 잘린 끝이 그 위에서 부드럽게 끝난다
            for x, y in zip(of[i][1:], of[i]):
                edges[(x, y)] = max(edges.get((x, y), 0.0), 60.0)
        return edges

    cards = [i for i, p in enumerate(solid) if p.axis < 0]
    flat = [(x, y) for x in cards for y in cards if solid[x].z < solid[y].z and meet(solid[x], solid[y]) and not strange(solid[x], solid[y])]
    pair = set(flat)
    n_solid = {id(p): i for i, p in enumerate(solid)}
    # 접힌 면은 저를 가리는 앞면보다 먼저, 저에게 가려지는 앞면보다 나중에 그려야 한다
    over: dict[int, list[int]] = {}                               # 그 면을 가리는 앞면들
    under: dict[int, list[int]] = {}                              # 그 면이 가리는 앞면들

    def sides() -> None:
        over.clear()
        under.clear()
        for (i, j), h in hits.items():
            if solid[j].axis >= 0 or solid[i].sprite or solid[j].sprite:
                continue
            ahead = h[:, 0] < h[:, 1]                             # 시차가 작을수록 앞이다
            if worst(h, ahead) > SMALL:
                under.setdefault(i, []).append(j)
            if worst(h, ~ahead) > SMALL:
                over.setdefault(i, []).append(j)

    looked: set[tuple] = set()

    def look(pieces: list[Piece], of: dict[int, list[int]], line: list[Piece]) -> bool:
        """hits 는 성긴 점으로 본 것이라 폭이 몇 px 인 겹침을 놓친다. 세운 줄에서 뒤의 것이 앞의 것을 덮을 수 있는 짝만 골라 그 자리를 1px 마다 다시 본다.
        새로 찾은 것은 hits 에 보탠다. 하나라도 찾았으면 줄을 다시 세워야 한다."""
        at = {id(c): n for n, c in enumerate(line)}
        z_of, par_of = np.array([solid[j].z for j in fixed]), np.array([solid[j].panels[0]["p0"] for j in fixed])
        when = np.array([at[id(pieces[of[j][0]])] for j in fixed])
        found = False
        for i, f in enumerate(solid):
            if f.axis < 0 or f.sprite:
                continue
            k, eyes = f.axis, eyes_for(f, moves[id(f)], plan)
            for n in of[i]:
                c = pieces[n]
                lo, hi = c.z_range()
                later = at[id(c)] > when                          # 이 토막이 나중에 그려지면 앞면보다 뒤에 있는 몫이, 먼저 그려지면 앞에 있는 몫이 틀린다
                todo = [m for m in np.where(np.where(later, z_of > lo + 0.5, z_of < hi - 0.5))[0] if (i, fixed[m], bool(later[m]), round(lo, 1), round(hi, 1)) not in looked]
                if not todo:
                    continue
                looked.update((i, fixed[m], bool(later[m]), round(lo, 1), round(hi, 1)) for m in todo)
                pick, js = np.array(todo), np.array([fixed[m] for m in todo])
                for s, e in enumerate(eyes):
                    box, d = seats[(float(e[0]), float(e[1]))][js], e - f.eye
                    mid = e + np.array([0.0, EYE_UP])
                    for q in c.panels:
                        if q["lip"] or abs(q["p1"] - q["p0"]) < 1e-9 or not f.seen(q, e, np.zeros(2)):
                            continue
                        p_lo, p_hi = min(q["p0"], q["p1"]), max(q["p0"], q["p1"])
                        a = np.where(later[pick], np.maximum(par_of[pick] + near, p_lo), p_lo)
                        b = np.where(later[pick], p_hi, np.minimum(par_of[pick] - near, p_hi))
                        t = lambda p: q["t0"] + (p - q["p0"]) * (q["t1"] - q["t0"]) / (q["p1"] - q["p0"]) + d[k] * p
                        wide = [[f.x, f.x + f.w / f.scale], [f.y, f.y + f.h / f.scale]][1 - k]
                        lo_w, hi_w = np.empty((len(js), 2)), np.empty((len(js), 2))
                        lo_w[:, k], hi_w[:, k] = np.minimum(t(a), t(b)), np.maximum(t(a), t(b))
                        lo_w[:, 1 - k] = wide[0] + np.minimum(d[1 - k] * a, d[1 - k] * b)
                        hi_w[:, 1 - k] = wide[1] + np.maximum(d[1 - k] * a, d[1 - k] * b)
                        lo_w, hi_w = np.maximum(np.maximum(lo_w, box[:, :2]), mid - edge), np.minimum(np.minimum(hi_w, box[:, 2:]), mid + edge)
                        size = hi_w - lo_w
                        for m in np.where((b > a) & (size > 0.4).all(1) & (size[:, 0] * size[:, 1] > SMALL))[0]:
                            nk, no = int(np.clip(np.ceil(size[m, k]), 1, 120)), int(np.clip(np.ceil(size[m, 1 - k] / 3.0), 2, 400))
                            u, v = (np.arange(nk) + 0.5) / nk * size[m, k] + lo_w[m, k], (np.arange(no) + 0.5) / no * size[m, 1 - k] + lo_w[m, 1 - k]
                            U, V = np.meshgrid(u, v)
                            w = np.empty((U.size, 2))
                            w[:, k], w[:, 1 - k] = U.ravel(), V.ravel()
                            tf, pf = solve(f, q, w, e)
                            g = solid[js[m]]
                            tg, pg = solve(g, g.panels[0], w, e)
                            ok = (pf > a[m]) & (pf < b[m]) & cover(f, tf, True) & cover(g, tg, True)
                            one = float(size[m, 0] * size[m, 1]) / U.size
                            if ok.sum() * one > SMALL:
                                key = (i, int(js[m]))
                                new = np.stack([pf[ok], pg[ok], np.full(int(ok.sum()), one), np.full(int(ok.sum()), len(eyes) * many * many + s)], 1)
                                hits[key] = np.concatenate([hits[key], new]) if key in hits else new
                                found = True
        return found

    def met(pieces: list[Piece], groups: list[set[int]], known: dict[int, set[float]]) -> None:
        """접힌 면마다 한 번이라도 같은 묶음에 들었던 앞면들의 깊이를 known 에 적는다. 매듭을 풀다 보면 앞면이 먼저 빠지고 접힌 면끼리만 남아, 나눌 깊이를 잃는다."""
        for group in groups:
            deep = {pieces[m].part.z for m in group if pieces[m].part.axis < 0}
            for n in group:
                if pieces[n].part.axis >= 0 and not pieces[n].part.sprite:
                    known.setdefault(n_solid[id(pieces[n].part)], set()).update(deep)

    def dice(cuts: dict[int, set[float]], pieces: list[Piece], groups: list[set[int]], known: dict[int, set[float]]) -> bool:
        """맞물린 묶음의 면을 known 에 적힌 모든 깊이에서 나눈다. 앞면과 맞물린 것은 반드시 풀리지만, 물건이 많은 방에서는 토막이 몇 배로 늘어난다."""
        more = False
        for group in groups:
            for n in group:
                c = pieces[n]
                if c.part.axis < 0 or c.part.sprite:
                    continue
                i, (lo, hi) = n_solid[id(c.part)], c.z_range()
                for z in known.get(i, ()):
                    if lo + 0.5 < z < hi - 0.5 and z not in cuts.setdefault(i, set()):
                        cuts[i].add(z)
                        more = True
        return more

    def every() -> tuple[dict[int, set[float]], list[Piece], dict[int, list[int]], dict[tuple[int, int], float]]:
        """한 앞면을 가리기도 하고 가려지기도 하는 면은 그 깊이에서 나누고, 그래도 맞물리는 묶음은 모두 나눈다."""
        cuts = {i: {solid[j].z for j in over[i] if j in under.get(i, ())} for i in over}
        known: dict[int, set[float]] = {}
        while True:
            pieces, of = split(solid, cuts)
            edges = rank(pieces, of)
            groups = knots_in(len(pieces), edges)
            met(pieces, groups, known)
            if not dice(cuts, pieces, groups, known):
                return cuts, pieces, of, edges

    def few(start: dict[int, set[float]]) -> tuple[dict[int, set[float]], list[Piece], dict[int, list[int]], dict[tuple[int, int], float]]:
        """맞물림을 푸는 데 꼭 있어야 하는 자리에서만 나눈다. 면을 가리는 앞면 a 가 그 면에 가려지는 앞면 b 보다 뒤에 있으면 한 덩어리로는 차례를 세울 수 없고,
        a 와 b 사이 어디에서든 한 번 나누면 풀린다. 그런 구간을 모아 가장 적은 깊이로 꿴다. 다른 접힌 면을 거쳐 맞물린 것은 짧은 사슬부터 풀고, 남는 것은 다 나눈다.
        start 는 미리 나누어 둘 자리다."""
        cuts: dict[int, set[float]] = {i: set(z) for i, z in start.items()}

        def stab(i: int, spans: list[tuple[float, float]], lo: float, hi: float) -> bool:
            new = False
            for a, b in sorted(set(spans), key=lambda t: (t[1], -t[0])):
                had = cuts.setdefault(i, set())
                if any(a <= z <= b for z in had):
                    continue
                at = [z for z in (b, a) if lo + 0.5 < z < hi - 0.5]
                if at:
                    had.add(at[0])
                    new = True
            return new

        for i in over:
            stab(i, [(solid[x].z, solid[y].z) for x in over[i] for y in under.get(i, ()) if x == y or (x, y) in pair], *Piece(solid[i], solid[i].panels, 0.0).z_range())
        far = 2
        known: dict[int, set[float]] = {}
        while True:
            pieces, of = split(solid, cuts)
            edges = rank(pieces, of)
            groups = knots_in(len(pieces), edges)
            met(pieces, groups, known)
            after: dict[int, list[int]] = {}
            before: dict[int, list[int]] = {}
            for x, y in edges:
                after.setdefault(x, []).append(y)
                before.setdefault(y, []).append(x)
            more = False
            while groups and not more and far <= CHAIN:
                for group in groups:
                    def reach(n: int, way: dict[int, list[int]]) -> set[int]:
                        """접힌 면만 거쳐 far 걸음 안에 닿는 앞면들"""
                        been, todo, got = {n}, [n], set()
                        for step in range(far):
                            then = []
                            for v in todo:
                                for w in way.get(v, ()):
                                    if w in been or w not in group:
                                        continue
                                    been.add(w)
                                    if pieces[w].part.axis < 0:
                                        got.add(n_solid[id(pieces[w].part)])
                                    elif not pieces[w].part.sprite:
                                        then.append(w)
                            todo = then
                        return got

                    for n in group:
                        c = pieces[n]
                        if c.part.axis >= 0 and not c.part.sprite:
                            up = reach(n, before)
                            spans = [(solid[x].z, solid[y].z) for x in reach(n, after) for y in up if x == y or (x, y) in pair]
                            more |= stab(n_solid[id(c.part)], spans, *c.z_range())
                far += not more
            # 접힌 면끼리 서로 가리는 짝. 긴 쪽을 짧은 쪽의 앞뒤 끝에서 나누면 앞의 몫과 뒤의 몫이 갈린다.
            # 천장을 뚫고 올라간 벽의 옆면처럼 두 면이 서로 꿰뚫었으면 끝에서 나누어도 남는다. 그때는 틀리는 넓이가 작아질 때까지 함께 반씩 나눈다
            for x, y in [] if more else [e for e in edges if e[0] < e[1] and (e[1], e[0]) in edges]:
                a, b = pieces[x], pieces[y]
                if a.part.axis < 0 or b.part.axis < 0 or a.part.sprite or b.part.sprite or a.part is b.part:
                    continue
                ends = [(c, z) for c, d in ((a, b), (b, a)) for z in d.z_range() if c.z_range()[0] + 0.5 < z < c.z_range()[1] - 0.5]
                lo, hi = a.z_range()
                if not ends and hi - lo > 16.0:
                    ends = [(a, (lo + hi) * 0.5), (b, (lo + hi) * 0.5)]
                for c, z in ends:
                    had = cuts.setdefault(n_solid[id(c.part)], set())
                    more |= z not in had
                    had.add(z)
            if not more and not dice(cuts, pieces, groups, known):
                return cuts, pieces, of, edges

    def wrong(pieces: list[Piece], of: dict[int, list[int]], line: list[Piece]) -> tuple[float, list[tuple[float, int, int]]]:
        """세운 줄에서 뒤의 것이 앞의 것을 덮는 데를 잰다. (모두 몇 px², [(넓이, 덮은 그림, 덮인 그림)])이다. 토막이 몇이든 같은 자로 잰다."""
        at = {id(c): n for n, c in enumerate(line)}
        place = np.array([at[id(c)] for c in pieces])
        got: dict[tuple[int, int], float] = {}
        for (i, j), h in hits.items():
            a, b, ahead = place[of_z(pieces, of[i], h[:, 0])], place[of_z(pieces, of[j], h[:, 1])], h[:, 0] < h[:, 1]
            for back, front, bad in ((j, i, ahead & (a < b)), (i, j, ~ahead & (b < a))):
                w = worst(h, bad)
                if w > SMALL:
                    got[(back, front)] = max(got.get((back, front), 0.0), w)
        return sum(got.values()), sorted(((w, x, y) for (x, y), w in got.items()), reverse=True)

    # 다 나누는 쪽과 꼭 필요한 데만 나누는 쪽을 모두 세워 보고, 뒤의 것이 앞의 것을 덮는 넓이가 작은 쪽을 쓴다.
    # 적게 나누는 쪽은 1px 마다 다시 보며 줄을 고친다. 그래도 잘못 덮은 데가 남으면, 거기에 든 면들만 다 나누는 쪽처럼 잘게 나누어 한 번 더 본다
    sides()
    fine, pieces, of, edges = every()
    untie(pieces, edges)
    out = sort(pieces, edges)
    bad = wrong(pieces, of, out)[1]
    fixed = [j for j in cards if not solid[j].sprite]
    start: dict[int, set[float]] = {}
    tries = []
    for turn in range(2):
        while True:
            sides()
            cuts, less, of_less, edges = few(start)
            untie(less, edges)
            line = sort(less, edges)
            if not look(less, of_less, line):
                break
        tries.append((less, of_less, line))
        hurt = {i for _, x, y in wrong(less, of_less, line)[1] for i in (x, y) if i in fine}
        if not hurt:
            break
        start = {i: cuts.get(i, set()) | (fine[i] if i in hurt else set()) for i in set(cuts) | hurt}
    less, of_less, line = min(tries, key=lambda t: wrong(*t)[0])
    area, rows = wrong(less, of_less, line)
    if area <= wrong(pieces, of, out)[0] and len(less) <= 1.5 * len(pieces):      # 토막마다 둘레의 여백이 붙으므로 턱없이 늘어나는 것은 막는다
        out, bad = line, rows
    for w, x, y in bad:
        if w > 20.0:
            print(f"[lay] {solid[x].name} 이 {solid[y].name} 을 {w:.0f}px² 만큼 잘못 가린다")
    # 더하는 빛은 다 세운 줄에 끼운다. 뒤에 있는 것보다는 나중에, 앞에서 가리는 것보다는 먼저 그려야 하는데 둘을 다 지킬 수 없으면 덜 어긋나는 자리를 고른다
    for g in sorted((p for p in parts if p.add), key=lambda p: p.kind):
        for z, share in g.order or [[g.z, 1.0]]:
            cost = np.zeros(len(out) + 1)
            for n, q in enumerate(out):
                if q.part.add or q.part.sprite or not meet(q.part, g):
                    continue
                w = math.sqrt(q.part.w * q.part.h) / q.part.scale
                if g.kind == "beam":
                    behind = q.z_range()[1] <= z
                elif q.z_range()[1] <= z:
                    behind = True
                elif hides(q, g, eyes_for(g, [np.zeros(2)], plan), moves[id(q.part)]):
                    behind = False
                    w *= 20.0
                else:
                    continue
                if behind:
                    cost[:n + 1] += w                              # 이보다 앞에 끼우면 뒤의 것이 빛을 덮는다
                else:
                    cost[n + 1:] += w
            last = max((n for n, q in enumerate(out) if not q.part.sprite), default=-1) + 1      # 움직이는 것보다는 먼저 그린다
            n = int(np.argmin(cost[:last + 1]))
            out.insert(n, Piece(g, g.panels, 0.0, float(share)))
    return paired(out, lit) if lit else out


def paired(order: list[Piece], lit: dict[str, Part]) -> list[Piece]:
    """등이 켜진 모습을 짝의 바로 위에 끼운다. 짝을 나누었으면 같은 자리에서 나누고 같은 끝을 지운다."""
    out = []
    for c in order:
        out.append(c)
        two = None if c.part.add else lit.get(c.part.name)
        if two is not None:
            t = Piece(two, two.panels if two.axis < 0 else c.panels, c.key, c.share)
            t.cut, t.begun = c.cut, c.begun
            out.append(t)
    return out


def hides(q: Piece, g: Part, eyes: list[np.ndarray], moves: list[np.ndarray]) -> bool:
    """q 가 눈부심 g 의 한가운데(등이 있는 자리)를 가릴 때가 있는가"""
    l = g.rgba[..., :3].max(-1)
    y, x = np.where(l > 0.45 * float(l.max()))
    pick = np.linspace(0, len(x) - 1, min(len(x), 60)).astype(int)
    t = np.stack([g.x + (x[pick] + 0.5) / g.scale, g.y + (y[pick] + 0.5) / g.scale], 1)
    p = g.panels[0]["p0"]
    for e in eyes:
        w = t + (e - g.eye) * p
        for m in moves:
            for k in q.panels:
                if q.part.seen(k, e, m):
                    tq, pq = solve(q.part, k, w - m, e - m)
                    if (cover(q.part, tq) & (pq < p)).any():
                        return True
    return False


def knots_in(n: int, edges: dict[tuple[int, int], float]) -> list[set[int]]:
    """서로 맞물려 줄을 세울 수 없는 묶음들(강하게 이어진 것끼리)"""
    go: list[list[int]] = [[] for _ in range(n)]
    for x, y in edges:
        go[x].append(y)
    index, low, on, stack, out = [-1] * n, [0] * n, [False] * n, [], []
    count = 0
    for root in range(n):
        if index[root] >= 0:
            continue
        work = [(root, 0)]
        while work:
            v, i = work.pop()
            if i == 0:
                index[v] = low[v] = count
                count += 1
                stack.append(v)
                on[v] = True
            down = False
            for k in range(i, len(go[v])):
                w = go[v][k]
                if index[w] < 0:
                    work += [(v, k + 1), (w, 0)]
                    down = True
                    break
                if on[w]:
                    low[v] = min(low[v], index[w])
            if down:
                continue
            if low[v] == index[v]:
                got = set()
                while True:
                    w = stack.pop()
                    on[w] = False
                    got.add(w)
                    if w == v:
                        break
                if len(got) > 1:
                    out.append(got)
            if work:
                up = work[-1][0]
                low[up] = min(low[up], low[v])
    return out


def untie(pieces: list[Piece], edges: dict[tuple[int, int], float]) -> None:
    """맞물린 묶음마다 어겨도 가장 덜 틀리는 짝부터 놓아준다. 그래서 틀린 데가 넓으면 lay 가 적어 준다. 짓는 쪽에서 물건을 나누거나 옮겨야 한다."""
    while True:
        found = knots_in(len(pieces), edges)
        if not found:
            return
        for group in found:
            edges.pop(min((e for e in edges if e[0] in group and e[1] in group), key=lambda e: edges[e]))


def sort(pieces: list[Piece], edges: dict[tuple[int, int], float]) -> list[Piece]:
    """먼저 그릴 것부터. 정할 수 없는 사이는 먼 것을 먼저 그린다."""
    after: list[list[int]] = [[] for _ in pieces]
    wait = [0] * len(pieces)
    for x, y in edges:
        after[x].append(y)
        wait[y] += 1
    heap = [(pieces[n].key, n) for n in range(len(pieces)) if wait[n] == 0]
    heapq.heapify(heap)
    out = []
    while heap:
        _, n = heapq.heappop(heap)
        out.append(pieces[n])
        for m in after[n]:
            wait[m] -= 1
            if wait[m] == 0:
                heapq.heappush(heap, (pieces[m].key, m))
    return out


# ── 포개 보기 ──────────────────────────────────────────────

EXTRA = 1.5                    # 접힌 면의 맨 뒤 끝을 이만큼(px) 더 그린다. 그림의 가장자리가 부드럽게 끝나도록
STEEP = 0.006                  # 늘린 몫의 시차는 이보다 벌어지지 않는다. 눈과 x 가 비슷해 날로 보이는 면은 1px 사이에 앞뒤 깊이가 다 지나가므로, 그대로 늘리면 카메라가 오르내릴 때 그 끝이 가시처럼 솟는다


def stretch(piece: Piece) -> list[dict]:
    """그릴 때의 칸들. 맨 뒤 끝과 잘린 끝을 조금 늘린다."""
    out = [dict(q) for q in piece.panels]
    if piece.part.axis < 0 or piece.part.add:
        return out
    q = out[-1]
    s = 1.0 if q["t1"] > q["t0"] else -1.0
    b = (q["p1"] - q["p0"]) / (q["t1"] - q["t0"])
    more = min(EXTRA, STEEP / max(abs(b), 1e-9))
    q["t1"] += s * more
    q["p1"] += b * s * more
    q = out[0]
    # 앞이 잘린 조각은 사이에 끼는 앞면 밑으로 조금 들어간다. 비스듬히 접은 면(x)은 제 앞 끝에서 늘리지 않고 잘린 데서만 늘린다. 늘리지 않으면 두 조각 사이로 뒤의 하늘이 실금처럼 비친다
    if piece.begun or (not q["lip"] and piece.part.side != "x"):
        s = 1.0 if q["t1"] > q["t0"] else -1.0
        b = (q["p1"] - q["p0"]) / (q["t1"] - q["t0"])
        more = min(EXTRA, STEEP / max(abs(b), 1e-9))
        q["t0"] -= s * more
        q["p0"] -= b * s * more
    return out


def fade(piece: Piece, along: np.ndarray) -> np.ndarray:
    """잘린 끝을 지우는 세기. along 은 접힌 방향의 그림 자리다. 켜진 모습은 지우지 않는다. 꺼진 모습 위에 겹쳐 그리므로, 지우면 토막이 만나는
    줄마다 밑의 꺼진 모습이 비쳐 넓은 바닥에 검은 가로줄이 선다. 잘린 끝 너머에는 같은 면의 다음 토막이 이어져 있어 곧게 끝나도 표가 나지 않는다."""
    if not piece.cut or piece.part.lit:
        return np.ones_like(along)
    q = piece.panels[-1]
    s = 1.0 if q["t1"] > q["t0"] else -1.0
    return np.clip((q["t1"] - along) * s * piece.part.scale + 0.5, 0.0, 1.0)


def bulbs(x: np.ndarray, how: dict, on: list[float]) -> np.ndarray:
    """등마다의 밝기 on 에서 자리 x 가 켜진 모습에 얼마나 가까운가(0~1). 게임 셰이더의 bulbs 와 같은 셈이다."""
    near = [1.0 / (1.0 + ((x - at) / how["reach"]) ** 2) ** 2 for at in how["x"]]
    t = np.clip((x - how["from"]) / how["ramp"], 0.0, 1.0)
    return sum(n * k for n, k in zip(near, on)) / sum(near) * t * t * (3.0 - 2.0 * t)


def compose(order: list[Piece], cam: tuple, z: float, depth: bool = False, lit: tuple[dict, list[float]] | None = None) -> np.ndarray:
    """카메라 자리에서 보이는 대로 포갠다. 게임 셰이더(assets/shaders/baked.gdshader)가 하는 일과 같다. depth 를 켜면 색 대신 [시차, 그림 번호]를 돌려준다.
    lit 은 켜고 끄는 등의 자리(rig 의 bulbs)와 등마다의 밝기다. 적지 않으면 모두 꺼져 있다."""
    W, H = int(SCREEN[0] * z), int(SCREEN[1] * z)
    img = np.zeros((H, W, 2 if depth else 3), np.float32)
    if depth:
        img[..., 1] = -1.0
    x0, y0 = cam[0] - SCREEN[0] / 2 / cam[2], cam[1] - SCREEN[1] / 2 / cam[2]
    z = z * cam[2]                                                 # 월드 1px 에 드는 화소
    eye = np.array([cam[0], cam[1] - EYE_UP])
    for n, piece in enumerate(order):
        p = piece.part
        if p.sprite or (depth and p.add) or (p.lit and not lit):
            continue
        for q in stretch(piece):
            if not p.seen(q, eye):
                continue
            k = p.axis
            d = eye - p.eye
            # 이 칸이 화면에서 차지하는 네모
            box = [[p.x, p.x + p.w / p.scale], [p.y, p.y + p.h / p.scale]]
            ends = [[t + d[a] * v for t in box[a] for v in (q["p0"], q["p1"])] if a != k else [q["t0"] + d[a] * q["p0"], q["t1"] + d[a] * q["p1"]] for a in (0, 1)]
            lo, hi = [min(e) for e in ends], [max(e) for e in ends]
            i0, i1 = max(0, int(np.ceil((lo[0] - x0) * z - 0.5))), min(W, int(np.ceil((hi[0] - x0) * z - 0.5)))
            j0, j1 = max(0, int(np.ceil((lo[1] - y0) * z - 0.5))), min(H, int(np.ceil((hi[1] - y0) * z - 0.5)))
            if i0 >= i1 or j0 >= j1:
                continue
            wx = x0 + (np.arange(i0, i1, dtype=np.float32) + 0.5) / z
            wy = y0 + (np.arange(j0, j1, dtype=np.float32) + 0.5) / z
            WX, WY = np.meshgrid(wx, wy)
            WX, WY = WX.astype(np.float32), WY.astype(np.float32)
            if k < 0:
                tx, ty, P = WX - d[0] * q["p0"], WY - d[1] * q["p0"], np.full(WX.shape, q["p0"], np.float32)
                step = 1.0
            else:
                b = (q["p1"] - q["p0"]) / (q["t1"] - q["t0"])
                a = q["p0"] - b * q["t0"]
                step = 1.0 / (1.0 + d[k] * b)
                ta = ((WX if k == 0 else WY) - d[k] * a) * step
                P = a + b * ta
                other = (WY if k == 0 else WX) - d[1 - k] * P
                tx, ty = (ta, other) if k == 0 else (other, ta)
            src = p.rgba
            sc = p.scale
            many = 1
            if k < 0 and sc > z * 1.01:                           # 줄여 볼 때 자글거리지 않게 먼저 줄인다
                if not hasattr(p, "small") or p.small[0] != z:
                    p.small = (z, cv2.resize(src, (max(1, round(p.w * z / sc)), max(1, round(p.h * z / sc))), interpolation=cv2.INTER_AREA))
                src = p.small[1]
            elif k >= 0:
                many = int(np.clip(np.ceil(abs(step) * sc / z), 1, 48))
            fx, fy = src.shape[1] / (p.w / sc), src.shape[0] / (p.h / sc)
            got = None
            for s in range(many):
                o = ((s + 0.5) / many - 0.5) * step / z
                mx = ((tx + (o if k == 0 else 0.0) - p.x) * fx - 0.5).astype(np.float32)
                my = ((ty + (o if k == 1 else 0.0) - p.y) * fy - 0.5).astype(np.float32)
                one = cv2.remap(src, mx, my, cv2.INTER_LINEAR, borderMode=cv2.BORDER_CONSTANT)
                if piece.cut:
                    one = one * fade(piece, (tx if k == 0 else ty) + o)[..., None]
                got = one if got is None else got + one
            got = got / many
            if lit and (p.lit or p.dim):
                w = bulbs(eye[0] + (WX - eye[0]) / (1.0 - P), *lit)[..., None].astype(np.float32)
                got = got * (w if p.lit else 1.0 - w)
            part = img[j0:j1, i0:i1]
            if depth:
                on = got[..., 3] > 0.5
                part[..., 0] = np.where(on, P, part[..., 0])
                part[..., 1] = np.where(on, n, part[..., 1])
            elif p.add:
                part[:] = part + got[..., :3] * piece.share * (1.0 - part)      # 화면(screen) 섞기
            else:
                part[:] = part * (1.0 - got[..., 3:4]) + got[..., :3]
    return img


def cams_of(text: str, d: Path) -> list[tuple[float, float, float]]:
    """명령에 적은 자리들. "x,y" 나 "x,y,배율"을 ; 로 잇는다. 배율을 적지 않으면 방의 평소 배율이다.
    아무것도 적지 않으면 낮은 가로 방은 CAMS 의 다섯 자리를, 싸움터와 위아래로 다니는 방은 카메라가 다니는 데에서 고르게 다섯 자리를 본다.
    바닥의 높이나 방의 너비가 달라 카메라가 CAMS 의 자리에 갈 수 없는 낮은 방은, 요원이 바닥에 섰을 때의 높이에서 방의 처음부터 끝까지를 다섯으로 나눈다."""
    plan = json.loads((d / "plan.json").read_text(encoding="utf-8")) if (d / "plan.json").exists() else {"view": [0.0] * 4}
    if not text and "seats" in plan:
        spots = grid_cams(plan)
        return [spots[int(i)] for i in np.unique(np.linspace(0, len(spots) - 1, 5).round())]
    x0, x1, _, y1 = plan["view"][:4]
    if not text and x1 > x0 and (x1 < 1960.0 or abs(y1 - 440.0) > 1.0):
        return [(float(x), float(y1), float(seats_of(plan)[0][4])) for x in np.linspace(x0, x1, 5)]
    text = text or CAMS
    return [(*(float(v) for v in c.split(",")), float(seats_of(plan)[0][4]))[:3] for c in text.split(";") if c]


def save(path: Path, img: np.ndarray) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray((np.clip(img, 0, 1) * 255 + 0.5).astype(np.uint8)).save(path, **({"quality": 93} if path.suffix.lower() in (".jpg", ".jpeg") else {}))


def cmd_view(a: argparse.Namespace) -> int:
    d = raw_dir(a)
    parts, plan = develop(d, a.room, [s for s in (a.only or "").split(",") if s])
    order = lay(parts, plan)
    how = plan["rig"].get("bulbs")
    lit = (how, [1.0 if s != "0" else 0.0 for s in (a.lit if len(a.lit) > 1 else a.lit * len(how["x"]))]) if a.lit and how else None
    rows = [compose(order, c, a.zoom, lit=lit) for c in cams_of(a.cam, d)]
    n = max(1, a.cols)
    while len(rows) % n:
        rows.append(np.zeros_like(rows[0]))
    save(Path(a.path), np.concatenate([np.concatenate(rows[i:i + n], 1) for i in range(0, len(rows), n)], 0))
    print(f"[view] {a.path}")
    return 0


# ── 정답과 견주기 ──────────────────────────────────────────

def truth_pic(d: Path, i: int, look: dict) -> tuple[np.ndarray, dict]:
    """한 자리에서 한 번에 쏜 정답 그림을 화면 색으로. 층마다 다른 손질(안개 덮기, 바닥 누르기)은 빠져 있으므로 색이 아니라 모서리의 자리를 견준다."""
    meta = json.loads((d / f"truth_{i}.json").read_text(encoding="utf-8"))
    raw = read(d, f"truth_{i}", "color")
    al = np.clip(raw[..., 3:4], 0.0, 1.0)
    return tone(raw[..., :3], look) * al, meta


def cmd_truth(a: argparse.Namespace) -> int:
    d = raw_dir(a)
    cams = cams_of(a.cam, d)
    if shoot(a, ["truth"], cams):
        return 1
    look = look_of(a.room)
    for i, c in enumerate(cams):
        img, _ = truth_pic(d, i, look)
        save(d / f"truth_{int(c[0])}_{int(c[1])}.png", img)
    print(f"[truth] {len(cams)}장 -> {d}")
    return 0


def grid_cams(plan: dict, nx: int = 23, rows: int = 3) -> list[tuple[float, float, float]]:
    """카메라가 다니는 곳을 고루 훑는 자리들. 낮은 가로 방은 요원이 바닥에 서 있을 때의 높이를 가장 촘촘히 보고, 나머지는 위아래로도 고루 본다."""
    if "seats" in plan:
        return stops(plan, 230.0, 125.0 if plan["level"] else 230.0)
    view = plan["view"]
    out = [(float(x), float(view[3]), 1.0) for x in np.linspace(view[0], view[1], nx)]
    for y in np.linspace(view[2], view[3], rows)[:-1]:
        out += [(float(x), float(y), 1.0) for x in np.linspace(view[0], view[1], max(3, nx // 3))]
    return out


def slips(d: Path, order: list[Piece], plan: dict, cams: list[tuple], out: Path | None) -> list[tuple]:
    """카메라 자리마다 포갠 그림과 정답이 몇 px 어긋나는지 잰다. 그림의 시차가 그 점의 진짜 시차와 다르면 화면에서 그만큼 밀려 보인다.
    돌려주는 것은 2px 넘게 어긋난 덩어리들의 [넓이(px), 카메라, 화면 자리, 그려진 그림, 그 깊이, 진짜 깊이, 어긋난 거리]다.
    먼 홀(far)과 앞에 놓은 것(front)은 일부러 흐리고 여러 깊이를 한 장에 모았으므로 따로 센다."""
    k = 1.0
    bad = []
    share, apart, leaks, slim = [], [], 0, 0
    away = np.array([p.part.zone in AWAY + (FRONT,) for p in order] + [False])
    for i, cam in enumerate(cams):
        raw = read(d, f"depth_{i}", "color")                       # [시차, 그림 번호, 무엇이든 맞았는가, 옆면을 따로 굽는 덩어리인가]
        hit, true = raw[..., 2] > 0.5, raw[..., 0]
        both = compose(order, cam, k, depth=True)
        h, w = hit.shape
        got, name = both[:h, :w, 0], both[:h, :w, 1].astype(int)
        on = name >= 0
        gap = np.where(on & hit, got - true, 0.0)
        # 굽는 눈이 지금 눈과 얼마나 떨어져 있었는지. 나란히 본 쪽은 화면 가운데에서 멀수록 떨어져 있고, 한 자리에서 본 쪽은 어디나 같다
        ex = ((np.arange(w) + 0.5) / k - SCREEN[0] / 2)[None, :] / (1.0 - true)
        ey = cam[1] - EYE_UP - (plan["rest"][1] if "rest" in plan else 250.0)
        if plan.get("level"):
            ex = ex * 0.0
        if plan.get("lift"):
            q, here = np.where(on, got, true), cam[1] - EYE_UP
            y = here + (((np.arange(h) + 0.5) / k - SCREEN[1] / 2)[:, None] / cam[2] + EYE_UP) / (1.0 - q)
            ey = (here - eye_at(y, q, plan["lift"])) * cam[2]
        off = np.maximum(np.abs(gap * ex), np.abs(gap * ey))
        off[hit & ~on] = 99.0                                      # 있어야 할 것이 비어 있다
        off[~hit & on] = 0.0
        wrong = cv2.morphologyEx((off > 2.0).astype(np.uint8), cv2.MORPH_OPEN, np.ones((2, 2), np.uint8))
        # 앞의 것이 있어야 할 데로 뒤가 비치는 틈. 한 줄짜리도 눈에 띄므로 가늘다고 버리지 않는다. 진짜로 뒤가 보이는 데의 가장자리는 뺀다.
        # 가는 기둥이나 등처럼 옆면을 굽지 않는 것은 비스듬히 볼 때 그 두께만큼 가늘어질 뿐이라 따로 센다
        open_ = cv2.dilate((~hit | (true > BEHIND)).astype(np.uint8), np.ones((5, 5), np.uint8)) > 0
        thin = (((got - true > 0.08) & on | hit & ~on) & ~open_).astype(np.uint8)
        for s in cv2.connectedComponentsWithStats((thin * (raw[..., 3] < 0.5)).astype(np.uint8), connectivity=8)[2][1:]:
            slim += int(s[4] >= 6)
        for s in cv2.connectedComponentsWithStats((thin * (raw[..., 3] > 0.5)).astype(np.uint8), connectivity=8)[2][1:]:
            if s[4] >= 6:
                leaks += 1
                print(f"  틈  카메라 {cam[0]:.0f},{cam[1]:.0f}  화면 {s[0]},{s[1]} 에서 {s[2]}x{s[3]}, 넓이 {s[4]}")
        back = away[name]
        share.append(float((wrong * ~back).mean()))
        apart.append(float((wrong * back).mean()))
        n, lab, stat, mid = cv2.connectedComponentsWithStats(wrong, connectivity=8)
        for j in range(1, n):
            if stat[j, 4] < 6:
                continue
            m = lab == j
            which = np.bincount(name[m] + 1).argmax() - 1
            if which >= 0 and away[which] and float(np.median(off[m])) < 12.0:
                continue
            part = order[which].part.name if which >= 0 else "(빈 곳)"
            bad.append((int(stat[j, 4] / k / k), cam, (int(stat[j, 0] / k), int(stat[j, 1] / k), int(stat[j, 2] / k), int(stat[j, 3] / k)), part,
                        round(float(EYE_D - EYE_D / (1.0 - np.median(got[m]))), 0), round(float(EYE_D - EYE_D / (1.0 - np.median(true[m]))), 0), round(float(np.median(off[m])), 1)))
        if out:
            pic = compose(order, cam, k)[:h, :w]
            pic[wrong > 0] = pic[wrong > 0] * 0.3 + np.array([0.7, 0.0, 0.5])
            save(out / f"slip_{i:02d}_{int(cam[0])}_{int(cam[1])}{f'_{cam[2]:.2f}' if cam[2] != 1.0 else ''}.jpg", pic)
    print(f"[check] 카메라 {len(cams)}자리, 뒤가 비치는 틈 {leaks}곳(가는 것의 두께가 빠진 데 {slim}곳), 2px 넘게 어긋난 넓이는 평균 {np.mean(share) * 100:.3f} %, 가장 나쁜 자리 {np.max(share) * 100:.3f} % (한 장에 모은 먼 홀은 따로 {np.mean(apart) * 100:.1f} %)")
    return sorted(bad, reverse=True)


def gray(img: np.ndarray) -> np.ndarray:
    return np.sqrt(np.clip(img @ LUM, 0.0, 1.0)).astype(np.float32)


def shift_of(a: np.ndarray, b: np.ndarray, reach: float = 7.0) -> tuple[float, float]:
    """두 가로 무늬가 몇 화소 밀려 있는지(b 가 a 보다 오른쪽이면 +)와 닮은 정도. b 는 양쪽으로 reach 만큼 넓다."""
    n = len(a)
    r = int(reach)
    x = a - a.mean()
    best = []
    for s in range(-r, r + 1):
        y = b[r + s:r + s + n]
        y = y - y.mean()
        best.append(float((x * y).sum() / (np.sqrt((x * x).sum() * (y * y).sum()) + 1e-9)))
    i = int(np.argmax(best))
    if 0 < i < len(best) - 1:
        l, c, h = best[i - 1], best[i], best[i + 1]
        return i - r + 0.5 * (l - h) / (l - 2 * c + h - 1e-9), c
    return float(i - r), best[i]


def lines_of(plan: dict) -> list[tuple]:
    """덩어리마다 따로 구운 면의 모서리들. [이름, 축, 자리, 깊이, 처음, 끝]이고 축이 0 이면 세로 모서리라 자리는 x, 1 이면 가로 모서리라 자리는 y 다."""
    out = []
    for e in plan["parts"]:
        if e["kind"] == "fold" and e["sprite"] == "" and e["side"] != "x":
            for i, (u, z) in enumerate(e["knots"][1:]):            # 첫 마디는 앞면 쪽으로 겹쳐 둔 여유라서 모서리가 아니다
                out.append((f"{e['name']}.{i}", e["axis"], u, z, *e["span"]))
    return out


def edges(d: Path, parts: list[Part], plan: dict, cams: list[tuple], game: list[Path], look: dict) -> list[tuple]:
    """옆면과 윗면의 모서리마다, 정답 그림과 게임 화면에서 자리가 몇 화소(1920 폭 기준) 다른지 잰다. 정답에서 다른 것에 가린 데와,
    정답에는 없는 움직이는 것이 지나는 데는 뺀다."""
    out = []
    loose = plan.get("rig", {}).get("loose", [])                    # 구워만 두고 게임이 스스로 놓지 않는 조각은 찍은 화면에 없으므로 가리지도 않는다
    movers = [(p, moves_of(plan, p.sprite)) for p in parts if p.sprite and p.sprite not in loose]
    for i, cam in enumerate(cams):
        true, meta = truth_pic(d, i, look)
        shape = read(d, f"truth_{i}", "shape")
        z = float(meta["scale"])
        shot = np.asarray(Image.open(game[i]).convert("RGB"), np.float32) / 255.0
        if shot.shape[:2] != true.shape[:2]:
            shot = cv2.resize(shot, (true.shape[1], true.shape[0]), interpolation=cv2.INTER_AREA)
        a, b = gray(true), gray(shot)
        # 가로 모서리는 그림을 눕혀서 세로 모서리와 같은 셈으로 잰다
        A = [cv2.Sobel(a, cv2.CV_32F, 1, 0), cv2.Sobel(a, cv2.CV_32F, 0, 1).T]
        B = [cv2.Sobel(b, cv2.CV_32F, 1, 0), cv2.Sobel(b, cv2.CV_32F, 0, 1).T]
        deep = [shape, shape.transpose(1, 0, 2)]
        org = (cam[0] - SCREEN[0] / 2 / cam[2], cam[1] - SCREEN[1] / 2 / cam[2])
        eye = (cam[0], cam[1] - EYE_UP)
        gone = [(spread(p, [cam[0], cam[0], cam[1], cam[1]], m) + [eye[0] - org[0], eye[1] - org[1]] * 2) * z for p, m in movers]
        for name, k, u, ze, v0, v1 in lines_of(plan):
            q = par(ze)
            h, w = A[k].shape
            su = (u * (1 - q) + eye[k] * q - org[k]) * z
            if not 40 < su < w - 40:
                continue
            c = int(round(su))
            got = []
            for v in np.arange(v0 + 4.0, v1 - 3.0, 9.0):
                sv = int((v * (1 - q) + eye[1 - k] * q - org[1 - k]) * z)
                if not 12 < sv < h - 12 or any(g[k] - 28 < su < g[k + 2] + 28 and g[1 - k] - 8 < sv < g[3 - k] + 8 for g in gone):
                    continue
                near = deep[k][sv, c - 4:c + 5]
                there = (np.abs(near[:, 3] - ze) < 3.0) & (np.abs(near[:, :3]).sum(-1) > 0.1)
                if there.sum() < 2:                                # 다른 것에 가렸다
                    continue
                one, two = A[k][sv - 5:sv + 6, c - 16:c + 17].mean(0), B[k][sv - 5:sv + 6, c - 26:c + 27].mean(0)
                if np.abs(one).max() < 0.05:                       # 정답에서도 보이지 않는 모서리다
                    continue
                s, like = shift_of(one, two, 10)
                if like > 0.6:
                    got.append(s / z * cam[2] * 1.5)
            if len(got) >= 2:
                out.append((name, cam, float(np.median(got)), float(np.max(np.abs(got))), len(got), ze))
    return out


def drifts(true: np.ndarray, shot: np.ndarray) -> tuple[list[tuple], int]:
    """화면을 48px 칸으로 훑으며 정답과 게임의 무늬가 몇 화소 밀려 있는지 잰다. 카메라가 멈춘 방은 접힌 면이 거의 없이 한 장에 담겨서 edges 로 잴 모서리가 남지 않는다.
    돌려주는 것은 [(x, y, 축, 밀린 화소)] 와, 정답에는 무늬가 있는데 게임에서 닮은 것을 찾지 못한 칸의 수다."""
    out, lost = [], 0
    if shot.shape[:2] != true.shape[:2]:
        shot = cv2.resize(shot, (true.shape[1], true.shape[0]), interpolation=cv2.INTER_AREA)
    a, b = gray(true), gray(shot)
    n, r = 48, 10
    for axis in (0, 1):
        one = cv2.Sobel(a, cv2.CV_32F, 1, 0) if axis == 0 else cv2.Sobel(a, cv2.CV_32F, 0, 1).T
        two = cv2.Sobel(b, cv2.CV_32F, 1, 0) if axis == 0 else cv2.Sobel(b, cv2.CV_32F, 0, 1).T
        h, w = one.shape
        for y in range(0, h - 11, 12):
            for x in range(r, w - n - r, 24):
                p = one[y:y + 12, x:x + n].mean(0)
                if np.abs(p).max() < 0.06:                         # 정답에서도 밋밋한 데다
                    continue
                s, like = shift_of(p, two[y:y + 12, x - r:x + n + r].mean(0), r)
                if like > 0.75:
                    out.append((x + n // 2, y + 6, axis, s) if axis == 0 else (y + 6, x + n // 2, axis, s))
                else:
                    lost += 1
    return out, lost


def home_of(picture: str) -> str:
    """이 그림이 깔리는 방을 map_shots.py 가 읽는 꼴(route_x:n)로 준다. 제 이름과 다른 방에 옮긴 그림은 scripts/gfx/RoomMark.gd 의 MOVED 에 적혀 있다."""
    moved = re.search(r"const MOVED: Dictionary = \{(.*?)\}", (ROOT / "scripts/gfx/RoomMark.gd").read_text(encoding="utf-8"), re.S)[1]
    back = {to: own for own, to in re.findall(r'"(\w+)": "(\w+)"', moved)}
    name, n = back.get(picture, picture).rsplit("_", 1)
    return f"route_{name}:{n}"


def film(room: str, cams: list[tuple], out: Path, more: list[str]) -> list[Path]:
    """싸 둔 그림을 단 게임을 카메라 자리마다 찍는다. 구운 원본과 견주는 데 쓰므로 배경은 가라앉히지 않고, 도전 방은 입구의 막을 걷고 찍는다."""
    shutil.rmtree(out, ignore_errors=True)
    only = home_of(room) + "@" + "+".join(f"{x:.2f}:{y:.2f}:{zoom:.4f}" for x, y, zoom in cams)      # 배율을 적지 않으면 어두운 방은 게임이 당겨 둔 배율로 찍힌다
    subprocess.run([sys.executable, str(HERE.parent / "map_shots.py"), "run", str(out), "--only", only, "--no-hud", "--size", "1920x1080", "--shards", "1", *more],
                   env={"EOY_CALM": "0", **os.environ, "EOY_TEX": "1"}, check=True, stdout=subprocess.DEVNULL)
    shots = sorted(out.glob("*.png"), key=lambda p: int(p.stem.rsplit("_", 1)[1]))
    if len(shots) != len(cams):
        raise SystemExit(f"[film] {len(cams)}장을 찍어야 하는데 {len(shots)}장이 나왔다")
    return shots


def cmd_match(a: argparse.Namespace) -> int:
    d = raw_dir(a)
    parts, plan = develop(d, a.room)
    cams, look = cams_of(a.cam, d), look_of(a.room)
    with tempfile.TemporaryDirectory(prefix="match_", ignore_cleanup_errors=True) as td:
        shots = film(a.room, cams, Path(td) / "game", [])
        rows = edges(d, parts, plan, cams, shots, look)
        away = [r for r in rows if r[0].split("_")[0] in AWAY]      # 먼 자리는 흐리고 성기게 구우므로 따로 센다
        rows = [r for r in rows if r not in away]
        good = True
        if len(plan.get("seats", [])) == 1:
            for i in range(len(cams)):
                cells, lost = drifts(truth_pic(d, i, look)[0], np.asarray(Image.open(shots[i]).convert("RGB"), np.float32) / 255.0)
                t = np.abs([c[3] for c in cells])
                for c in sorted(cells, key=lambda c: -abs(c[3]))[:a.top]:
                    print(f"  화면 {c[0]},{c[1]}  {'세로' if c[2] else '가로'}로 {c[3]:+.2f}px")
                print(f"[match] 화면을 칸으로 훑어 무늬가 있는 {len(cells)}칸을 쟀다. 정답과의 차이는 가운데값 {np.median(t):.2f}px, 95 % 가 {np.percentile(t, 95):.2f}px 안, "
                      f"가장 큰 것 {t.max():.2f}px, 2px 안에 든 것 {(t <= 2.0).mean() * 100:.1f} %, 닮은 무늬를 찾지 못한 칸 {lost}개")
                good = good and (t <= 2.0).mean() > 0.98
        s = np.abs([r[2] for r in rows]) if rows else np.zeros(1)
        for r in sorted(rows, key=lambda r: -abs(r[2]))[:a.top]:
            print(f"  {r[0]:14s} 카메라 {r[1][0]:.0f},{r[1][1]:.0f}  {r[2]:+.2f}px (잰 데 {r[4]}곳, z {r[5]:.0f})")
        print(f"[match] 모서리 {len(set(r[0] for r in rows))}줄을 카메라 {len(cams)}자리에서 {len(rows)}번 쟀다. 정답과의 차이(1920 폭 기준)는 "
              f"가운데값 {np.median(s):.2f}px, 95 % 가 {np.percentile(s, 95):.2f}px 안, 가장 큰 것 {s.max():.2f}px, 2px 안에 든 것 {(s <= 2.0).mean() * 100:.1f} %")
        if away:
            t = np.abs([r[2] for r in away])
            print(f"        먼 자리의 모서리는 {len(away)}번 쟀다. 가운데값 {np.median(t):.2f}px, 95 % 가 {np.percentile(t, 95):.2f}px 안")
        if a.out:
            for i, c in enumerate(cams):
                shot = np.asarray(Image.open(shots[i]).convert("RGB"), np.float32) / 255.0
                save(Path(a.out) / f"truth_game_{int(c[0])}{f'_{int(c[1])}' if 'seats' in plan else ''}.jpg", np.concatenate([truth_pic(d, i, look)[0], shot], 0))
    return 0 if good and (s <= 2.0).mean() > 0.98 else 1


def cmd_seams(a: argparse.Namespace) -> int:
    """가까운 것이 있어야 할 데로 뒤가 비치는 틈을 게임 화면에서 찾는다. 게임이 먼 것을 빼고 그 뒤에 자홍색 판을 깔아 주고(MapShots.gd 의 SHOT_SEAMS),
    무엇이 있어야 하는지는 같은 카메라 자리에서 구운 깊이(check 가 남긴 것)에서 읽는다."""
    d = raw_dir(a)
    cams = grid_cams(json.loads((d / "plan.json").read_text(encoding="utf-8")))
    if not a.again and shoot(a, ["depth"], cams):
        return 1
    bad = 0
    with tempfile.TemporaryDirectory(prefix="seams_", ignore_cleanup_errors=True) as td:
        shots = film(a.room, cams, Path(td) / "game", ["--no-actors", "--seams"])
        for i, (cam, path) in enumerate(zip(cams, shots)):
            im = np.asarray(Image.open(path).convert("RGB"), np.int16)
            through = np.minimum(im[..., 0], im[..., 2]) - im[..., 1] > 60      # 뒤가 4분의 1 넘게 비치는 데. 그보다 옅은 한 줄은 뒤의 색에 묻힌다
            raw = read(d, f"depth_{i}", "color")
            open_ = cv2.dilate(((raw[..., 2] < 0.5) | (raw[..., 0] > BEHIND)).astype(np.uint8), np.ones((5, 5), np.uint8))
            open_ |= (raw[..., 3] < 0.5).astype(np.uint8)          # 가는 것은 옆면을 굽지 않는다
            open_ = cv2.resize(open_, (im.shape[1], im.shape[0]), interpolation=cv2.INTER_NEAREST) > 0
            found = (through & ~open_).astype(np.uint8)
            true = cv2.resize(raw[..., 0], (im.shape[1], im.shape[0]), interpolation=cv2.INTER_NEAREST)
            n, who, box, _ = cv2.connectedComponentsWithStats(found, connectivity=8)
            for j in sorted(range(1, n), key=lambda j: -box[j][4]):
                b = box[j]
                if b[4] < 40:                                      # 그림을 겹쳐 놓은 가장자리에 남는 한두 줄은 눈에 띄지 않는다
                    continue
                bad += 1
                if bad <= a.top:
                    deep = float(np.median(true[who == j]))        # 그 자리에 있어야 할 것의 깊이. 어느 덩어리의 틈인지 찾을 때 본다
                    print(f"  카메라 {cam[0]:.0f},{cam[1]:.0f}  화면 {b[0]},{b[1]} 에서 {b[2]}x{b[3]}, 넓이 {b[4]}, z {EYE_D - EYE_D / (1.0 - deep):.0f}")
            if a.out and n > 1:
                save(Path(a.out) / f"seam_{cam[0]:.0f}_{cam[1]:.0f}.png", np.where(cv2.dilate(found, np.ones((9, 9), np.uint8))[..., None] > 0, im / 255.0, im / 1020.0))
    print(f"[seams] 카메라 {len(cams)}자리에서 뒤가 비치는 틈 {bad}곳")
    return 1 if bad else 0


def cmd_check(a: argparse.Namespace) -> int:
    d = raw_dir(a)
    parts, plan = develop(d, a.room)
    out = Path(a.out) if a.out else None
    cams = cams_of(a.cam, d) if a.cam else grid_cams(plan)
    if not a.again and shoot(a, ["depth"], cams):
        return 1
    order = lay(parts, plan)
    rows = slips(d, order, plan, cams, out)
    for r in rows[:a.top]:
        print(f"  넓이 {r[0]:6d}  카메라 {r[1][0]:.0f},{r[1][1]:.0f}  화면 {r[2]}  {r[3]:22s} z {r[4]:.0f}, 정답 z {r[5]:.0f}, {r[6]}px")
    return 0


# ── 싸기 ──────────────────────────────────────────────────
# 그림을 128 화소짜리 조각으로 자르고, 카메라가 어디에 있어도 앞의 불투명한 그림에 가리는 조각은 버린다. 남은 조각을 그리는 차례대로
# 큰 판(2048)에 모아 담으므로, 게임은 판 하나를 한 번에 그린다. 그리기 호출은 판의 수에 움직이는 것의 수를 더한 만큼이면 된다.
# 굴곡 그림(_n)은 폭발이 번쩍일 때만 읽는 것이라 가로세로 반 크기로 줄인다.

PAGE = 2048
BLOCK = 128
GUTTER = 4                     # 조각 둘레에 이웃 화소를 더 담는 너비. 늘려 그릴 때와 압축할 때 옆 조각의 색이 새지 않는다
CELL = 8.0                     # 가려지는지 살피는 칸의 크기(월드 px)
FLAG = {"floor": 1, "far": 2, "x": 4, "y": 8, "add": 16, "beam": 32, "wave": 64, "fall": 128, "lit": 256, "dim": 512}      # 꼭짓점에 적는 표시. 게임 셰이더의 것과 같아야 한다
WET = {"wave": 64, "surf": 64, "fall": 128}      # 게임이 움직이는 물의 자리(zone). wave 와 surf 는 물의 윗면이고 fall 은 떨어지는 물이다. 둘로 나눈 까닭은 자리마다 해상도가 달라서다


def _webp(img: np.ndarray, quality: int) -> bytes:
    b = io.BytesIO()
    Image.fromarray((np.clip(img, 0.0, 1.0) * 255.0 + 0.5).astype(np.uint8)).save(b, "WEBP", quality=quality, method=6, exact=True)
    return b.getvalue()


def bleed(rgb: np.ndarray, al: np.ndarray, reach: int = 24) -> np.ndarray:
    """투명한 곳을 가까운 색으로 채운다. 압축과 늘려 그리기가 가장자리 너머의 색을 끌어와도 테가 생기지 않는다."""
    w = (al > 0.02).astype(np.float32)[..., None]
    out, have = rgb * w, w
    step = 1
    while step <= reach:
        k = step * 2 + 1
        near = cv2.blur(out * have, (k, k))
        n = cv2.blur(have, (k, k))
        n = n[..., None] if n.ndim == 2 else n
        fill = near / np.maximum(n, 1e-5)
        take = (have < 0.5) & (n > 1e-4)
        out = np.where(take, fill, out)
        have = np.where(take, 1.0, have).astype(np.float32)
        step *= 2
    return out


def seen_cells(order: list[Piece], plan: dict) -> list[np.ndarray | None]:
    """그리는 단위마다 칸(CELL)별로 카메라에 보일 때가 있는지를 돌려준다. 앞면은 가로세로 칸, 접힌 면은 길이 방향의 칸이다. 늘 다 쓰는 것은 None 이다."""
    if "seats" in plan:
        cams = stops(plan, 52.0, 56.0)
    else:
        x0, x1, y0, y1 = plan["view"]
        cams = [(cx, cy, 1.0) for cy in np.linspace(y0, y1, 6) for cx in np.linspace(x0, x1, 45)]
    grid: list[np.ndarray | None] = []
    solid: list[np.ndarray | None] = []
    for c in order:
        p = c.part
        w, h = int(np.ceil(p.w / p.scale / CELL)) + 1, int(np.ceil(p.h / p.scale / CELL)) + 1
        shut = None
        if p.sprite or p.kind == "beam":
            grid.append(None)
        elif p.axis >= 0:
            grid.append(np.zeros(h if p.axis == 0 else w, bool))
        else:
            grid.append(np.zeros((h, w), bool))
            if not p.add:
                k = int(np.ceil(CELL * p.scale * 3.0)) | 1        # 화면의 칸과 그림의 칸은 한 칸까지 어긋나므로 가장자리에서 한 칸 반을 뺀다
                low = cv2.erode(p.rgba[..., 3], np.ones((k, k), np.uint8), borderType=cv2.BORDER_CONSTANT, borderValue=0.0)
                yy = np.clip(((np.arange(h) + 0.5) * CELL * p.scale).astype(int), 0, p.h - 1)
                xx = np.clip(((np.arange(w) + 0.5) * CELL * p.scale).astype(int), 0, p.w - 1)
                shut = low[np.ix_(yy, xx)] > 0.996
        solid.append(None if p.lit else shut)                      # 켜진 모습은 꺼져 있을 때 비치지 않으므로 뒤의 것을 가리지 않는다
    pad = 32.0                                                    # 화면이 흔들릴 때 드러나는 몫
    for cx, cy, zoom in cams:
        hx, hy = SCREEN[0] / 2 / zoom + pad, SCREEN[1] / 2 / zoom + pad
        nx, ny = int(2 * hx / CELL), int(2 * hy / CELL)
        e = np.array([cx, cy - EYE_UP])
        wx0, wy0 = cx - hx, cy - hy
        shut = np.zeros((ny, nx), bool)
        for n in range(len(order) - 1, -1, -1):
            g = grid[n]
            if g is None:
                continue
            p = order[n].part
            d = e - p.eye
            if p.axis < 0:
                q = p.panels[0]["p0"]
                i, j = int(np.floor((wx0 - d[0] * q - p.x) / CELL)), int(np.floor((wy0 - d[1] * q - p.y) / CELL))
                a0, a1, b0, b1 = max(0, -i), min(nx, g.shape[1] - i), max(0, -j), min(ny, g.shape[0] - j)
                if a0 >= a1 or b0 >= b1:
                    continue
                here = shut[b0:b1, a0:a1]
                g[b0 + j:b1 + j, a0 + i:a1 + i] |= ~here
                if solid[n] is not None:
                    shut[b0:b1, a0:a1] = here | solid[n][b0 + j:b1 + j, a0 + i:a1 + i]
                continue
            k = p.axis
            o0, at, many = (wy0, p.y, ny) if k == 0 else (wx0, p.x, nx)
            a0 = wx0 if k == 0 else wy0
            for q in order[n].panels:
                if not p.seen(q, e):
                    continue
                s = sorted((q["t0"] + d[k] * q["p0"], q["t1"] + d[k] * q["p1"]))
                i0, i1 = max(0, int((s[0] - a0) / CELL)), min(nx if k == 0 else ny, int((s[1] - a0) / CELL) + 1)
                if i0 >= i1:
                    continue
                free = ~shut[:, i0:i1].all(1) if k == 0 else ~shut[i0:i1, :].all(0)
                for v in (q["p0"], q["p1"]):
                    c = np.floor((o0 + (np.arange(many) + 0.5) * CELL - d[1 - k] * v - at) / CELL).astype(int)
                    ok = free & (c >= 0) & (c < len(g))
                    g[c[ok]] = True
    out: list[np.ndarray | None] = []
    for g in grid:
        if g is None:
            out.append(None)
        elif g.ndim == 1:
            out.append(cv2.dilate(g.astype(np.uint8)[:, None], np.ones((5, 1), np.uint8))[:, 0] > 0)
        else:
            out.append(cv2.dilate(g.astype(np.uint8), np.ones((5, 5), np.uint8)) > 0)
    return out


class Block:
    """판에 담을 조각 하나. 그림의 (x, y, w, h) 화소와, 그것을 어느 그리는 단위가 쓰는지."""

    __slots__ = ("n", "x", "y", "w", "h", "page", "px", "py")

    def __init__(self, n: int, x: int, y: int, w: int, h: int) -> None:
        self.n, self.x, self.y, self.w, self.h = n, x, y, w, h
        self.page = self.px = self.py = 0


def shelve(blocks: list[Block]) -> int:
    """조각들을 높은 것부터 줄지어 놓는다. 한 판에 다 들어가면 쓴 높이를, 넘치면 0 을 돌려준다."""
    x = y = tall = 0
    for b in sorted(blocks, key=lambda b: (-b.h, b.n, b.y, b.x)):
        sw, sh = b.w + (b.w & 1) + GUTTER * 2, b.h + (b.h & 1) + GUTTER * 2
        if x + sw > PAGE:
            x, y, tall = 0, y + tall, 0
        if y + sh > PAGE:
            return 0
        b.px, b.py = x + GUTTER, y + GUTTER
        tall = max(tall, sh)
        x += sw
    return y + tall


def deal(blocks: list[Block]) -> list[tuple[list[Block], int]]:
    """그리는 차례를 지키며 조각을 판마다 나눈다. 돌려주는 것은 판마다의 (조각들, 쓴 높이)다."""
    out = []
    while blocks:
        lo, hi = 1, len(blocks)
        while lo < hi:                                             # 한 판에 들어가는 가장 긴 앞토막을 찾는다
            m = (lo + hi + 1) // 2
            if shelve(blocks[:m]):
                lo = m
            else:
                hi = m - 1
        used = shelve(blocks[:lo])
        for b in blocks[:lo]:
            b.page = len(out)
        out.append((blocks[:lo], used))
        blocks = blocks[lo:]
    return out


def surface(p: Part, d: Path) -> tuple[np.ndarray, np.ndarray | None]:
    """판에 담을 꼴. 색은 제곱근으로 펴고, 굴곡은 [법선 x, 법선 y, 바탕색 밝기, 0] 을 반 크기로 줄인다."""
    if p.add:
        c = np.sqrt(np.clip(p.rgba[..., :3], 0.0, 1.0))
        return np.concatenate([c, np.ones_like(c[..., :1])], -1), None
    al = p.rgba[..., 3]
    base, shape = read(d, p.name, "base"), read(d, p.name, "shape")
    lum = (base[..., :3] @ LUM) * (0.30 + 0.70 * np.clip(base[..., 3], 0.0, 1.0))      # 틈새에는 순간 빛도 덜 든다
    body = np.stack([shape[..., 0] * 0.5 + 0.5, shape[..., 1] * 0.5 + 0.5, np.sqrt(np.clip(lum, 0.0, 1.0))], -1)
    rgb = p.rgba[..., :3]
    if float(al.min()) < 0.996:
        rgb = bleed(rgb / np.maximum(al, 0.02)[..., None], al)
        body = bleed(body, al)
    body = cv2.resize(body, ((p.w + 1) // 2, (p.h + 1) // 2), interpolation=cv2.INTER_AREA)
    if p.zone in AWAY + (FRONT,):                                  # 흐린 가장자리에는 표본의 잡음이 남는다. 눈에는 띄지 않으면서 파일만 키우므로 고른다
        al = cv2.GaussianBlur(al, (0, 0), 0.8)
    return np.concatenate([np.sqrt(np.clip(rgb, 0.0, 1.0)), al[..., None]], -1).astype(np.float32), body


SAME = 0.012                   # 등이 켜져도 화면의 밝기가 이만큼(0~1)밖에 달라지지 않는 자리는 켜진 모습을 담지 않는다


def fresh(p: Part, old: Part) -> np.ndarray:
    """등이 켜졌을 때 평소의 그림 old 와 달라지는 화소. 잡음을 지우려고 고르게 편 다음 견주고 둘레로 조금 넓힌다. 달라지지 않는 자리에는 밑에 깔린 평소의 그림이 그대로 비친다."""
    was = old.rgba if old.rgba.shape == p.rgba.shape else cv2.resize(old.rgba, (p.w, p.h), interpolation=cv2.INTER_LINEAR)
    k = int(10.0 * p.scale) | 1
    d = np.abs(cv2.blur(p.rgba[..., :3] - was[..., :3], (k, k))).max(2) > SAME
    return cv2.dilate(d.astype(np.uint8), np.ones((k, k), np.uint8)) > 0


def chop(n: int, piece: Piece, there: np.ndarray, seen: np.ndarray | None) -> list[Block]:
    """그리는 단위 하나를 조각으로 자른다. 빈 조각과 보일 때가 없는 조각은 버리고, 앞면은 빈 가장자리도 잘라 겹쳐 칠하는 넓이를 줄인다."""
    p = piece.part
    x0, y0, x1, y1 = 0, 0, p.w, p.h
    if p.axis >= 0 and not p.add:
        t = [v for q in stretch(piece) for v in (q["t0"], q["t1"])]
        o = p.x if p.axis == 0 else p.y
        lo, hi = int(np.floor((min(t) - o) * p.scale)), int(np.ceil((max(t) - o) * p.scale))
        if p.axis == 0:
            x0, x1 = max(0, lo), min(p.w, hi)
        else:
            y0, y1 = max(0, lo), min(p.h, hi)
    if seen is not None:
        iy = np.minimum((np.arange(p.h) / p.scale / CELL).astype(int), len(seen) - 1)
        if seen.ndim == 2:
            ix = np.minimum((np.arange(p.w) / p.scale / CELL).astype(int), seen.shape[1] - 1)
            there = there & seen[np.ix_(iy, ix)]
        elif p.axis == 0:
            there = there & seen[iy][:, None]
        else:
            there = there & seen[np.minimum((np.arange(p.w) / p.scale / CELL).astype(int), len(seen) - 1)][None, :]
    step = BLOCK // 2 if p.add else BLOCK                          # 빛줄기는 해상도가 낮아 조각도 잘게 잘라야 빈 데가 덜 담긴다
    out = []
    for ty in range(y0, y1, step):
        for tx in range(x0, x1, step):
            part = there[ty:min(ty + step, y1), tx:min(tx + step, x1)]
            if not part.any():
                continue
            a, b, c, e = 0, part.shape[0], 0, part.shape[1]
            ys, xs = np.where(part.any(1))[0], np.where(part.any(0))[0]
            if p.axis != 1 or p.add:
                a, b = max(0, (ys[0] - 2) & ~1), min(part.shape[0], (ys[-1] + 4) & ~1)
            if p.axis != 0 or p.add:
                c, e = max(0, (xs[0] - 2) & ~1), min(part.shape[1], (xs[-1] + 4) & ~1)
            out.append(Block(n, int(tx + c), int(ty + a), int(e - c), int(b - a)))
    return out


def quads_of(piece: Piece, b: Block) -> list[list]:
    """조각 하나를 그리는 네모들. 접힌 면은 시차가 꺾이는 자리마다 나눈다. [x0, y0, x1, y1, u, v, 시차, 시차, 어느 칸인가]이고 u 와 v 는 판 위의 화소 자리다."""
    p = piece.part
    x0, y0 = p.x + b.x / p.scale, p.y + b.y / p.scale
    x1, y1 = x0 + b.w / p.scale, y0 + b.h / p.scale
    out = []
    for i, q in enumerate(stretch(piece)):
        if p.axis < 0:
            out.append([x0, y0, x1, y1, b.px, b.py, q["p0"], q["p0"], i])
            continue
        lo, hi = (x0, x1) if p.axis == 0 else (y0, y1)
        s, e = max(lo, min(q["t0"], q["t1"])), min(hi, max(q["t0"], q["t1"]))
        if e - s < 1e-3:
            continue
        k = (q["p1"] - q["p0"]) / (q["t1"] - q["t0"])
        ps, pe = q["p0"] + k * (s - q["t0"]), q["p0"] + k * (e - q["t0"])
        if p.axis == 0:
            out.append([s, y0, e, y1, b.px + (s - x0) * p.scale, b.py, ps, pe, i])
        else:
            out.append([x0, s, x1, e, b.px, b.py + (s - y0) * p.scale, ps, pe, i])
    return out


def thread(quads: list[list[float]]) -> list:
    """네모들을 글자 한 줄로 줄인다. 자리는 1000분의 1, 시차는 100만분의 1 단위의 정수로 바꿔 열끼리 모으고 앞의 것과의 차이만 적는다.
    글로 풀어 적으면 방 하나에 0.25 MB 이고 읽는 데도 오래 걸린다. BakedRoom._thread 가 되돌린다."""
    a = np.array(quads, np.float64) * ([1e3] * 6 + [1e6] * 2)
    a = np.round(a).astype(np.int64)
    a = np.diff(a, axis=0, prepend=0).astype("<i4")
    raw = zlib.compress(a.T.tobytes(), 9)
    return [len(quads), base64.b64encode(raw).decode("ascii")]


def cmd_pack(a: argparse.Namespace) -> int:
    d = raw_dir(a)
    parts, plan = develop(d, a.room)
    rig = plan.get("rig", {})
    # 방의 그림 사이에 끼지 않는 것은 뒤로 모은다. 제 z 에 따로 그리는 것(floors, front)과 게임이 꺼내 놓는 것(loose)이다. 사이에 두면 그때마다 덩어리가 끊겨 그리기 호출이 는다
    away = {s: n for n, s in enumerate(rig.get("loose", []))}
    order = sorted(lay(parts, plan), key=lambda c: 2 + away[c.part.sprite] if c.part.sprite in away else int(not c.part.sprite and (c.part.zone in rig.get("floors", {}) or c.part.zone == FRONT)))
    seen = seen_cells(order, plan)
    looks = {id(p): p for p in parts}
    plain = {p.name: p for p in parts}
    with ThreadPoolExecutor(max_workers=5) as pool:
        faces = dict(zip(looks, pool.map(lambda p: surface(p, d), looks.values())))
    blocks: list[Block] = []
    for n, piece in enumerate(order):
        img = faces[id(piece.part)][0]
        there = img[..., :3].max(-1) > 0.04 if piece.part.add else img[..., 3] > 0.004
        if piece.part.twin and not piece.part.add:
            there = there & fresh(piece.part, plain[piece.part.twin])
        blocks += chop(n, piece, there, seen[n])
    pages = deal(blocks)
    jobs, pixels, sizes = {}, 0, {}
    with ThreadPoolExecutor(max_workers=6) as pool:
        for i, (mine, used) in enumerate(pages):
            sheet = np.zeros((used, PAGE, 4), np.float32)
            body = np.full(((used + 1) // 2, PAGE // 2, 3), 0.5, np.float32)
            g = GUTTER
            for b in mine:
                piece = order[b.n]
                p = piece.part
                img, low = faces[id(p)]
                yy = np.clip(np.arange(b.y - g, b.y + b.h + g), 0, p.h - 1)
                xx = np.clip(np.arange(b.x - g, b.x + b.w + g), 0, p.w - 1)
                part = img[np.ix_(yy, xx)]
                if piece.cut:                                      # 앞면에 끼려고 자른 끝을 부드럽게 지운다
                    t = (p.x + (np.arange(b.x - g, b.x + b.w + g) + 0.5) / p.scale) if p.axis == 0 else (p.y + (np.arange(b.y - g, b.y + b.h + g) + 0.5) / p.scale)
                    f = fade(piece, t)
                    part = part.copy()
                    part[..., 3] *= f[None, :] if p.axis == 0 else f[:, None]
                sheet[b.py - g:b.py - g + len(yy), b.px - g:b.px - g + len(xx)] = part
                if low is not None:
                    yy = np.clip(np.arange((b.y - g) // 2, (b.y - g) // 2 + (b.h + 1) // 2 + g), 0, low.shape[0] - 1)
                    xx = np.clip(np.arange((b.x - g) // 2, (b.x - g) // 2 + (b.w + 1) // 2 + g), 0, low.shape[1] - 1)
                    to = body[(b.py - g) // 2:(b.py - g) // 2 + len(yy), (b.px - g) // 2:(b.px - g) // 2 + len(xx)]
                    to[:] = low[np.ix_(yy, xx)][:to.shape[0], :to.shape[1]]
            sizes[f"a{i}"] = [PAGE, used]
            pixels += sheet.shape[0] * sheet.shape[1] + body.shape[0] * body.shape[1]
            # 투명도는 줄이지 않고 담기는데 결이 잘아서 색보다 커지곤 한다. 가장자리에만 쓰이므로 열여섯 단이면 넉넉하다
            sheet[..., 3] = np.round(sheet[..., 3] * 15.0) / 15.0
            jobs[f"a{i}"] = pool.submit(_webp, sheet, 84)
            jobs[f"a{i}_n"] = pool.submit(_webp, body, 80)
    # 그리는 차례대로, 판과 움직이는 것이 같은 동안을 한 덩어리로 묶는다
    floors = plan.get("rig", {}).get("floors", {})                 # 자리 → 게임에서 그릴 z. 뒤에 매달린 보스와 앞을 지나는 열차를 방의 앞쪽과 뒤쪽 사이에 끼우는 방에서만 적는다
    draw: list[dict] = []
    quads: list[list[float]] = []
    by: dict[tuple[int, int], list[Block]] = {}
    for b in blocks:
        by.setdefault((b.n, b.page), []).append(b)
    for n, page in sorted(by):
        piece = order[n]
        p = piece.part
        kind = {"page": f"a{page}", "sprite": p.sprite, **({"front": True} if p.zone == FRONT else {}), **({"z": int(floors[p.zone])} if p.zone in floors and not p.sprite else {})}
        if not draw or any(draw[-1].get(k) != kind.get(k) for k in ("page", "sprite", "front", "z")):
            draw.append({**kind, "parts": []})
        flag = (FLAG["floor"] if p.look == "floor" else 0) | (FLAG["far"] if p.zone in AWAY else 0) | (FLAG["add"] if p.add else 0) | (FLAG["beam"] if p.kind == "beam" else 0) | WET.get(p.zone, 0)
        flag |= (FLAG["lit"] if p.lit else 0) | (FLAG["dim"] if p.dim else 0)
        if p.axis >= 0 and not p.add:
            flag |= FLAG["x"] if p.axis == 0 else FLAG["y"]
        groups: dict[int, list] = {}
        for b in by[(n, page)]:
            for q in quads_of(piece, b):
                groups.setdefault(q[8], []).append(q[:8])
        for i, q in sorted(groups.items()):
            draw[-1]["parts"].append({"r": [round(float(v), 2) for v in p.eye], "k": p.scale, "a": max(0, p.axis), "f": flag, "g": piece.share, "see": [round(float(v), 3) for v in piece.panels[i]["see"]], "n": len(q)})
            quads += q
    keep = {"view": plan["view"], "rig": plan.get("rig", {}), "spots": {k: v["at"] for k, v in plan.get("spots", {}).items()}, "pages": sizes, "draw": draw, "quads": thread(quads)}
    if "lay" in plan:
        roomfile.note(a.room, int(plan["lay"]))
    total = roomfile.bundle(a.room, keep, {k: j.result() for k, j in jobs.items()})
    print(f"[pack] 판 {len(pages)}장, 덩어리 {len(draw)}개, 네모 {len(quads)}개, 파일 {total / 1e6:.2f} MB, 화소 {pixels / 1e6:.1f} M(그래픽 메모리 {pixels * 4 / 1e6:.0f} MB) -> assets/baked/rooms/{a.room}.room")
    return 0


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sp = ap.add_subparsers(dest="cmd", required=True)
    s = sp.add_parser("shoot")
    s.add_argument("room")
    s.add_argument("--only", help="구울 그림. 이름, 자리(zone), 움직이는 것의 이름을 쉼표로 잇는다. 끝에 * 를 붙이면 그렇게 시작하는 것 모두")
    s.add_argument("--res", type=float, default=1.0, help="해상도 배수. 미리 볼 때 0.5")
    s.add_argument("--crop", help="그림 좌표의 네모 x,y,w,h")
    s.add_argument("--noisy", action="store_true", help="잡음을 걷지 않는다")
    s.add_argument("--dry", action="store_true", help="굽지 않고 그림의 목록만 적는다")
    s.set_defaults(fn=cmd_shoot)
    v = sp.add_parser("view")
    v.add_argument("room")
    v.add_argument("path")
    v.add_argument("--cols", type=int, default=1)
    v.add_argument("--zoom", type=float, default=1.0)
    v.add_argument("--only")
    v.add_argument("--lit", default="", help="켜고 끄는 등이 있는 방에서 등을 켜고 본다. 1 이면 모두, 11000 처럼 적으면 왼쪽부터 하나씩이다")
    v.set_defaults(fn=cmd_view)
    t = sp.add_parser("truth")
    t.add_argument("room")
    t.set_defaults(fn=cmd_truth)
    c = sp.add_parser("check")
    c.add_argument("room")
    c.set_defaults(fn=cmd_check)
    m = sp.add_parser("match")
    m.add_argument("room")
    m.set_defaults(fn=cmd_match)
    j = sp.add_parser("seams")
    j.add_argument("room")
    j.set_defaults(fn=cmd_seams)
    k = sp.add_parser("pack")
    k.add_argument("room")
    k.add_argument("--keep", action="store_true", help="다 묶은 뒤에도 날것을 지우지 않는다. 방 하나에 2GB쯤 된다")
    k.set_defaults(fn=cmd_pack)
    for q in (s, v, t, c, m, j, k):
        q.add_argument("--raw")
    for q in (c, m, j):
        q.add_argument("--out", help="견준 그림을 남길 폴더")
        q.add_argument("--top", type=int, default=20)
    for q in (c, j):
        q.add_argument("--again", action="store_true", help="깊이를 다시 굽지 않는다")
    for q in (s, t, c, j):
        q.add_argument("--spp", type=float, default=1.0, help="표본 수 배수")
        q.add_argument("--timeout", type=int, default=600)
    for q in (v, t, c, m):
        q.add_argument("--cam", default="", help="카메라 가운데 x,y. 세미콜론으로 여러 자리. 적지 않으면 방의 갈래에 맞춰 다섯 자리를 고른다")
    a = ap.parse_args()
    rc = a.fn(a)
    if a.cmd == "pack" and not rc and not a.keep:
        shutil.rmtree(raw_dir(a), ignore_errors=True)      # 다시 필요하면 1분이면 굽는다. 남겨 두면 방마다 2GB씩 쌓인다
    return rc


if __name__ == "__main__":
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
