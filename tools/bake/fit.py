"""구워 둔 그림이 지금 코드가 짓는 방과 맞는지 본다. 전에 구운 방을 다시 묶기(pack) 전에 꼭 돌린다.

    BAKE_RAW=<구워 둔 폴더> python tools/bake/fit.py <방>              모두 맞으면 0, 어긋난 것이 있으면 1로 끝난다
    BAKE_RAW=<구워 둔 폴더> python tools/bake/fit.py <방> --top 40     어긋난 그림을 마흔 장까지 적는다

그림의 이름은 짓는 차례로 매긴 번호다. 함께 쓰는 부품(parts/)이나 Kit.gd 가 바뀌면 이름이 밀려서, 구워 둔 그림이 다른 물건의 자리에 붙는다.
plandiff.py 는 계획표(plan.json)끼리만 견주므로 이것을 알지 못한다. check, truth, holes.py 가 계획표를 지금 코드로 새로 적어 두면
계획표는 맞고 그림만 낡은 채로 남기 때문이다. 그래서 여기서는 그림마다의 json 에 적힌 자리와 크기를 지금 코드의 것과 견준다.
재질이나 등만 바꾼 것은 자리와 크기가 그대로여서 드러나지 않는다.

지금 코드의 계획은 임시 폴더에 뽑는다. 구워 둔 폴더에는 아무것도 적지 않는다.
"""
import argparse
import contextlib
import io
import json
import re
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import bake as B  # noqa: E402

# shoot --dry 가 그림마다 적는 줄(Bake.gd)
LINE = re.compile(r"^\[BAKE\] (\S+)\s.*네모 \[P: \((-?[\d.]+), (-?[\d.]+)\), S: \((-?[\d.]+), (-?[\d.]+)\)\]", re.M)
MOVED, GREW = 1.5, 4.0     # 자리와 크기가 이만큼(px) 안에서 같으면 같은 그림이다. 반 해상도로 구운 것은 크기가 1px 남짓 다르게 적힌다


def wanted(a: argparse.Namespace) -> dict[str, tuple[float, ...]] | None:
    """지금 코드가 구우려는 그림들. 이름마다 (x, y, 너비, 높이)이다."""
    log = io.StringIO()
    with tempfile.TemporaryDirectory(prefix="fit_", ignore_cleanup_errors=True) as td:
        with contextlib.redirect_stdout(log):
            rc = B.shoot(argparse.Namespace(room=a.room, raw=td, dry=True, timeout=a.timeout), ["parts"])
    if rc:
        print(log.getvalue())
        return None
    got = {m[1]: tuple(float(v) for v in m.groups()[1:]) for m in LINE.finditer(log.getvalue())}
    return {n: b for n, b in got.items() if b[2] >= 1.0 and b[3] >= 1.0}      # 이보다 작은 것은 Bake.gd 가 굽지 않는다


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("room")
    ap.add_argument("--top", type=int, default=12)
    ap.add_argument("--raw")
    ap.add_argument("--timeout", type=int, default=300)
    a = ap.parse_args()
    d = B.raw_dir(a)
    now = wanted(a)
    if not now:
        return 1
    lost, off = [], []
    for name, (x, y, w, h) in now.items():
        if not (d / f"{name}.json").exists() or not (d / f"{name}_color.bin").exists():
            lost.append(name)
            continue
        m = json.loads((d / f"{name}.json").read_text(encoding="utf-8"))
        was = (m["x"], m["y"], m["w"] / m["scale"], m["h"] / m["scale"])
        if max(abs(was[0] - x), abs(was[1] - y)) > MOVED or max(abs(was[2] - w), abs(was[3] - h)) > GREW:
            off.append((name, was, (x, y, w, h)))
    if not lost and not off:
        print(f"[fit] {a.room}: 그림 {len(now)}장이 모두 지금 코드와 맞는다")
        return 0
    print(f"[fit] {a.room}: 그림 {len(now)}장 가운데 {len(off)}장이 어긋나고 {len(lost)}장이 없다. 이대로 묶으면 그림이 엉뚱한 자리에 붙으니 통째로 다시 굽는다")
    say = lambda b: "x {:.0f} y {:.0f} 너비 {:.0f} 높이 {:.0f}".format(*b)
    for name, was, box in off[:a.top]:
        print(f"  {name:16s} 구운 것 {say(was)}  지금 {say(box)}")
    if lost:
        print("  없는 것 " + ", ".join(lost[:a.top]) + (" ..." if len(lost) > a.top else ""))
    return 1


if __name__ == "__main__":
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
