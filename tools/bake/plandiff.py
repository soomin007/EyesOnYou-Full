"""방을 고친 뒤 새로 구워야 할 그림만 골라 준다. 본 해상도로 통째로 다시 굽지 않으려고 쓴다.

    BAKE_RAW=<새 폴더> python tools/bake/bake.py shoot <방> --dry        지금 코드의 계획표만 만든다(굽지 않는다)
    python tools/bake/plandiff.py <방> <본 해상도로 구워 둔 폴더> <새 폴더>
    python tools/bake/bake.py shoot <방> --only <나온 이름들>

계획표(plan.json)에 적힌 자리와 크기와 깊이만 견준다. 재질의 셰이더나 등만 바꾼 것은 계획표에 드러나지 않으니 손으로 고른다.
덩어리가 몇 번째 것인지는 보지 않는다. 앞에 덩어리 하나를 더 지으면 뒤의 번호가 모두 밀리지만 그림은 그대로이기 때문이다.
구워 둔 그림이 그 폴더의 계획표와 맞는지는 보지 않는다. 전에 구운 방이면 fit.py 를 먼저 돌린다.
"""
import json
import sys


def load(folder: str, room: str) -> dict:
    with open(f"{folder}/{room}/plan.json", encoding="utf-8") as f:
        return {e["name"]: e for e in json.load(f)["parts"]}


def bare(e: dict) -> dict:
    """그림 하나에서 덩어리의 번호를 뺀다. own 은 번호이고, solids 의 상자는 [x, y, z, x, y, z, 번호]다."""
    e = {k: v for k, v in e.items() if k != "own"}
    if "solids" in e:
        e["solids"] = [s[:6] for s in e["solids"]]
    return e


def flat(v):
    """소수 둘째 자리 아래의 차이는 같은 것으로 본다."""
    if isinstance(v, float):
        return round(v, 2)
    if isinstance(v, list):
        return [flat(x) for x in v]
    if isinstance(v, dict):
        return {k: flat(x) for k, x in v.items()}
    return v


def main() -> int:
    if len(sys.argv) != 4:
        print(__doc__)
        return 2
    room, old, new = sys.argv[1:4]
    a, b = load(old, room), load(new, room)
    again = [n for n, e in b.items() if n not in a or flat(bare(a[n])) != flat(bare(e))]
    print(",".join(again))
    print(f"새로 구울 것 {len(again)}, 그대로 둘 것 {len(b) - len(again)}, 없어진 것 {sorted(set(a) - set(b))}", file=sys.stderr)
    return 0


if __name__ == "__main__":
    sys.exit(main())
