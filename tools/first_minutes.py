"""게임을 처음 켠 사람이 타이틀에서 첫 방의 출구까지 가는 길을 진짜 키와 터치로 지나가며 잰다.

    python tools/first_minutes.py run <폴더> [--only 이름,이름]        갈래마다 한 판씩 돌리고 표로 적는다(헤드리스)
    python tools/first_minutes.py show <폴더> [--before <이전 폴더>]   적어 둔 것을 다시 보거나 전과 견준다
    python tools/first_minutes.py show <폴더> --steps <이름>           갈래 하나를 화면마다 풀어 적는다(그때 뜬 글까지)
    python tools/first_minutes.py film <그림.jpg> --only <이름> [--every 60] [--from 초] [--to 초]   지나가는 화면을 한 장으로 묶는다

갈래의 이름은 "사람-손-길-언어"이다. 예) reader-wasd-plain-ko, rusher-touch-plain-en
사람과 손과 길이 무엇인지는 tools/FirstMinutes.gd 의 머리말에 있다. 어느 갈래든 끝까지 가지 못하면 종료 코드 1 이다.
"""

import argparse
import json
import sys
import tempfile
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from hidden_desktop import ROOT, isolated_env, run_headless, run_hidden  # noqa: E402
from map_shots import WINDOW_ARGS, cmd_sheet  # noqa: E402

CASES = ["reader-wasd-plain-ko", "rusher-wasd-plain-ko", "reader-wasd-plain-en", "rusher-wasd-plain-en",
         "reader-touch-plain-ko", "rusher-touch-plain-ko", "reader-touch-plain-en", "rusher-touch-plain-en",
         "reader-arrows-plain-ko", "rusher-arrows-plain-ko", "reader-wasd-skip-ko", "rusher-wasd-skip-ko",
         "reader-wasd-under-ko", "reader-wasd-past-ko", "reader-wasd-over-ko", "reader-wasd-tread-ko",
         "reader-wasd-single-ko", "rusher-touch-single-ko",
         "rusher-wasd-fall-ko", "rusher-touch-fall-ko"]
MARKS = [("control", "움직임"), ("shot", "사격"), ("target", "표적"), ("room", "첫 방"), ("foe", "적이 보임"), ("kill", "첫 처치"), ("clear", "방 끝"), ("died", "죽음"), ("again", "다시 섬")]


def one(case: str, tmp: Path, timeout: int, film: Path | None = None, more: dict | None = None, size: str = "1280x720") -> dict:
    who, hand, path, lang = case.split("-")
    env = isolated_env(tmp / case, {"FIRST_JSON": "1", "FIRST_WHO": who, "FIRST_HAND": hand, "FIRST_PATH": path, "EOY_LANG": "" if lang == "ko" else lang,
                                    "FIRST_FILM": str(film).replace("\\", "/") if film else "", **(more or {})})
    scene = ["tools/first_minutes.tscn"]
    if film:
        _rc, log = run_hidden([size if a == "1280x720" else a for a in WINDOW_ARGS] + scene, env, timeout)
    else:
        _rc, log = run_headless(["--path", str(ROOT), "--audio-driver", "Dummy", "--fixed-fps", "60"] + scene, env, timeout)
    lines = log.splitlines()
    # 게임의 코드에서 난 엔진 오류는 바로 뒤에 GDScript 의 자취가 붙는다.
    errs = [ln.strip() for i, ln in enumerate(lines) if "SCRIPT ERROR" in ln or "Parse Error" in ln
            or (ln.startswith("ERROR:") and any("GDScript backtrace" in x for x in lines[i + 1:i + 3]))]
    for ln in lines:
        if ln.startswith("[FIRST] DONE "):
            return {"case": case, "errors": errs, **json.loads(ln[len("[FIRST] DONE "):])}
    return {"case": case, "ok": False, "errors": errs or lines[-6:], "marks": {}, "notes": [], "segs": [], "total": 0}


def sums(d: dict) -> dict:
    before = [s for s in d["segs"] if s["from"] < d["marks"].get("room", 1e9) * 60 - 1]
    return {"held": sum(s["held"] for s in before) / 60, "chars": sum(s["chars"] for s in before),
            "presses": sum(s["presses"] for s in before), "screens": sum(1 for s in before if s["presses"])}


def table(ds: list[dict], old: dict[str, dict]) -> None:
    head = ["갈래", "끝까지"] + [n for _, n in MARKS] + ["못 움직임", "글자", "누름", "넘긴 화면"]
    rows = []
    for d in ds:
        def cell(now, was, form: str) -> str:
            text = form % now if now is not None else "-"
            return text if was is None or was == now else f"{form % was} > {text}"
        o = old.get(d["case"])
        k, ok = sums(d), sums(o) if o else {}
        rows.append([d["case"], ("감" if d["ok"] else "막힘") if not o or o["ok"] == d["ok"] else f"{'감' if o['ok'] else '막힘'} > {'감' if d['ok'] else '막힘'}"]
                    + [cell(d["marks"].get(m), o["marks"].get(m) if o else None, "%.1f") for m, _ in MARKS]
                    + [cell(k["held"], ok.get("held"), "%.1f")] + [cell(k[x], ok.get(x), "%d") for x in ("chars", "presses", "screens")])
    wide = [max(sum(2 if ord(c) > 0x1100 else 1 for c in str(r[i])) for r in [head] + rows) for i in range(len(head))]
    for r in [head] + rows:
        print("  ".join(str(c) + " " * (w - sum(2 if ord(x) > 0x1100 else 1 for x in str(c))) for c, w in zip(r, wide)))
    print("때는 켠 뒤로 몇 초인지, 못 움직임과 글자와 누름과 넘긴 화면은 첫 방에 들어서기 전까지의 합이다.")


def load(d: Path) -> dict[str, dict]:
    return {f.stem: json.loads(f.read_text(encoding="utf-8")) for f in sorted(d.glob("*.json"))}


def troubles(ds: list[dict]) -> int:
    bad = 0
    for d in ds:
        for n in d["notes"]:
            print(f"  {d['case']}  {n['t']:.1f}초 x={n['x']}  {n['what']}\n      떠 있던 글: {' / '.join(n['on_screen'])}")
        for e in d["errors"][:4]:
            print(f"  {d['case']}  오류: {e}")
        bad += 0 if d["ok"] and not d["errors"] else 1
    return bad


def cmd_run(a: argparse.Namespace) -> int:
    out = Path(a.out)
    out.mkdir(parents=True, exist_ok=True)
    cases = a.only.split(",") if a.only else CASES
    t0 = time.time()
    with tempfile.TemporaryDirectory(prefix="first_", ignore_cleanup_errors=True) as td, ThreadPoolExecutor(a.jobs) as ex:
        ds = list(ex.map(lambda c: one(c, Path(td), a.timeout), cases))
    for d in ds:
        (out / f"{d['case']}.json").write_text(json.dumps(d, ensure_ascii=False, indent=1), encoding="utf-8")
    table(ds, {})
    bad = troubles(ds)
    print(f"[first] {len(ds) - bad}/{len(ds)} 통과, {time.time() - t0:.0f}초")
    return 1 if bad else 0


def cmd_show(a: argparse.Namespace) -> int:
    ds = load(Path(a.out))
    if a.steps:
        for s in ds[a.steps]["segs"]:
            print(f"{s['name']:<9}{s['from'] / 60:7.1f}초  길이 {(s['to'] - s['from']) / 60:5.1f}  못 움직임 {s['held'] / 60:5.1f}  누름 {s['presses']}  글자 {s['chars']:3d}  {' | '.join(s['texts'])}")
        return 0
    table([ds[c] for c in CASES if c in ds] + [d for c, d in ds.items() if c not in CASES], load(Path(a.before)) if a.before else {})
    troubles(list(ds.values()))
    return 0


def cmd_film(a: argparse.Namespace) -> int:
    path = Path(a.path).resolve()
    d = path.with_suffix("")
    d.mkdir(parents=True, exist_ok=True)
    for f in d.glob("*.png"):
        f.unlink()
    with tempfile.TemporaryDirectory(prefix="firstfilm_", ignore_cleanup_errors=True) as td:
        span = {"FIRST_EVERY": str(a.every), "FIRST_FROM": str(a.start), "FIRST_TO": str(a.end)}
        got = one(a.only, Path(td), a.timeout, d, span, a.size)
    troubles([got])
    return cmd_sheet(argparse.Namespace(dir=str(d), path=str(path), cols=a.cols, width=a.width, match=""))


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sp = ap.add_subparsers(required=True)
    r = sp.add_parser("run")
    r.add_argument("out")
    r.add_argument("--only", default="")
    r.add_argument("--jobs", type=int, default=3)
    r.add_argument("--timeout", type=int, default=120)
    r.set_defaults(fn=cmd_run)
    s = sp.add_parser("show")
    s.add_argument("out")
    s.add_argument("--before", default="")
    s.add_argument("--steps", default="")
    s.set_defaults(fn=cmd_show)
    f = sp.add_parser("film")
    f.add_argument("path")
    f.add_argument("--only", required=True)
    f.add_argument("--every", type=int, default=60)
    f.add_argument("--from", dest="start", type=float, default=0.0)
    f.add_argument("--to", dest="end", type=float, default=999.0)
    f.add_argument("--size", default="1280x720")
    f.add_argument("--cols", type=int, default=5)
    f.add_argument("--width", type=int, default=480)
    f.add_argument("--timeout", type=int, default=300)
    f.set_defaults(fn=cmd_film)
    a = ap.parse_args()
    return a.fn(a)


if __name__ == "__main__":
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
