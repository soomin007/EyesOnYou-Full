"""방에 놓이는 장치를 3D 로 지어 찍고, 게임이 쓰는 그림판으로 모은다.

    python tools/bake/devices.py [--only van168_*,exit] [--draft]      조각을 찍고 다시 모은다(--only 는 그 조각만 새로 찍는다)
    python tools/bake/devices.py --pack                               찍지 않고 모으기만 한다
    python tools/bake/devices.py --page still                         그 판에 드는 조각만 찍어 그 판만 다시 모은다. 나머지 판의 파일과 자리표는 그대로 둔다
    python tools/bake/devices.py --view <그림.png> [--only deck180]    찍은 조각에 빛을 비춰 크게 늘어놓는다
    python tools/bake/devices.py --rooms                              방마다 무엇을 방과 함께 굽고 무엇을 게임이 그리는지, 예전 그림이 남았는지 적는다

장치의 생김새는 tools/bake/Devices.gd 가 짓는다. 찍을 조각의 목록도 그 파일의 sheet() 에 있다.
방을 구울 때 함께 굽는 붙박이는 여기서 다루지 않는다(Devices.gd 의 place 를 방 스크립트가 부른다).
여기서는 움직이거나 부서지거나 상태가 바뀌는 것, 그리고 아직 굽지 않은 방에 놓을 붙박이를 찍는다. 빛은 굽지 않는다.

판(page) 하나가 파일 하나(assets/baked/devices/<판>.room)이고 그림 세 장이 들어 있다. 어느 방에서 어느 판을 받을지는 BakedDevice.needs 가 셈한다.
    a   rgb 바탕색, a 투명도
    b   rg 굴곡(화면 기준 x 오른쪽, y 아래), b 광택과 재질, a 구석 그늘
    c   rgb 왼쪽 위, 위, 오른쪽 위에서 오는 빛이 가려지지 않는 정도, a 색을 입힐 몫이나 제 등이 비추는 빛
광택 칸의 뜻은 assets/shaders/device_baked.gdshader 의 머리말에 있다. 자리표는 scripts/gfx/BakedDevices.gd 에 적는다.
"""
from __future__ import annotations

import argparse
import io
import json
import re
import sys
import tempfile
import time
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))
sys.path.insert(0, str(ROOT / "tools" / "bake"))
import roomfile  # noqa: E402
from hidden_desktop import isolated_env, run_headless, run_hidden  # noqa: E402

CACHE = ROOT / "build" / "bake" / "devices"
TABLE = ROOT / "scripts" / "gfx" / "BakedDevices.gd"
PAD = 3                # 조각 둘레에 남기는 점. 작게 줄여 그릴 때 옆 조각이 번져 들어오지 않게 한다
WORDS = {"04": "04", "17": "17", "09": "09", "C3": "C3", "7": "7"}      # 물건에 찍는 번호. 말에 따라 바뀌지 않는 숫자와 기호만 쓴다


# ── 찍기 ──────────────────────────────────────────────────

def glyphs(path: Path) -> dict:
    sheet = Image.new("L", (1024, 512), 0)
    d = ImageDraw.Draw(sheet)
    font = ImageFont.truetype(str(ROOT / "assets/fonts/Pretendard-Regular.otf"), 110)
    x, table = 8, {}
    for key, word in WORDS.items():
        l, t, r, b = d.textbbox((0, 0), word, font=font, stroke_width=8)
        d.text((x - l, 20 - t), word, fill=255, font=font, stroke_width=8)
        d.rectangle((x - 2, 20 + (b - t) * 0.5 - 4, x + r - l + 2, 20 + (b - t) * 0.5 + 4), fill=0)      # 스텐실의 끊긴 자리
        table[key] = [x, 20, r - l, b - t]
        x += r - l + 20
    Image.fromarray(cv2.GaussianBlur(np.asarray(sheet), (0, 0), 1.0)).save(path)
    return table


def shoot(only: list[str], draft: bool) -> None:
    CACHE.mkdir(parents=True, exist_ok=True)
    table = glyphs(CACHE / "glyphs.png")
    job = {"only": only, "res": 1.0, "spp": 0.25 if draft else 1.0, "out": str(CACHE).replace("\\", "/"),
           "glyphs": str(CACHE / "glyphs.png").replace("\\", "/"), "glyph_table": table}
    (CACHE / "job.json").write_text(json.dumps(job), encoding="utf-8")
    t0 = time.time()
    with tempfile.TemporaryDirectory(prefix="devbake_", ignore_cleanup_errors=True) as td:
        env = isolated_env(Path(td) / "ud", {"BAKE_JOB": str(CACHE / "job.json").replace("\\", "/")})
        rc, log = run_hidden(["--path", str(ROOT), "--audio-driver", "Dummy", "--rendering-method", "forward_plus", "--rendering-driver", "vulkan",
                              "--windowed", "--resolution", "320x180", "--disable-vsync", "res://tools/bake/device_bake.tscn"], env, 600)
    keep = [ln for ln in log.splitlines() if ln.startswith("[BAKE]")]
    if rc != 0 or "[BAKE] DONE" not in log or "SCRIPT ERROR" in log:      # 함수가 중간에 멈춰도 그림은 나온다. 빠진 채로 모으지 않는다
        bad = [ln for ln in log.splitlines() if any(k in ln for k in ("SCRIPT ERROR", "Parse Error", "ERROR: ", "at: ", "error:", "[BAKE]"))]
        print("\n".join(bad[:50]) or log[-3000:])
        raise SystemExit(1)
    print("\n".join(keep if len(keep) < 14 else keep[:2] + [f"  ... {len(keep) - 3}조각"] + keep[-2:]))
    print(f"[shoot] {time.time() - t0:.1f}초")


# ── 현상 ──────────────────────────────────────────────────

def to_srgb(c: np.ndarray) -> np.ndarray:
    c = np.clip(c, 0.0, 1.0)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * np.power(np.maximum(c, 1e-8), 1 / 2.4) - 0.055)


def lum(c: np.ndarray) -> np.ndarray:
    return c @ np.array([0.2126, 0.7152, 0.0722], np.float32)


def develop(row: dict) -> dict:
    """찍은 날것을 그림 세 장으로 바꾼다."""
    name = row["name"]
    meta = json.loads((CACHE / f"{name}.json").read_text(encoding="utf-8"))
    w, h = meta["w"], meta["h"]
    raw = np.fromfile(CACHE / f"{name}.bin", dtype=np.float32).reshape(7, h, w, 4)
    own, way, emit, under, alb, nrm, mat = raw
    hits = alb[..., 3]
    shots = np.maximum(mat[..., 3], 1.0)
    some = hits > 0
    per = np.where(some, 1.0 / np.maximum(hits, 1.0), 0.0)[..., None]
    cover = hits / shots
    shade = under[..., 0] / shots                       # 바닥에 남긴 그늘
    alpha = np.clip(cover + shade, 0.0, 1.0)
    mine = np.where(alpha > 0, cover / np.maximum(alpha, 1e-6), 0.0)      # 이 점에서 물건이 차지하는 몫
    base = alb[..., :3] * per
    glow = emit[..., :3] * per
    ratio = lum(glow) / np.maximum(lum(base), 1e-4)
    lit = np.clip((ratio - 0.6) / 0.6, 0.0, 1.0)                          # 스스로 빛나는 자리
    safe = np.clip(ratio / 0.16, 0.0, 1.0) * (1.0 - lit)                  # 빛을 되쏘는 안전 칠
    power = np.max(glow, axis=-1)
    hue = glow / np.maximum(power, 1e-6)[..., None]
    # 빛나는 자리의 밝기. 게임은 0.6 배부터 3.4 배까지를 광택 칸으로 읽는다. 그보다 어두운 빛은 색을 어둡게 해서 담는다
    want = np.clip(power / float(row["opt"].get("peak", 1.0)), 0.0, 1.0) * 3.4
    hue = hue * np.minimum(want / 0.6, 1.0)[..., None]
    level = np.clip((want - 0.6) / 2.8, 0.0, 1.0)
    level = 0.5 - np.sin(np.arcsin(1.0 - 2.0 * level) / 3.0)              # smoothstep 을 거꾸로 푼다
    if row["coat"]:
        hue = hue * (1.0 - 0.5 * mat[..., 2] * per[..., 0])[..., None]    # 색을 입힐 자리는 반사율 0.5 의 회색을 기준으로 삼는다
    dark = float(row["opt"].get("dark", 1.0))                             # 코드가 등을 끄는 판에서는 유리의 바탕을 어둡게 담는다(BakedDevice.DIM)
    base = base * (1.0 - lit)[..., None] + hue * dark * lit[..., None]
    rough, metal = mat[..., 0] * per[..., 0], mat[..., 1] * per[..., 0]
    shine = np.clip(1.0 - rough, 0.0, 1.0)
    gloss = np.where(metal > 0.5, 0.62 + 0.24 * shine, np.where(shine > 0.86, 0.90, 0.10 + 0.46 * np.minimum(shine / 0.86, 1.0)))
    gloss = gloss * (1.0 - safe) + 0.0 * safe
    gloss = np.where(lit > 0.5, 0.952 + 0.048 * level, gloss)
    n = nrm[..., :3] * per
    n = np.where(some[..., None], n, np.array([0.0, 0.0, 1.0], np.float32))
    # 한 점짜리 자잘한 굴곡을 눌러 준다. 실제 크기에서는 지글거림으로만 보이고 파일은 두 배가 된다. 모서리와 볼트처럼 크게 꺾이는 곳은 남는다.
    n = cv2.bilateralFilter(n.astype(np.float32), 5, 0.22, 1.3)
    n = n / np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-6)
    ao = cv2.bilateralFilter((nrm[..., 3] * per[..., 0]).astype(np.float32), 5, 0.10, 1.4) * mine
    gloss = np.where((gloss > 0.09) & (gloss < 0.57), cv2.bilateralFilter(gloss.astype(np.float32), 5, 0.10, 1.4), gloss)
    three = cv2.bilateralFilter((way[..., :3] * per).astype(np.float32), 5, 0.16, 1.5) * mine[..., None]
    if row["own"]:
        light = lum(own[..., :3]) * per[..., 0]
        top = max(float(np.percentile(light[some], 99.6)), 1e-4) if some.any() else 1.0
        extra = np.sqrt(np.clip(light / top, 0.0, 1.0))
    else:
        top = 0.0
        extra = mat[..., 2] * per[..., 0] if row["coat"] else np.zeros_like(ao)
    a = np.dstack([to_srgb(base) * mine[..., None], alpha])
    b = np.dstack([n[..., :2] * 0.5 + 0.5, gloss, ao])
    c = np.dstack([three, extra])
    return {"a": a, "b": b, "c": c, "known": some, "scale": meta["scale"], "top": top, "dark": dark}


def bleed(img: np.ndarray, known: np.ndarray) -> np.ndarray:
    """빈 곳을 가장 가까운 값으로 채운다. 작게 줄이거나 압축할 때 가장자리에 검은 테가 끼지 않는다."""
    if known.all() or not known.any():
        return img
    _, lab = cv2.distanceTransformWithLabels((~known).astype(np.uint8), cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL)
    ys, xs = np.nonzero(known)
    table = np.zeros((lab.max() + 1, img.shape[2]), img.dtype)
    table[lab[ys, xs]] = img[ys, xs]
    return table[lab]


# ── 모으기 ────────────────────────────────────────────────

def place(blocks: list[tuple[str, int, int]], width: int) -> tuple[dict[str, tuple[int, int]], int]:
    """키 큰 것부터 왼쪽 위의 가장 낮은 자리에 놓는다(스카이라인)."""
    sky = [0] * width
    at = {}
    for name, w, h in sorted(blocks, key=lambda b: (-b[2], -b[1], b[0])):
        if w > width:
            return {}, 0
        x, y = min(((x, max(sky[x:x + w])) for x in range(0, width - w + 1, 4)), key=lambda q: (q[1], q[0]))
        sky[x:x + w] = [y + h] * w
        at[name] = (x, y)
    return at, max(sky)


def levels(x: np.ndarray, n: int) -> np.ndarray:
    return np.round(np.clip(x, 0.0, 1.0) * (n - 1)) / (n - 1)


def gloss_levels(g: np.ndarray) -> np.ndarray:
    """광택 칸을 굵게 끊는다. 이 칸은 값의 자리마다 뜻이 다르므로(develop 의 gloss) 뜻이 갈리는 끝값은 옮기지 않는다.
    0.93 위는 스스로 빛나는 자리의 밝기라서 끊지 않는다. 여기까지 끊으면 보석의 면과 화면의 글자가 한 밝기로 뭉개진다."""
    plain = 0.10 + np.round((g - 0.10) / 0.46 * 14) / 14 * 0.46
    metal = np.clip(0.62 + np.round((g - 0.62) / 0.24 * 8) / 8 * 0.24, 0.62, 0.86)
    out = np.where((g >= 0.09) & (g < 0.59), plain, g)
    out = np.where((g >= 0.59) & (g < 0.88), metal, out)
    return np.clip(out, 0.0, 1.0)


def webp(img: np.ndarray, quality: int) -> bytes:
    """quality 가 0 이면 값을 그대로 지킨다."""
    out = io.BytesIO()
    im = Image.fromarray((np.clip(img, 0.0, 1.0) * 255.0 + 0.5).astype(np.uint8))
    im.save(out, "WEBP", method=6, exact=True, **({"quality": quality} if quality else {"lossless": True, "quality": 100}))
    return out.getvalue()


def pack(page_only: str = "") -> None:
    pages: dict[str, dict] = {}
    for row in rows():
        if page_only and row["page"] != page_only:
            continue
        if not (CACHE / f"{row['name']}.bin").exists():
            raise SystemExit(f"{row['name']} 을 아직 찍지 않았다")
        pages.setdefault(row["page"], {})[row["name"]] = (row, develop(row))
    sizes, table, total = {}, [], 0
    for page, got in pages.items():
        blocks = [(n, (d["a"].shape[1] + 2 * PAD + 3) // 4 * 4, (d["a"].shape[0] + 2 * PAD + 3) // 4 * 4) for n, (_, d) in got.items()]
        best = None
        for width in (256, 512, 768, 1024, 1536, 2048):
            at, tall = place(blocks, width)
            if at and tall <= 2048 and (best is None or width * tall < best[0] * best[1] * 0.97):
                best = (width, tall, at)
        if best is None:
            raise SystemExit(f"{page} 판이 2048 을 넘는다. 조각을 다른 판으로 옮긴다")
        width, tall, at = best
        sheet = [np.zeros((tall, width, 4), np.float32) for _ in range(3)]
        known = np.zeros((tall, width), bool)
        solid = np.zeros((tall, width), bool)
        for n, (row, d) in got.items():
            x, y = at[n][0] + PAD, at[n][1] + PAD
            h, w = d["a"].shape[:2]
            for k, key in enumerate("abc"):
                sheet[k][y:y + h, x:x + w] = d[key]
            known[y:y + h, x:x + w] = d["a"][..., 3] > 0
            solid[y:y + h, x:x + w] = d["known"]
            box = row
            table.append((n, page, x, y, w, h, box["x"], box["y"], d["scale"], d["top"]))
        a, b, c = sheet
        # 비어 있는 곳은 가까운 값으로 메운다. 바탕색은 그늘까지, 나머지는 물건이 있는 곳까지가 아는 값이다.
        a[..., :3] = bleed(a[..., :3], known)
        b[..., :3] = bleed(b[..., :3], solid)
        c[..., :3] = bleed(c[..., :3], solid)
        b[..., 3] = bleed(b[..., 3:4], solid)[..., 0]
        # 눈에 보이지 않는 잔차를 버려 파일을 줄인다. 굴곡의 칸 수가 홀수라야 앞을 똑바로 보는 면(0.5)이 기울지 않는다.
        shade = cv2.GaussianBlur(b[..., 3], (0, 0), 0.8)
        b = np.dstack([levels(b[..., 0], 63), levels(b[..., 1], 63), gloss_levels(b[..., 2]), levels(shade, 24)])
        c[..., 3] = levels(c[..., 3], 24)
        got_ = {"a": webp(a, 90), "b": webp(b, 0), "c": webp(c, 76)}
        size = roomfile.bundle(page, {}, got_, "devices", True)
        total += size
        sizes[page] = (width, tall)
        print(f"[pack] {page} {width}x{tall}, 조각 {len(got)}, " + " + ".join(str(round(len(v) / 1024)) for v in got_.values()) + " KB")
    for old in (roomfile.BAKED / "devices").glob("*.room"):          # 이제 없는 판
        if old.stem not in sizes and not page_only:
            old.unlink()
    roomfile.write_table()
    write_table(sizes, table)
    print(f"[pack] 모두 {total / 1024 / 1024:.2f} MB")


def num(v: float) -> str:
    t = f"{v:.3f}".rstrip("0")
    return t + "0" if t.endswith(".") else t


def write_table(sizes: dict, table: list) -> None:
    """자리표를 적는다. 한 판만 모았으면 나머지 판의 줄은 지금 있는 표에서 그대로 옮긴다."""
    if TABLE.exists():
        old = TABLE.read_text(encoding="utf-8")
        kept = [(m[0], *json.loads("[" + m[1] + "]")) for m in re.findall(r'^\t"(\w+)": \[(.+)\],$', old, re.M)]
        order = re.findall(r'^\t"(\w+)": Vector2\((\d+)\.0, (\d+)\.0\),$', old, re.M)
        if len(sizes) < len(order):
            new = {p: [t for t in table if t[1] == p] for p in sizes}
            fresh = {p: v for p, v in sizes.items() if p not in [o[0] for o in order]}      # 처음 생긴 판
            sizes = {p: sizes.get(p, (int(w), int(h))) for p, w, h in order} | fresh
            table = [t for p in sizes for t in (new[p] if p in new else [k for k in kept if k[1] == p])]
    out = ["class_name BakedDevices", "",
           "# 구운 장치 그림의 자리표. tools/bake/devices.py 가 적으므로 손으로 고치지 않는다.",
           "# 조각마다 [판, 판에서의 x, y, 너비, 높이(점), 왼쪽 위의 자리 x, y(원점 기준, 게임 픽셀), 게임 픽셀 하나에 든 점 수, 제 등이 비추는 빛의 세기]", "",
           "const PAGES: Dictionary = {"]
    out += [f'\t"{p}": Vector2({w}.0, {h}.0),' for p, (w, h) in sizes.items()]
    out += ["}", "", "const PARTS: Dictionary = {"]
    for n, page, x, y, w, h, bx, by, dots, top in table:
        out.append(f'\t"{n}": ["{page}", {x}, {y}, {w}, {h}, {num(bx)}, {num(by)}, {num(dots)}, {num(top)}],')
    out += ["}", ""]
    text = "\n".join(out)
    if not TABLE.exists() or TABLE.read_text(encoding="utf-8") != text:
        TABLE.write_text(text, encoding="utf-8", newline="\n")


# ── 보기 ──────────────────────────────────────────────────

SUNS = {"L": (-0.48, -0.86, 0.20), "U": (0.0, -0.98, 0.18), "R": (0.48, -0.86, 0.20)}
SUN, SKY, LOW, FILL = np.array([1.72, 1.70, 1.62]) * 0.75, np.array([0.052, 0.062, 0.082]) * 1.6, np.array([0.018, 0.020, 0.026]) * 1.6, 0.018


def curve(x: np.ndarray) -> np.ndarray:
    return x * (2.51 * x + 0.03) / (x * (2.43 * x + 0.59) + 0.14)


def step(x: np.ndarray, lo: float, hi: float) -> np.ndarray:
    t = np.clip((x - lo) / (hi - lo), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def relight(d: dict, way: str = "L", tint=(0.36, 0.42, 0.48), zoom: float = 1.0, own=(1.0, 0.80, 0.54)) -> np.ndarray:
    """게임의 셰이더와 같은 셈으로 빛을 비춰 본다(assets/shaders/device_baked.gdshader 를 고치면 여기도 맞춘다)."""
    a, b, c = d["a"], d["b"], d["c"]
    base = np.power(np.clip(a[..., :3], 0, 1), 2.2)
    sun = np.array(SUNS[way], np.float32)
    sun /= np.linalg.norm(sun)
    n = np.dstack([b[..., :2] * 2 - 1, np.zeros(b.shape[:2], np.float32)])
    n[..., 2] = np.sqrt(np.clip(1 - (n[..., :2] ** 2).sum(-1), 0, 1))
    g, ao = b[..., 2], b[..., 3]
    safe = 1 - step(g, 0.02, 0.07)
    metal = step(g, 0.57, 0.62) * (1 - step(g, 0.865, 0.89))
    glow = step(g, 0.915, 0.945)
    shine = np.clip(np.where(g > 0.875, 0.93, (g - 0.10) * 1.87) * (1 - metal) + (g - 0.62) * 4.167 * metal, 0, 1)
    if d.get("coat"):
        m = c[..., 3:4]
        base = base * (1 - m) + base * 2.0 * np.power(np.array(tint, np.float32), 2.2) * m
    t = float(np.clip(sun[0] * 1.30, -1, 1))
    vis = c[..., 1] * (1 - abs(t)) + (c[..., 0] if t < 0 else c[..., 2]) * abs(t)
    nl = np.clip(n @ sun, 0, None)
    up = 0.5 - 0.5 * n[..., 1]
    up = up * up * (3 - 2 * up)
    body = base * (1 - 0.88 * metal)[..., None]
    out = body * ((nl * vis)[..., None] * SUN + (LOW * (1 - up)[..., None] + SKY * up[..., None] + FILL) * ao[..., None])
    f0 = 0.04 * (1 - metal)[..., None] + base * 1.1 * metal[..., None]
    half = sun + np.array([0, 0, 1.0])
    half /= np.linalg.norm(half)
    power = np.exp2(1.5 + 8.0 * shine)
    glint = np.power(np.clip(n @ half, 0, None), power) * (power + 6) * 0.045
    out = out + f0 * (glint * vis * ao * step(shine, 0.05, 0.3))[..., None] * SUN
    ry = -2 * n[..., 2] * n[..., 1]
    env = (LOW * (1 - step(ry, -0.35, 0.45))[..., None] + SKY * step(ry, -0.35, 0.45)[..., None]) * 0.8 + SUN * 0.5 * (step(ry, 0.55, 0.72) * (1 - step(ry, 0.86, 0.98)))[..., None]
    fr = f0 + (1 - f0) * (np.power(1 - n[..., 2], 5) * (0.2 + 0.8 * shine))[..., None]
    out = out + fr * env * (ao * step(shine, 0.3, 0.95))[..., None] * 2.6
    out = out + base * (safe * 0.17)[..., None]
    if d["top"] > 0:
        out = out + base * (c[..., 3] ** 2 * d["top"])[..., None] * np.power(np.array(own, np.float32), 2.2)
    out = out * (1 - glow)[..., None] + (base / d.get("dark", 1.0) * (0.6 + 2.8 * step(g, 0.952, 1.0))[..., None]) * glow[..., None]
    m = np.maximum(out.max(-1, keepdims=True), 1e-4)
    out = curve(out) * 0.78 + out / m * curve(m) * 0.22
    out = np.power(np.clip(out, 0, 1), 1 / 2.2)
    al = a[..., 3:4]
    img = out * al + np.array([0.105, 0.115, 0.13]) * (1 - al)
    img = (np.clip(img, 0, 1) * 255).astype(np.uint8)
    if zoom != 1.0:
        img = cv2.resize(img, None, fx=zoom, fy=zoom, interpolation=cv2.INTER_CUBIC if zoom > 1 else cv2.INTER_AREA)
    return img


def rows() -> list[dict]:
    return json.loads((CACHE / "sheet.json").read_text(encoding="utf-8"))


def wanted(name: str, only: list[str]) -> bool:
    return not only or any(name == o or (o.endswith("*") and name.startswith(o[:-1])) for o in only)


VAN = [(0.36, 0.42, 0.48), (0.40, 0.40, 0.37), (0.30, 0.38, 0.36), (0.44, 0.36, 0.30)]


def view(only: list[str], path: str, zoom: float, ways: str, width: int) -> None:
    shots = []
    i = 0
    for row in rows():
        if not wanted(row["name"], only) or not (CACHE / f"{row['name']}.bin").exists():
            continue
        d = develop(row)
        d["coat"] = row["coat"]
        for way in ways:
            shots.append((f"{row['name']} {way}" if len(ways) > 1 else row["name"], relight(d, way, VAN[i % 4], zoom * 2.0 / d["scale"])))
        i += 1
    x, y, tall, spots = 0, 0, 0, []
    for label, im in shots:
        if x + im.shape[1] > width and x > 0:
            x, y, tall = 0, y + tall + 6, 0
        spots.append((x, y, im, label))
        x += im.shape[1] + 6
        tall = max(tall, im.shape[0])
    wide = max(sx + im.shape[1] for sx, _, im, _ in spots)
    sheet = Image.new("RGB", (wide, y + tall), (27, 29, 33))
    d = ImageDraw.Draw(sheet)
    for x, y, im, label in spots:
        sheet.paste(Image.fromarray(im), (x, y))
        d.text((x + 4, y + 2), label, fill=(230, 200, 120))
    Path(path).parent.mkdir(parents=True, exist_ok=True)
    sheet.save(path)
    print(f"[view] {len(shots)}장 -> {path} {sheet.size}")


def rooms() -> int:
    CACHE.mkdir(parents=True, exist_ok=True)
    job = {"rooms": True, "glyphs": str(CACHE / "glyphs.png").replace("\\", "/"), "glyph_table": glyphs(CACHE / "glyphs.png")}
    (CACHE / "rooms.json").write_text(json.dumps(job), encoding="utf-8")
    with tempfile.TemporaryDirectory(prefix="devrooms_", ignore_cleanup_errors=True) as td:
        env = isolated_env(Path(td) / "ud", {"BAKE_JOB": str(CACHE / "rooms.json").replace("\\", "/"), "EOY_TEX": "1"})
        rc, log = run_headless(["--path", str(ROOT), "--audio-driver", "Dummy", "res://tools/bake/device_bake.tscn"], env, 300)
    rows = [ln[7:].split("\t") for ln in log.splitlines() if ln.startswith("[BAKE]") and "\t" in ln]
    bad = [ln for ln in log.splitlines() if any(k in ln for k in ("SCRIPT ERROR", "Parse Error", "FAIL"))]
    left: dict[str, list[str]] = {}
    for r in rows:
        print(f"{r[0]:<20} 함께 굽는 것: {r[1] or '없음'} (도형 {r[2]})")
        print(f"{'':<20} 필요한 벽: {r[3] or '없음'}")
        print(f"{'':<20} 게임이 그리는 것: {r[4] or '없음'}")
        for what in filter(None, r[5].split(", ")):
            left.setdefault(what, []).append(r[0])
    print("\n예전 그림이 남은 것" + (" 없음" if not left else ""))
    for what, where in sorted(left.items()):
        print(f"  {what:<20} {len(where):>2}개 방: {', '.join(where)}")
    if rc != 0 or bad or "[BAKE] DONE" not in log:
        print("\n".join(bad[:30]) or log[-2000:])
        return 1
    return 0


def parts_of(page: str) -> list[str]:
    """그 판에 드는 조각의 이름. 지금 있는 자리표에서 읽고, 처음 찍는 판이면 찍을 조각의 목록에서 읽는다."""
    got = re.findall(rf'^\t"(\w+)": \["{page}",', TABLE.read_text(encoding="utf-8"), re.M)
    if not got:
        got = [r["name"] for r in rows() if r["page"] == page]
    if not got:
        raise SystemExit(f"{page} 이라는 판이 없다")
    return got


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--only", default="", help="쉼표로 이은 조각 이름. 끝에 * 를 붙이면 그 이름으로 시작하는 것 모두")
    ap.add_argument("--draft", action="store_true", help="거칠게 찍는다. 모양을 고치는 동안 쓴다")
    ap.add_argument("--pack", action="store_true", help="찍지 않고 모으기만 한다")
    ap.add_argument("--no-pack", action="store_true", help="찍기만 한다")
    ap.add_argument("--page", default="", help="이 판에 드는 조각만 찍고 그 판만 다시 모은다")
    ap.add_argument("--view", default="", help="찍은 조각을 늘어놓은 그림을 만든다(찍지도 모으지도 않는다)")
    ap.add_argument("--rooms", action="store_true", help="방마다 무엇을 함께 굽고 무엇을 게임이 그리는지, 예전 그림이 남았는지 적는다")
    ap.add_argument("--zoom", type=float, default=2.0)
    ap.add_argument("--ways", default="L", help="빛이 오는 쪽. L, U, R 을 이어 쓴다")
    ap.add_argument("--width", type=int, default=1800)
    a = ap.parse_args()
    only = [s for s in a.only.split(",") if s]
    if a.view:
        view(only, a.view, a.zoom, a.ways, a.width)
        return 0
    if a.rooms:
        return rooms()
    if a.page and not only:
        only = parts_of(a.page)
    if not a.pack:
        shoot(only, a.draft)
    if not a.no_pack:
        pack(a.page)
    return 0


if __name__ == "__main__":
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
