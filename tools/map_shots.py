"""전 맵 촬영을 나눠 돌리고, 두 폴더를 픽셀 단위로 비교하고, 한눈에 보는 묶음 그림을 만든다.

    python tools/map_shots.py run   <출력 폴더> [--only route_a,route_b:1@1800+2400:300] [--scene ui|fx|wiring] [--shards 5] [--act 4] [--no-hud] [--no-actors]
                                    [--size 1600x720] [--touch]      창 크기 바꾸기, 터치 기기인 척하기(메뉴 글씨 1.4배)
    python tools/map_shots.py diff  <이전 폴더> <이후 폴더> [--out <비교 그림 폴더>] [--tol 0]
    python tools/map_shots.py sheet <폴더> <묶음 그림 경로> [--cols 3] [--width 640] [--match 문자열]
    python tools/map_shots.py trace <출력 폴더> [--only route_a] [--shards 8] [--frames 900]
    python tools/map_shots.py tracediff <이전 폴더> <이후 폴더>
    python tools/map_shots.py perf  <저장.json> [--only route_a] [--shards 3] [--act 4]
    python tools/map_shots.py perfdiff <이전.json> <이후.json> [--all]

run 과 perf 는 그림이 필요해 창이 있어야 한다. 창은 보이지 않는 별도 데스크톱에만 생긴다(tools/hidden_desktop.py).
Godot 을 창모드로 직접 띄우지 말 것. 사용자가 하던 일 위에 창이 뜬다.
run 은 인스턴스마다 APPDATA 를 따로 줘서 실제 세이브(user://)를 건드리지 않는다.
기준과 비교하려면 나누는 수(--shards)와 대상(--only)을 기준과 똑같이 둔다. 셰이더 TIME 과 대사 변주가 같은
프로세스에서 앞서 찍은 화면 수를 타기 때문에, 수가 다르면 코어 맵 몇 장이 0.1% 안팎으로 달라진다.
diff 와 tracediff 는 다른 파일이 하나라도 있으면 종료 코드 1 이다. 코드를 옮기기만 한 리팩토링이면 0 이어야 한다.
trace 는 봇이 전 맵을 플레이하는 동안의 요원, 적, 탄 상태를 적는다(tools/SimTrace.gd · 헤드리스).
perf 는 맵마다 그리기 호출 수, 겹쳐 칠한 면적, 노드 수를 잰다(tools/PerfProbe.gd). perfdiff 는 예산을 넘은 맵이
있으면 종료 코드 1 이다. 시간(ms)은 컴퓨터 상태를 타므로 판정에 쓰지 않고 참고로만 찍는다.
"""

import argparse
import json
import sys
import tempfile
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from hidden_desktop import ROOT, isolated_env, run_headless, run_hidden

WINDOW_ARGS = ["--path", str(ROOT), "--audio-driver", "Dummy", "--windowed", "--resolution", "1280x720",
               "--fixed-fps", "60", "--disable-vsync"]
# 같은 코드로 두 번 찍어도 실시간을 타서 조금 흔들리는 화면(2026-12-22 실측). 이 비율(%)까지는 같은 것으로 본다.
VOLATILE = {"route_core_recovery": 0.2, "boss_sentinel": 2.5}


def _shard(i: int, n: int, args: argparse.Namespace, out: Path, tmp: Path) -> tuple[int, str]:
    env = isolated_env(tmp / f"ud{i}", {
        "SHOT_OUT": str(out).replace("\\", "/"),
        "SHOT_SHARD": f"{i}/{n}",
        "SHOT_ONLY": args.only or "",
        "SHOT_FRAMES": str(args.frames),
        "SHOT_HUD": "0" if args.no_hud else "1",
        "SHOT_ACTORS": "0" if args.no_actors else "1",
        "SHOT_ACT": str(args.act) if args.act else "",
    })
    env["SHOT_TOUCH"] = "1" if args.touch else ""
    env["SHOT_NIGHT"] = "1" if args.night else ""
    env["SHOT_STAND"] = args.stand
    env["SHOT_SEAMS"] = "1" if args.seams else ""
    window = [args.size if a == "1280x720" else a for a in WINDOW_ARGS]
    return run_hidden(window + [f"tools/{args.scene}_shots.tscn"], env, args.timeout)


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
                errs = [ln for ln in log.splitlines() if "SCRIPT ERROR" in ln or "SHADER ERROR" in ln or "Parse Error" in ln or "[UiKit]" in ln or "[SHOTS] FAIL" in ln]
                for ln in log.splitlines():
                    if ln.startswith(("[FX] ", "[LEAK] ", "[FLASH] ")):   # 이펙트의 그리기 호출 집계, 번역이 빠진 글, 한두 장만 튄 장면
                        print(ln)
                if rc != 0 or errs or "[SHOTS] DONE" not in log:
                    bad += 1
                    print(f"[shots] shard {i} rc={rc}")
                    print("\n".join(errs[:12]) or log[-1500:])
    n = len(list(out.glob("*.png")))
    print(f"[shots] saved={n} bad_shards={bad} {time.time() - t0:.0f}s -> {out}")
    return 1 if bad else 0


def _trace_shard(i: int, n: int, args: argparse.Namespace, out: Path, tmp: Path) -> tuple[int, str]:
    env = isolated_env(tmp / f"ud{i}", {
        "TRACE_OUT": str(out).replace("\\", "/"),
        "TRACE_SHARD": f"{i}/{n}",
        "TRACE_ONLY": args.only or "",
        "TRACE_FRAMES": str(args.frames),
    })
    return run_headless(["--path", str(ROOT), "--audio-driver", "Dummy", "--fixed-fps", "60", "tools/sim_trace.tscn"], env, args.timeout)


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
                errs = [ln for ln in log.splitlines() if "SCRIPT ERROR" in ln or "SHADER ERROR" in ln or "Parse Error" in ln or "[UiKit]" in ln or "[TRACE] FAIL" in ln]
                if rc != 0 or errs or "[TRACE] DONE" not in log:
                    bad += 1
                    print(f"[trace] shard {i} rc={rc}")
                    print("\n".join(errs[:12]) or log[-1500:])
    n = len(list(out.glob("*.txt")))
    (out / "_run.json").write_text(json.dumps({"shards": args.shards, "only": args.only or "", "frames": args.frames}), encoding="utf-8")
    print(f"[trace] saved={n} bad_shards={bad} {time.time() - t0:.0f}s -> {out}")
    return 1 if bad else 0


def cmd_tracediff(args: argparse.Namespace) -> int:
    a, b = Path(args.a), Path(args.b)
    na = {p.name for p in a.glob("*.txt")}
    nb = {p.name for p in b.glob("*.txt")}
    bad = 0
    # 한 프로세스가 도는 방의 순서가 달라지면 같은 코드라도 궤적이 갈린다. 돌린 조건이 다르면 비교하지 않는다.
    ra, rb = a / "_run.json", b / "_run.json"
    if ra.exists() and rb.exists() and ra.read_text(encoding="utf-8") != rb.read_text(encoding="utf-8"):
        print(f"[tracediff] 돌린 조건이 달라 비교할 수 없습니다. 전 {ra.read_text(encoding='utf-8')} 후 {rb.read_text(encoding='utf-8')}")
        return 2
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


# 폰 브라우저 기준 예산. 2026-12-22 기준선(가장 무거운 맵)에서 잡았다. 넘기면 배경을 덜 겹치거나 텍스처로 굽는다.
BUDGET = {"draw": 700, "over": 9.0}


def _perf_shard(i: int, n: int, args: argparse.Namespace, tmp: Path) -> tuple[int, str, dict]:
    part = tmp / f"part{i}.json"
    env = isolated_env(tmp / f"ud{i}", {
        "PERF_OUT": str(part).replace("\\", "/"),
        "SHOT_SHARD": f"{i}/{n}",
        "SHOT_ONLY": args.only or "",
        "SHOT_ACT": str(args.act) if args.act else "",
    })
    rc, log = run_hidden(WINDOW_ARGS + ["tools/perf_probe.tscn"], env, args.timeout)
    return rc, log, json.loads(part.read_text(encoding="utf-8")) if part.exists() else {}


def _perf_table(rows: dict, base: dict | None, show_all: bool) -> int:
    over = 0
    print(f"{'맵':34s} {'그리기':>12s} {'겹침(배)':>14s} {'노드':>12s} {'직접그림':>8s} {'gpu ms':>7s} {'cpu ms':>7s} {'부팅 ms':>8s}")
    order = sorted(rows, key=lambda k: -float(rows[k]["draw"]))
    for k in order if show_all else order[:14]:
        r = rows[k]
        o = (base or {}).get(k)
        def pair(key: str, fmt: str) -> str:
            cur = format(r[key], fmt)
            return f"{format(o[key], fmt)}>{cur}" if o else cur
        bad = [b for b, lim in BUDGET.items() if float(r[b]) > lim]
        over += 1 if bad else 0
        print(f"{k:34s} {pair('draw', '.0f'):>12s} {pair('over', '.1f'):>14s} {pair('nodes', '.0f'):>12s} {r['custom']:8.0f} {r['gpu_ms']:7.3f} {r['cpu_ms']:7.3f} {r['boot_ms']:8.1f}{'  예산 초과 ' + ','.join(bad) if bad else ''}")
    if not show_all:
        over = sum(1 for r in rows.values() if any(float(r[b]) > lim for b, lim in BUDGET.items()))
    # 평균은 양쪽에 다 있는 방으로만 낸다. 한 갈래가 죽어 절반만 잰 결과를 전체 기준과 견주면 좋아진 것처럼 보인다.
    both = [k for k in rows if base is None or k in base]

    def mean(src: dict) -> str:
        return ", ".join(f"{key} {sum(float(src[k][key]) for k in both) / max(1, len(both)):.2f}"
                         for key in ("draw", "over", "nodes", "gpu_ms", "cpu_ms", "boot_ms"))

    print("평균 " + mean(rows))
    if base is not None:
        print("이전 " + mean(base))
    print(f"[perf] 맵 {len(rows)}개, 예산(그리기 {BUDGET['draw']}, 겹침 {BUDGET['over']}배) 초과 {over}개")
    lost = sorted(set(base or {}) - set(rows))
    if lost:
        over += 1
        print(f"[perf] 경고: 이전에는 있는데 이번에 재지 못한 방이 {len(lost)}개다. {', '.join(lost[:6])}{' 등' if len(lost) > 6 else ''}")
    return over


def cmd_perf(args: argparse.Namespace) -> int:
    t0 = time.time()
    rows: dict = {}
    bad = 0
    with tempfile.TemporaryDirectory(prefix="perf_", ignore_cleanup_errors=True) as td:
        with ThreadPoolExecutor(max_workers=args.shards) as ex:
            futs = [ex.submit(_perf_shard, i, args.shards, args, Path(td)) for i in range(args.shards)]
            for i, f in enumerate(futs):
                rc, log, part = f.result()
                rows.update(part)
                errs = [ln for ln in log.splitlines() if "SCRIPT ERROR" in ln or "SHADER ERROR" in ln or "Parse Error" in ln or "[UiKit]" in ln or "[PERF] FAIL" in ln]
                if rc != 0 or errs or "[PERF] DONE" not in log:
                    bad += 1
                    print(f"[perf] shard {i} rc={rc}")
                    print("\n".join(errs[:12]) or log[-1500:])
    out = Path(args.out)
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(json.dumps(rows, ensure_ascii=False, indent=1, sort_keys=True), encoding="utf-8")
    over = _perf_table(rows, None, args.all)
    print(f"[perf] {time.time() - t0:.0f}s -> {out}" + (f"  실패한 갈래 {bad}개, 결과가 온전하지 않다" if bad else ""))
    return 1 if bad or over else 0


def cmd_perfdiff(args: argparse.Namespace) -> int:
    a = json.loads(Path(args.a).read_text(encoding="utf-8"))
    b = json.loads(Path(args.b).read_text(encoding="utf-8"))
    return 1 if _perf_table(b, a, args.all) else 0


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
    r.add_argument("--scene", choices=["map", "ui", "fx", "wiring"], default="map", help="map = 전 맵, ui = UI 화면과 캐릭터, fx = 이펙트 연속 그림, wiring = 중앙 배선실의 움직이는 조각")
    r.add_argument("--shards", type=int, default=6, help="기준과 비교할 때는 같은 수로(셰이더 TIME 이 촬영 순서를 탄다)")
    r.add_argument("--frames", type=int, default=40)
    r.add_argument("--act", type=int, default=0)
    r.add_argument("--no-hud", action="store_true")
    r.add_argument("--no-actors", action="store_true")
    r.add_argument("--size", default="1280x720", help="창 크기. 폰 가로 1600x720, 태블릿 1024x768 처럼 비율을 바꿔 볼 때")
    r.add_argument("--night", action="store_true", help="방의 불을 끄고 VEIL 이 다 그려 준 뒤에 찍는다")
    r.add_argument("--stand", default="", help="요원을 세워 둘 x")
    r.add_argument("--touch", action="store_true", help="터치 기기로 찍는다. 메뉴는 1.4배로 커지고, 맵에는 터치 단추가 뜬다")
    r.add_argument("--seams", action="store_true", help="구운 방의 이음매를 본다. 가까운 것만 남기고 뒤에 자홍색 판을 깐다(EOY_TEX=1 과 함께)")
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
    pf = sp.add_parser("perf")
    pf.add_argument("out")
    pf.add_argument("--only", default="")
    pf.add_argument("--shards", type=int, default=3)
    pf.add_argument("--act", type=int, default=0)
    pf.add_argument("--all", action="store_true", help="무거운 14개 대신 전부 찍는다")
    pf.add_argument("--timeout", type=int, default=280)
    pf.set_defaults(fn=cmd_perf)
    pd = sp.add_parser("perfdiff")
    pd.add_argument("a")
    pd.add_argument("b")
    pd.add_argument("--all", action="store_true")
    pd.set_defaults(fn=cmd_perfdiff)
    args = ap.parse_args()
    return args.fn(args)


if __name__ == "__main__":
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
