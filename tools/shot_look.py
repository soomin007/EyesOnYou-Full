"""적의 탄이 뒤의 그림과 색으로 얼마나 갈라지는지 잰다.

    sh gpu.sh python tools/map_shots.py run <폴더> --scene ui --only shot_look --shards 1
    python tools/shot_look.py <폴더>/shot_look.png

사진은 UiShots 의 shot_look 이 찍는다. 줄마다 자리가 하나이고, 칸은 탄이 없는 것, 정찰병의 탄, 조준병의 탄이다.
탄에서 가장 넓은 색(껍질)을 골라, 둘레 40px 안의 뒤 그림 가운데 그 색과 가장 비슷한 5% 와의 거리를 적는다(CIELAB). 20 아래면 묻힌다.
심이 뒤 그림보다 얼마나 밝은지도 함께 적는다.
"""
import sys

import numpy as np
from PIL import Image

CELL = (300, 150)
ZOOM = 5
SPOTS = ["어두운 방", "밝은 방", "붉은 경비 앞", "총구의 불꽃 앞", "하늘빛 케이블 앞"]


def lab(rgb: np.ndarray) -> np.ndarray:
    c = np.asarray(rgb, np.float64) / 255.0
    c = np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
    m = np.array([[0.4124, 0.2126, 0.0193], [0.3576, 0.7152, 0.1192], [0.1805, 0.0722, 0.9505]])
    xyz = c @ m / np.array([0.9505, 1.0, 1.089])
    f = np.where(xyz > 0.008856, np.cbrt(xyz), 7.787 * xyz + 16 / 116)
    return np.stack([116 * f[..., 1] - 16, 500 * (f[..., 0] - f[..., 1]), 200 * (f[..., 1] - f[..., 2])], -1)


def main() -> None:
    im = np.asarray(Image.open(sys.argv[1]).convert("RGB"))
    y, x = np.mgrid[0:CELL[1], 0:CELL[0]]
    near = np.hypot((x - CELL[0] / 2) / ZOOM, (y - CELL[1] / 2) / ZOOM) < 40
    # 껍질은 판정의 위아래 끝에서 1px 떨어진 자리에 있다
    shell = (np.abs(x - CELL[0] / 2) < 2 * ZOOM) & (np.abs(np.abs(y - CELL[1] / 2) / ZOOM - 3.5) < 0.4)
    core = (np.abs(x - CELL[0] / 2) < 2 * ZOOM) & (np.abs(y - CELL[1] / 2) < 1 * ZOOM)
    for i, spot in enumerate(SPOTS):
        row = im[i * CELL[1]:(i + 1) * CELL[1]]
        back = lab(row[:, :CELL[0]])[near]
        said = []
        for k, who in enumerate(["정찰병", "조준병"], 1):
            shot = lab(row[:, k * CELL[0]:(k + 1) * CELL[0]])
            far = np.linalg.norm(back - np.median(shot[shell], axis=0), axis=-1)
            said.append("%s 껍질과 가장 비슷한 뒤 그림 %3.0f, 심의 밝기 %3.0f (뒤의 밝은 쪽 %3.0f)" % (
                who, np.percentile(far, 5), np.median(shot[core][:, 0]), np.percentile(back[:, 0], 95)))
        print(spot, "|", " | ".join(said))


if __name__ == "__main__":
    main()
