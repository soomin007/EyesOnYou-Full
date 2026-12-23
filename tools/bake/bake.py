"""방 하나를 3D 로 짓고 빛을 추적해 구워, 게임이 쓰는 층 그림으로 싼다.

    python tools/bake/bake.py shoot <방> [--only 층,층] [--res 0.5] [--spp 0.5] [--crop x,y,w,h] [--raw 폴더] [--noisy]
    python tools/bake/bake.py view  <방> <그림.jpg> [--cam x,y] [--zoom 1] [--raw 폴더]      게임을 띄우지 않고 층을 포개 본다
    python tools/bake/bake.py pack  <방> [--raw 폴더]                                       assets/baked/<방>/ 에 WebP 로 싼다

방의 생김새는 tools/bake/rooms/<방>.gd 가 적는다. 굽는 일은 Godot 의 계산 셰이더(tools/bake/gl)가 하고, 창은 숨은 데스크톱에만 생긴다.
날것(반 정밀도 실수)은 저장소 밖에 둔다. 폴더는 --raw 나 환경 변수 BAKE_RAW 로 정하고, 없으면 임시 폴더의 eoy_bake 다.

순서는 이렇다. 층마다 화소에서 광선을 쏘아 등에서 곧장 온 빛, 튕겨 온 빛, 번들거림, 안개를 따로 모은다. 바탕색을 곱하기 전에 잡음을 걷고
합친 다음, 카메라의 톤 곡선을 입혀 화면 색으로 바꾼다. 어두운 색이 뭉개지지 않게 제곱근으로 펴서 저장하고 게임 셰이더가 되돌린다.
"""

import argparse
import json
import os
import sys
import tempfile
import time
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
from hidden_desktop import ROOT, isolated_env, run_hidden  # noqa: E402

BAKE_ARGS = ["--path", str(ROOT), "--audio-driver", "Dummy", "--rendering-method", "forward_plus", "--rendering-driver", "vulkan",
             "--windowed", "--resolution", "320x180", "res://tools/bake/bake.tscn"]


def raw_dir(a: argparse.Namespace) -> Path:
    base = Path(a.raw or os.environ.get("BAKE_RAW") or Path(tempfile.gettempdir()) / "eoy_bake")
    d = base / a.room
    d.mkdir(parents=True, exist_ok=True)
    return d


# ── 글자판. 벽에 칠하는 숫자와 표지는 스텐실이라 글자마다 이음새가 끊겨 있다 ─────────

def glyph_sheet(words: dict, path: Path) -> dict:
    sheet = Image.new("L", (1024, 512), 0)
    d = ImageDraw.Draw(sheet)
    x, y, row = 8, 8, 0
    table = {}
    for key, (word, px, stencil) in words.items():
        font = ImageFont.truetype(str(ROOT / "assets/fonts/Pretendard-Regular.otf"), px)
        l, t, r, b = d.textbbox((0, 0), word, font=font, stroke_width=max(1, px // 14))
        w, h = r - l, b - t
        if x + w + 8 > 1024:
            x, y, row = 8, y + row + 12, 0
        d.text((x - l, y - t), word, fill=255, font=font, stroke_width=max(1, px // 14))
        if stencil:
            bar = max(2, px // 12)
            d.rectangle((x - 2, y + h * 0.5 - bar / 2, x + w + 2, y + h * 0.5 + bar / 2), fill=0)
        table[key] = [x, y, w, h]
        x += w + 14
        row = max(row, h)
    a = cv2.GaussianBlur(np.asarray(sheet), (0, 0), 0.9)
    Image.fromarray(a).save(path)
    return table


def cmd_shoot(a: argparse.Namespace) -> int:
    d = raw_dir(a)
    words = {"1": ("1", 150, True), "2": ("2", 150, True)}
    extra = HERE / "rooms" / f"{a.room}.words.json"
    if extra.exists():
        words.update({k: tuple(v) for k, v in json.loads(extra.read_text(encoding="utf-8")).items()})
    table = glyph_sheet(words, d / "glyphs.png")
    job = {"room": a.room, "only": [s for s in (a.only or "").split(",") if s], "res": a.res, "spp": a.spp, "clean": not a.noisy,
           "crop": [float(v) for v in a.crop.split(",")] if a.crop else [], "out": str(d).replace("\\", "/"),
           "glyphs": str(d / "glyphs.png").replace("\\", "/"), "glyph_table": table}
    (d / "job.json").write_text(json.dumps(job), encoding="utf-8")
    t0 = time.time()
    with tempfile.TemporaryDirectory(prefix="bake_", ignore_cleanup_errors=True) as td:
        env = isolated_env(Path(td), {"BAKE_JOB": str(d / "job.json").replace("\\", "/")})
        rc, log = run_hidden(BAKE_ARGS, env, a.timeout)
    # 게임의 자동 로드가 이 렌더러에서 내는 파이프라인 경고는 굽기와 상관없다.
    keep = [ln for ln in log.splitlines() if ln.startswith("[BAKE]")]
    if rc != 0 or "[BAKE] DONE" not in log:
        bad = [ln for ln in log.splitlines() if any(k in ln for k in ("SCRIPT ERROR", "Parse Error", "ERROR: ", "at: ", "error:", "[BAKE]"))]
        print("\n".join(bad[:60]) or log[-3000:])
        return 1
    print("\n".join(keep))
    print(f"[bake] {time.time() - t0:.1f}초 -> {d}")
    return 0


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
    lift = float(look.get("lift", 0.0))                           # 가장 어두운 곳도 새카맣게 죽지 않게 조금 띄운다
    return np.clip(s * (1.0 - lift) + lift * np.array([0.9, 1.0, 1.15], np.float32), 0.0, 1.0)


def halo(c: np.ndarray, scale: float, look: dict) -> np.ndarray:
    """눈부심. 아주 밝은 자리의 빛이 렌즈에서 번진 만큼을 돌려준다."""
    top = float(look.get("halo_top", 6.0))
    cut = float(look.get("halo_from", 0.9))
    l = (c @ LUM)[..., None]
    hot = c * (np.maximum(np.minimum(l, top) - cut, 0.0) / np.maximum(l, 1e-6))
    if float(hot.max()) <= 0.0:
        return np.zeros_like(c)
    k = 0.25                                                       # 넓게 번지는 것이라 작게 줄여 셈한다
    small = cv2.resize(hot, None, fx=k, fy=k, interpolation=cv2.INTER_AREA)
    out = np.zeros_like(small)
    for r, w in ((5.0, 0.50), (16.0, 0.32), (52.0, 0.18)):
        out += cv2.GaussianBlur(small, (0, 0), max(0.6, r * scale * k)) * w
    return np.maximum(cv2.resize(out, (c.shape[1], c.shape[0]), interpolation=cv2.INTER_LINEAR), 0.0) * float(look.get("halo", 0.0))


def mist(c: np.ndarray, meta: dict, m: dict) -> np.ndarray:
    """인물이 다니는 높이의 먼 풍경을 안개로 덮는다. 아래로 갈수록 무늬가 흐려지고 조금 어두워져 인물과 탄이 또렷이 떨어져 보인다."""
    y = meta["y"] + (np.arange(c.shape[0], dtype=np.float32) + 0.5) / float(meta["scale"])
    t = np.clip((y - m["from"]) / (m["to"] - m["from"]), 0.0, 1.0)
    t = (t * t * (3.0 - 2.0 * t))[:, None, None]
    small = cv2.resize(c, None, fx=0.25, fy=0.25, interpolation=cv2.INTER_AREA)
    soft = cv2.GaussianBlur(small, (0, 0), float(m["blur"]) * float(meta["scale"]) * 0.25, borderType=cv2.BORDER_REPLICATE)
    soft = cv2.resize(soft, (c.shape[1], c.shape[0]), interpolation=cv2.INTER_LINEAR)
    k = t * float(m["amount"])
    return (c * (1.0 - k) + soft * k) * (1.0 - t * float(m["dim"]))


def look_of(room: str) -> dict:
    p = HERE / "rooms" / f"{room}.look.json"
    return json.loads(p.read_text(encoding="utf-8")) if p.exists() else {}


def develop(d: Path, room: str, only: list[str] | None = None) -> dict:
    """날것을 읽어 화면 색으로 현상한다. {층: (색과 투명도(미리 곱한 것), 자리)}. 투명한 층에서 밖으로 번진 눈부심은 빛줄기 층에 옮겨 담는다."""
    look = look_of(room)
    plan = json.loads((d / "plan.json").read_text(encoding="utf-8"))
    names = [e["name"] for e in plan["layers"] if (d / f"{e['name']}_color.bin").exists() and (not only or e["name"] in only)]
    out, spill, beam = {}, None, None
    if "beam" in names:
        bm = json.loads((d / "beam.json").read_text(encoding="utf-8"))
        spill = np.zeros((int(bm["h"]), int(bm["w"]), 3), np.float32)
    for name in names:
        meta = json.loads((d / f"{name}.json").read_text(encoding="utf-8"))
        raw = read(d, name, "color")
        own = {**look, **look.get("layers", {}).get(name, {})}
        al = np.clip(raw[..., 3:4], 0.0, 1.0)
        if meta.get("beam"):
            beam = (raw[..., :3] * float(own.get("gain", 1.0)), al, own, meta)
            continue
        c = raw[..., :3]
        if not meta.get("sprite") and float(own.get("halo", 0.0)) > 0.0:
            glow = halo(c * al, float(meta["scale"]), own)
            c = c + glow
            if spill is not None and name in ("fix", "yard", "pier"):
                bs, ls = float(bm["scale"]), float(meta["scale"])
                m = np.float32([[bs / ls, 0, (meta["x"] - bm["x"]) * bs], [0, bs / ls, (meta["y"] - bm["y"]) * bs]])
                away = cv2.warpAffine(cv2.blur(glow * (1.0 - al), (max(1, int(ls / bs)),) * 2), m, (spill.shape[1], spill.shape[0]), flags=cv2.INTER_LINEAR)
                spill += away
        if own.get("mist"):
            c = mist(c, meta, own["mist"])
        s = tone(c, own)
        if float(own.get("sharp", 0.0)) > 0.0:                    # 큰 화면으로 늘려도 흐릿하지 않게 잔 결을 조금 세운다
            k = float(own["sharp"])
            s = np.clip(s + np.clip(s - cv2.GaussianBlur(s, (0, 0), 0.9), -0.06, 0.06) * k, 0.0, 1.0)
        out[name] = (np.concatenate([s * al, al], -1), meta)
    if beam is not None:
        c, al, own, meta = beam
        flat = {**own, "lift": 0.0}
        out["beam"] = (np.concatenate([tone(c + spill, flat), np.zeros_like(al)], -1), meta)   # 더하기로 얹는다
    return out


def compose(done: dict, plan: dict, cam: tuple[float, float], size: tuple[int, int], z: float) -> np.ndarray:
    """카메라 자리에서 보이는 대로 층을 포갠다. 게임 셰이더(assets/shaders/baked.gdshader)가 하는 일과 같다."""
    W, H = int(size[0] * z), int(size[1] * z)
    img = np.zeros((H, W, 3), np.float32)
    wx = cam[0] - size[0] / 2 + (np.arange(W, dtype=np.float32) + 0.5) / z
    wy = cam[1] - size[1] / 2 + (np.arange(H, dtype=np.float32) + 0.5) / z
    dx, dy = cam[0] - plan["anchor"][0], cam[1] - plan["anchor"][1]
    for e in plan["layers"]:
        if e["name"] not in done:
            continue
        rgba, meta = done[e["name"]]
        sc = float(meta["scale"])
        if sc > z * 1.01:                                        # 줄여 볼 때 자글거리지 않게 먼저 줄인다
            k = z / sc
            rgba = cv2.resize(rgba, None, fx=k, fy=k, interpolation=cv2.INTER_AREA)
            sc = z
        if meta["ground"] > 0:
            reach = meta["ground"] - plan["eye_y"]
            ly = (wy - dy * meta["ground"] / reach) / (1.0 - dy / reach)
            par = np.maximum((meta["ground"] - ly) / reach, 0.0)
        else:
            par = np.full(H, float(meta["par"]), np.float32)
            ly = wy - dy * par
        my = np.repeat(((ly - meta["y"]) * sc - 0.5)[:, None], W, 1).astype(np.float32)
        mx = ((wx[None, :] - dx * par[:, None] - meta["x"]) * sc - 0.5).astype(np.float32)
        got = cv2.remap(rgba, mx, my, cv2.INTER_LINEAR, borderMode=cv2.BORDER_CONSTANT)
        if meta.get("beam"):
            img = img + got[..., :3] * (1.0 - img)               # 화면(screen) 섞기
        else:
            img = img * (1.0 - got[..., 3:4]) + got[..., :3]
    return img


def cmd_view(a: argparse.Namespace) -> int:
    d = raw_dir(a)
    vw, vh = (int(v) for v in a.size.split("x"))
    done = develop(d, a.room, [s for s in (a.only or "").split(",") if s])
    plan = json.loads((d / "plan.json").read_text(encoding="utf-8"))
    rows = []
    for c in a.cam.split(";"):
        cx, cy = (float(v) for v in c.split(","))
        rows.append(compose(done, plan, (cx, cy), (vw, vh), a.zoom))
    n = max(1, a.cols)
    while len(rows) % n:
        rows.append(np.zeros_like(rows[0]))
    img = np.concatenate([np.concatenate(rows[i:i + n], 1) for i in range(0, len(rows), n)], 0)
    out = (np.clip(img, 0, 1) * 255 + 0.5).astype(np.uint8)
    p = Path(a.path)
    p.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray(out).save(p, quality=93)
    print(f"[view] {p}")
    return 0


# ── 싸기. 층을 1024 칸으로 자르고 빈 칸과 빈 가장자리를 버린다 ───────────────
# 굴곡 그림(_n)은 폭발이 번쩍일 때만 읽는 것이라 가로세로 반 크기로 줄인다.

TILE = 1024
IMPORT = """[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="res://{res}"

[params]

compress/mode=1
compress/high_quality=false
compress/lossy_quality={quality}
compress/hdr_compression=1
compress/normal_map=0
compress/channel_pack=0
mipmaps/generate=false
mipmaps/limit=-1
roughness/mode=0
roughness/src_normal=""
process/channel_remap/red=0
process/channel_remap/green=1
process/channel_remap/blue=2
process/channel_remap/alpha=3
process/fix_alpha_border=false
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=0
"""
NEAR, FAR = 40.0, 300.0        # 깊이를 한 칸(0~255)에 담는 범위. 게임 셰이더의 값과 같아야 한다


def _save(img: np.ndarray, path: Path, quality: int) -> int:
    a = (np.clip(img, 0.0, 1.0) * 255.0 + 0.5).astype(np.uint8)
    Image.fromarray(a).save(path, "WEBP", quality=quality, method=6, exact=True)
    imp = path.with_name(path.name + ".import")
    if not imp.exists():                                          # 있으면 엔진이 적어 둔 번호를 살린다
        imp.write_text(IMPORT.format(res=path.relative_to(ROOT).as_posix(), quality=0.9), encoding="utf-8", newline="\n")
    return path.stat().st_size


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


def cmd_pack(a: argparse.Namespace) -> int:
    d = raw_dir(a)
    done = develop(d, a.room)
    plan = json.loads((d / "plan.json").read_text(encoding="utf-8"))
    out = ROOT / "assets/baked" / a.room
    out.mkdir(parents=True, exist_ok=True)
    made, tiles, total, pixels = set(), [], 0, 0
    for e in plan["layers"]:
        name = e["name"]
        if name not in done:
            continue
        rgba, meta = done[name]
        h, w = rgba.shape[:2]
        beam = bool(meta.get("beam"))
        body = None
        if not beam:
            base, shape = read(d, name, "base"), read(d, name, "shape")
            lum = base[..., :3] @ LUM
            body = np.stack([shape[..., 0] * 0.5 + 0.5, shape[..., 1] * 0.5 + 0.5, np.sqrt(np.clip(lum, 0.0, 1.0)),
                             np.clip((shape[..., 3] + FAR) / (NEAR + FAR), 0.03, 1.0)], -1)
            if float(rgba[..., 3].min()) < 0.996:
                body = bleed(body, rgba[..., 3])
                body[..., 3] = np.maximum(body[..., 3], 0.03)
        for ty in range(0, h, TILE):
            for tx in range(0, w, TILE):
                part = rgba[ty:ty + TILE, tx:tx + TILE]
                seen = part.max(-1) > 0.004
                if not seen.any():
                    continue
                ys, xs = np.where(seen.any(1))[0], np.where(seen.any(0))[0]
                y0, y1 = max(0, ys[0] - 2), min(part.shape[0], ys[-1] + 3)
                x0, x1 = max(0, xs[0] - 2), min(part.shape[1], xs[-1] + 3)
                tag = f"{name}_{len([t for t in tiles if t['layer'] == name])}"
                cut = part[y0:y1, x0:x1]
                solid = float(cut[..., 3].min()) > 0.996
                al = cut[..., 3]
                rgb = cut[..., :3] if beam or solid else bleed(cut[..., :3] / np.maximum(al, 0.02)[..., None], al)
                img = np.concatenate([np.sqrt(np.clip(rgb, 0.0, 1.0)), al[..., None]], -1)   # 게임 셰이더가 제곱해서 되돌린다
                size = _save(img[..., :3] if beam or solid else img, out / f"{tag}.webp", 88)
                made.add(f"{tag}.webp")
                if body is not None:
                    half = cv2.resize(body[ty:ty + TILE, tx:tx + TILE][y0:y1, x0:x1], (max(1, (x1 - x0) // 2), max(1, (y1 - y0) // 2)), interpolation=cv2.INTER_AREA)
                    size += _save(half, out / f"{tag}_n.webp", 86)
                    made.add(f"{tag}_n.webp")
                    pixels += half.shape[0] * half.shape[1]
                total += size
                pixels += (y1 - y0) * (x1 - x0)
                sc = float(meta["scale"])
                tiles.append({"layer": name, "tex": tag, "x": round(meta["x"] + (tx + x0) / sc, 3), "y": round(meta["y"] + (ty + y0) / sc, 3),
                              "w": round((x1 - x0) / sc, 3), "h": round((y1 - y0) / sc, 3), "par": round(float(meta["par"]), 6),
                              "beam": beam, "ground": bool(meta["ground"]), "sprite": bool(meta.get("sprite")), "at": meta.get("at", [0, 0])})
    for f in out.glob("*.webp*"):                                 # 예전 조각은 치운다
        if f.name.removesuffix(".import") not in made:
            f.unlink()
    keep = {"anchor": plan["anchor"], "eye_y": plan["eye_y"], "ground": plan["ground"], "rig": plan.get("rig", {}), "tiles": tiles}
    (out / "plan.json").write_text(json.dumps(keep, ensure_ascii=False, indent=1), encoding="utf-8", newline="\n")
    print(f"[pack] 조각 {len(tiles)}개, 파일 {total / 1e6:.2f} MB, 화소 {pixels / 1e6:.1f} M(그래픽 메모리 {pixels * 4 / 1e6:.0f} MB) -> {out}")
    return 0


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sp = ap.add_subparsers(dest="cmd", required=True)
    s = sp.add_parser("shoot")
    s.add_argument("room")
    s.add_argument("--only", help="구울 층")
    s.add_argument("--res", type=float, default=1.0, help="해상도 배수. 미리 볼 때 0.5")
    s.add_argument("--spp", type=float, default=1.0, help="표본 수 배수")
    s.add_argument("--crop", help="층 좌표의 네모 x,y,w,h")
    s.add_argument("--noisy", action="store_true", help="잡음을 걷지 않는다")
    s.add_argument("--raw")
    s.add_argument("--timeout", type=int, default=300)
    s.set_defaults(fn=cmd_shoot)
    v = sp.add_parser("view")
    v.add_argument("room")
    v.add_argument("path")
    v.add_argument("--cam", default="640,440", help="카메라 가운데 x,y. 세미콜론으로 여러 자리")
    v.add_argument("--cols", type=int, default=1)
    v.add_argument("--size", default="1280x720")
    v.add_argument("--zoom", type=float, default=1.0)
    v.add_argument("--only")
    v.add_argument("--raw")
    v.set_defaults(fn=cmd_view)
    k = sp.add_parser("pack")
    k.add_argument("room")
    k.add_argument("--raw")
    k.set_defaults(fn=cmd_pack)
    a = ap.parse_args()
    return a.fn(a)


if __name__ == "__main__":
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
