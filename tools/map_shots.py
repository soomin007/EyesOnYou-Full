"""전 맵 촬영을 나눠 돌리고, 두 폴더를 픽셀 단위로 비교하고, 한눈에 보는 묶음 그림을 만든다.

    python tools/map_shots.py run   <출력 폴더> [--only route_a,route_b:1] [--scene ui] [--shards 5] [--act 4] [--no-hud] [--no-actors]
    python tools/map_shots.py diff  <이전 폴더> <이후 폴더> [--out <비교 그림 폴더>] [--tol 0]
    python tools/map_shots.py sheet <폴더> <묶음 그림 경로> [--cols 3] [--width 640] [--match 문자열]
    python tools/map_shots.py trace <출력 폴더> [--only route_a] [--shards 8] [--frames 900]
    python tools/map_shots.py tracediff <이전 폴더> <이후 폴더>

run 은 인스턴스마다 APPDATA 를 따로 줘서 실제 세이브(user://)를 건드리지 않는다.
기준과 비교하려면 나누는 수(--shards)와 대상(--only)을 기준과 똑같이 둔다. 셰이더 TIME 과 대사 변주가 같은
프로세스에서 앞서 찍은 화면 수를 타기 때문에, 수가 다르면 코어 맵 몇 장이 0.1% 안팎으로 달라진다.
diff 와 tracediff 는 다른 파일이 하나라도 있으면 종료 코드 1 이다. 코드를 옮기기만 한 리팩토링이면 0 이어야 한다.
trace 는 봇이 전 맵을 플레이하는 동안의 요원, 적, 탄 상태를 적는다(tools/SimTrace.gd · 헤드리스).
"""

import argparse
import os
import subprocess
import sys
import tempfile
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GODOT = os.environ.get("GODOT", r"C:\Users\soomi\Godot\Godot_v4.6.1-stable_win64_console.exe")
# 같은 코드로 두 번 찍어도 실시간을 타서 조금 흔들리는 화면(2026-12-22 실측). 이 비율(%)까지는 같은 것으로 본다.
VOLATILE = {"route_core_recovery": 0.2, "boss_sentinel": 2.5}


def _shard(i: int, n: int, args: argparse.Namespace, out: Path, tmp: Path) -> tuple[int, str]:
    env = dict(os.environ)
    ud = tmp / f"ud{i}"
    ud.mkdir(parents=True, exist_ok=True)
    env["APPDATA"] = str(ud)
    env["SHOT_OUT"] = str(out).replace("\\", "/")
    env["SHOT_SHARD"] = f"{i}/{n}"
    env["SHOT_ONLY"] = args.only or ""
    env["SHOT_FRAMES"] = str(args.frames)
    env["SHOT_HUD"] = "0" if args.no_hud else "1"
    env["SHOT_ACTORS"] = "0" if args.no_actors else "1"
    env["SHOT_ACT"] = str(args.act) if args.act else ""
    cmd = [
        GODOT, "--path", str(ROOT), "--audio-driver", "Dummy", "--windowed",
        "--resolution", "1280x720", "--position", "-4000,-4000",
        "--fixed-fps", "60", "--disable-vsync", f"tools/{args.scene}_shots.tscn",
    ]
    p = subprocess.run(cmd, env=env, capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=args.timeout)
    return p.returncode, p.stdout + p.stderr


def cmd_run(args: argparse.Namespace) -> int:
    out = Path(args.out).resolve()
    out.mkdir(parents=True, exist_ok=True)
    t0 = time.time()
    bad = 0
    with tempfile.TemporaryDirectory(prefix="mapshots_", ignore_cleanup_errors=True) as td:
        with ThreadPoolExecutor(max_workers=args.shards) as ex:
            futs = [ex.submit(_shard, i, args.shards, args, out, Path(td)) for i in range(args.shards)]
            for i, f in enumerate(futs):
                rc, log = f.result()
                errs = [ln for ln in log.splitlines() if "SCRIPT ERROR" in ln or "Parse Error" in ln or "[SHOTS] FAIL" in ln]
                if rc != 0 or errs or "[SHOTS] DONE" not in log:
                    bad += 1
                    print(f"[shots] shard {i} rc={rc}")
                    print("\n".join(errs[:12]) or log[-1500:])
    n = len(list(out.glob("*.png")))
    print(f"[shots] saved={n} bad_shards={bad} {time.time() - t0:.0f}s -> {out}")
    return 1 if bad else 0


def _trace_shard(i: int, n: int, args: argparse.Namespace, out: Path, tmp: Path) -> tuple[int, str]:
    env = dict(os.environ)
    ud = tmp / f"ud{i}"
    ud.mkdir(parents=True, exist_ok=True)
    env["APPDATA"] = str(ud)
    env["TRACE_OUT"] = str(out).replace("\\", "/")
    env["TRACE_SHARD"] = f"{i}/{n}"
    env["TRACE_ONLY"] = args.only or ""
    env["TRACE_FRAMES"] = str(args.frames)
    cmd = [GODOT, "--headless", "--path", str(ROOT), "--audio-driver", "Dummy", "--fixed-fps", "60", "tools/sim_trace.tscn"]
    p = subprocess.run(cmd, env=env, capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=args.timeout)
    return p.returncode, p.stdout + p.stderr


def cmd_trace(args: argparse.Namespace) -> int:
    out = Path(args.out).resolve()
    out.mkdir(parents=True, exist_ok=True)
    t0 = time.time()
    bad = 0
    with tempfile.TemporaryDirectory(prefix="simtrace_", ignore_cleanup_errors=True) as td:
        with ThreadPoolExecutor(max_workers=args.shards) as ex:
            futs = [ex.submit(_trace_shard, i, args.shards, args, out, Path(td)) for i in range(args.shards)]
            for i, f in enumerate(futs):
                rc, log = f.result()
                errs = [ln for ln in log.splitlines() if "SCRIPT ERROR" in ln or "Parse Error" in ln or "[TRACE] FAIL" in ln]
                if rc != 0 or errs or "[TRACE] DONE" not in log:
                    bad += 1
                    print(f"[trace] shard {i} rc={rc}")
                    print("\n".join(errs[:12]) or log[-1500:])
    n = len(list(out.glob("*.txt")))
    print(f"[trace] saved={n} bad_shards={bad} {time.time() - t0:.0f}s -> {out}")
    return 1 if bad else 0


def cmd_tracediff(args: argparse.Namespace) -> int:
    a, b = Path(args.a), Path(args.b)
    na = {p.name for p in a.glob("*.txt")}
    nb = {p.name for p in b.glob("*.txt")}
    bad = 0
    for n in sorted(na | nb):
        if n not in na or n not in nb:
            bad += 1
            print(f"[tracediff] 한쪽에만 있음: {n}")
            continue
        la = (a / n).read_text(encoding="utf-8").splitlines()
        lb = (b / n).read_text(encoding="utf-8").splitlines()
        if la == lb:
            continue
        bad += 1
        k = next((i for i, (x, y) in enumerate(zip(la, lb)) if x != y), min(len(la), len(lb)))
        print(f"[tracediff] {n} 첫 차이 {k}번째 줄 (줄 수 {len(la)} 대 {len(lb)})")
        print("   전:", (la[k] if k < len(la) else "(없음)")[:260])
        print("   후:", (lb[k] if k < len(lb) else "(없음)")[:260])
    print(f"[tracediff] 비교 {len(na | nb)}개, 같음 {len(na | nb) - bad}개, 다름 {bad}개")
    return 1 if bad else 0


def _cmp(pair: tuple[Path, Path, Path | None, int]) -> tuple[str, float, int]:
    import numpy as np
    from PIL import Image

    a, b, out, tol = pair
    ia = np.asarray(Image.open(a).convert("RGB"), dtype=np.int16)
    ib = np.asarray(Image.open(b).convert("RGB"), dtype=np.int16)
    if ia.shape != ib.shape:
        return a.name, 100.0, 255
    d = np.abs(ia - ib).max(axis=2)
    pct = float((d > tol).mean() * 100.0)
    if pct > 0.0 and out is not None:
        amp = np.clip(d * 8, 0, 255).astype(np.uint8)
        strip = np.concatenate([ia.astype(np.uint8), ib.astype(np.uint8), np.repeat(amp[:, :, None], 3, axis=2)], axis=1)
        Image.fromarray(strip).resize((strip.shape[1] // 2, strip.shape[0] // 2)).save(out / a.name)
    return a.name, pct, int(d.max())


def cmd_diff(args: argparse.Namespace) -> int:
    a, b = Path(args.a), Path(args.b)
    out = Path(args.out) if args.out else None
    if out:
        out.mkdir(parents=True, exist_ok=True)
    na = {p.name for p in a.glob("*.png")}
    nb = {p.name for p in b.glob("*.png")}
    for miss in sorted(na ^ nb):
        print(f"[diff] 한쪽에만 있음: {miss}")
    jobs = [(a / n, b / n, out, args.tol) for n in sorted(na & nb)]
    with ThreadPoolExecutor(max_workers=8) as ex:
        res = list(ex.map(_cmp, jobs))
    changed = [r for r in res if r[1] > next((v for k, v in VOLATILE.items() if r[0].startswith(k)), 0.0)]
    for name, pct, mx in sorted(changed, key=lambda r: -r[1]):
        print(f"[diff] {name}  달라진 픽셀 {pct:.3f}%  최대 차 {mx}")
    print(f"[diff] 비교 {len(res)}장, 같음 {len(res) - len(changed)}장, 다름 {len(changed)}장, 한쪽만 {len(na ^ nb)}장")
    return 1 if changed or (na ^ nb) else 0


def cmd_sheet(args: argparse.Namespace) -> int:
    from PIL import Image, ImageDraw, ImageFont

    files = sorted(p for p in Path(args.dir).glob("*.png") if args.match in p.name)
    if not files:
        print("[sheet] 그림이 없다")
        return 1
    w = args.width
    h = w * 9 // 16
    cap = 20
    rows = (len(files) + args.cols - 1) // args.cols
    sheet = Image.new("RGB", (w * args.cols, (h + cap) * rows), (12, 12, 14))
    dr = ImageDraw.Draw(sheet)
    font = ImageFont.load_default(14)
    for i, f in enumerate(files):
        x, y = (i % args.cols) * w, (i // args.cols) * (h + cap)
        sheet.paste(Image.open(f).convert("RGB").resize((w, h), Image.LANCZOS), (x, y + cap))
        dr.text((x + 4, y + 2), f.stem, fill=(230, 230, 230), font=font)
    Path(args.path).parent.mkdir(parents=True, exist_ok=True)
    sheet.save(args.path, quality=88)
    print(f"[sheet] {len(files)}장 -> {args.path} ({sheet.width}x{sheet.height})")
    return 0


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sp = ap.add_subparsers(dest="cmd", required=True)
    r = sp.add_parser("run")
    r.add_argument("out")
    r.add_argument("--only", default="")
    r.add_argument("--scene", choices=["map", "ui"], default="map", help="map = 전 맵, ui = UI 화면과 캐릭터")
    r.add_argument("--shards", type=int, default=6, help="기준과 비교할 때는 같은 수로(셰이더 TIME 이 촬영 순서를 탄다)")
    r.add_argument("--frames", type=int, default=40)
    r.add_argument("--act", type=int, default=0)
    r.add_argument("--no-hud", action="store_true")
    r.add_argument("--no-actors", action="store_true")
    r.add_argument("--timeout", type=int, default=280)
    r.set_defaults(fn=cmd_run)
    d = sp.add_parser("diff")
    d.add_argument("a")
    d.add_argument("b")
    d.add_argument("--out", default="")
    d.add_argument("--tol", type=int, default=0)
    d.set_defaults(fn=cmd_diff)
    s = sp.add_parser("sheet")
    s.add_argument("dir")
    s.add_argument("path")
    s.add_argument("--cols", type=int, default=3)
    s.add_argument("--width", type=int, default=640)
    s.add_argument("--match", default="")
    s.set_defaults(fn=cmd_sheet)
    t = sp.add_parser("trace")
    t.add_argument("out")
    t.add_argument("--only", default="")
    t.add_argument("--shards", type=int, default=8)
    t.add_argument("--frames", type=int, default=900)
    t.add_argument("--timeout", type=int, default=280)
    t.set_defaults(fn=cmd_trace)
    td = sp.add_parser("tracediff")
    td.add_argument("a")
    td.add_argument("b")
    td.set_defaults(fn=cmd_tracediff)
    args = ap.parse_args()
    return args.fn(args)


if __name__ == "__main__":
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
