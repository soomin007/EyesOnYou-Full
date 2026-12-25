#!/usr/bin/env python3
"""최종 보스의 새 몸(가면을 쓴 인형사)을 거친 판으로 빚어 견주어 본다.

    python tools/bake/puppet.py rough [--keep] [--only head0,hand0] [--res 0.5] [--spp 0.5]     날것은 BAKE_RAW/puppet 에

머리의 생김새 다섯과 손 모양 둘이 있다. 방향이 정해질 때까지 멈춰 둔 일이고, 게임이 쓰는 그림은 아직 만들지 않는다.
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

import cv2
import numpy as np

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import acts  # noqa: E402
import bake  # noqa: E402
import puppet_form as form  # noqa: E402
import title  # noqa: E402
from acts import Raw  # noqa: E402
from title import EYE, EYE2, LAMP, SKY  # noqa: E402

UNIT = 10.0 / 3.0
ARGS = title.ARGS[:-1] + ["res://tools/bake/puppet_bake.tscn"]
CLAY = np.array([0.565, 0.548, 0.530], np.float32)          # 오래된 세라믹. 요원의 흰 옷보다 어둡다


def coat(rgb, rough):
    """색(선형)과 거친 정도를 격자의 네 바이트로"""
    c = np.clip(rgb, 0.0, 1.0) ** (1.0 / 2.2) * 255.0
    return np.concatenate([c, np.broadcast_to(np.asarray(rough, np.float32)[..., None] if np.ndim(rough) else np.full(c.shape[:-1] + (1,), rough, np.float32), c.shape[:-1] + (1,)) * 255.0], -1).astype(np.uint8)


def paint_mask(p, k):
    c = np.broadcast_to(CLAY, p.shape)
    return coat(c, 0.24)


def paint_hand(p, k):
    c = np.where((k == 0)[:, None], CLAY, np.where((k == 1)[:, None], np.array([0.09, 0.088, 0.10], np.float32), np.array([0.30, 0.23, 0.13], np.float32)))
    return coat(c, np.where(k == 0, 0.24, 0.42))


def molds(want: dict, out: Path) -> None:
    """거푸집들을 z 로 쌓아 한 격자에 담는다. want 는 이름 → (거리 함수, 칠, lo, hi, 칸의 크기)"""
    got, cells = [], {}
    for name, (f, paint, lo, hi, vox) in want.items():
        near, look = form.cast(f, paint, np.array(lo, float), np.array(hi, float), vox)
        got.append((name, near, look, lo, vox))
        print(f"[puppet] {name}: {near.shape[::-1]} 칸")
    w = max(n.shape[2] for _, n, *_ in got)
    h = max(n.shape[1] for _, n, *_ in got)
    d = sum(n.shape[0] for _, n, *_ in got)
    near = np.full((d, h, w), 60.0, np.float16)
    look = np.full((d, h, w, 4), 128, np.uint8)
    z = 0
    for name, n, l, lo, vox in got:
        near[z:z + n.shape[0], :n.shape[1], :n.shape[2]] = n
        look[z:z + n.shape[0], :n.shape[1], :n.shape[2]] = l
        half = [n.shape[2] / 2, n.shape[1] / 2, n.shape[0] / 2]
        cells[name] = {"at": [half[0], half[1], z + half[2]], "half": half, "vox": vox, "mid": [lo[i] + half[i] * vox for i in range(3)]}
        z += n.shape[0]
    near.tofile(out / "molds_near.bin")
    look.tofile(out / "molds_look.bin")
    (out / "molds.json").write_text(json.dumps({"size": [w, h, d], "cells": cells}), encoding="utf-8")


def cmd_rough(a: argparse.Namespace) -> int:
    out = acts.raw_dir("puppet")
    if not a.keep:
        m, small = form.Mask(), form.Mask()
        k = 0.70

        def half(p):
            d = small.far(p)
            edge = 5.0 * np.sin(p[..., 1] * 0.21) + 3.0 * np.sin(p[..., 1] * 0.47 + 1.0) + 4.0
            return np.maximum(d, p[..., 0] - edge)
        molds({
            "mask": (lambda p: (m.far(p), 0), paint_mask, (-62, -84, -24), (62, 84, 52), 0.42),
            "small": (lambda p: (small.far(p / k) * k, 0), paint_mask, (-44, -60, -18), (44, 60, 38), 0.36),
            "half": (lambda p: (half(p), 0), paint_mask, (-62, -84, -24), (24, 84, 52), 0.42),
            "hand0": (form.hand(form.POSES["pull"]), paint_hand, (-70, -70, -70), (80, 110, 110), 0.42),
            "hand1": (form.hand(form.POSES["open"]), paint_hand, (-90, -140, -50), (90, 30, 80), 0.42),
        }, out)
    put = {"page": 19, "phase": -1}
    see = ["back", "cloth", "face", "dark"]
    shots = [{"name": f"head{i}", "eye": (0.0, 45.0 * UNIT), "box": [-185 * UNIT, -210 * UNIT, 370 * UNIT, 480 * UNIT], "scale": 2.0 / UNIT, "spp": 48, "near": 1240.0, "far": 6000.0,
              "see": see, "lights": LAMP | SKY | EYE, "set": {**put, "what": 0, "form_": i}, "clean": [[0, 1], [1, 4], [2, 2], [3, 5]]} for i in range(5)]
    shots += [{"name": f"hand{i}", "eye": (0.0, 0.0), "box": [-95 * UNIT, -145 * UNIT, 190 * UNIT, 260 * UNIT], "scale": 2.0 / UNIT, "spp": 64, "near": 1240.0, "far": 6000.0,
               "see": ["hand"], "lights": LAMP | SKY, "set": {**put, "what": 1, "cell": i}, "clean": [[0, 1], [1, 4], [2, 2], [3, 5]]} for i in range(2)]
    return acts.shoot(out, "res://tools/bake/PuppetScene.gd", shots, a, ARGS)


LOOK = {"exposure": 1.9, "lift": 0.0, "halo": 0.0}


def pic(name: str) -> tuple[np.ndarray, np.ndarray, Raw]:
    r = Raw("puppet", name)
    return bake.tone(r.c, LOOK), r.al[..., 0], r


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sp = ap.add_subparsers(dest="cmd", required=True)
    r = sp.add_parser("rough")
    r.add_argument("--keep", action="store_true")
    r.add_argument("--only", default="")
    r.add_argument("--res", type=float, default=1.0)
    r.add_argument("--spp", type=float, default=1.0)
    r.add_argument("--timeout", type=int, default=900)
    r.set_defaults(fn=cmd_rough)
    a = ap.parse_args()
    return a.fn(a)


if __name__ == "__main__":
    sys.exit(main())
