"""방의 한 네모에 걸친 구운 그림의 이름을 고른다. 물건을 옮기거나 없앤 뒤, 그 그림자가 떨어지던 벽과 바닥을 함께 다시 굽는 데 쓴다.

    python tools/bake/near.py <구워 둔 폴더> <방> x0,y0,x1,y1 [앞뒤 깊이의 범위. 기본 -120,30]
    python tools/bake/bake.py shoot <방> --only <나온 이름들>

plandiff.py 는 자리와 크기가 바뀐 그림만 알려 준다. 옮긴 발판의 그림자는 그대로 있는 옆 벽의 그림에 구워져 있어서, 그 벽을 다시 굽지 않으면
발판이 떠난 자리에 그림자만 한 줄 남는다. 네모는 게임의 좌표이고, 옮기기 전의 물건보다 사방으로 40px 쯤 넉넉히 잡는다.
"""
import json
import os
import sys


def main() -> int:
    if len(sys.argv) not in (4, 5):
        print(__doc__)
        return 2
    d = os.path.join(sys.argv[1], sys.argv[2])
    x0, y0, x1, y1 = map(float, sys.argv[3].split(","))
    z0, z1 = map(float, sys.argv[4].split(",")) if len(sys.argv) == 5 else (-120.0, 30.0)
    with open(os.path.join(d, "plan.json"), encoding="utf-8") as f:
        parts = json.load(f)["parts"]
    out = []
    for e in parts:
        at = os.path.join(d, e["name"] + ".json")
        if e["kind"] == "beam" or not os.path.exists(at):
            continue
        deep = [e["z"]] if "z" in e else [k[1] for k in e.get("knots", [])]
        if not deep or max(deep) < z0 or min(deep) > z1:
            continue
        with open(at, encoding="utf-8") as f:
            j = json.load(f)
        w, h = j["w"] / j["scale"], j["h"] / j["scale"]
        if j["x"] < x1 and j["x"] + w > x0 and j["y"] < y1 and j["y"] + h > y0:
            out.append((w * h, e["name"]))
    out.sort()
    print(",".join(n for _, n in out))
    print(f"걸친 그림 {len(out)}장, 넓이 합 {sum(a for a, _ in out) / 1e6:.1f} M", file=sys.stderr)
    return 0


if __name__ == "__main__":
    sys.exit(main())
