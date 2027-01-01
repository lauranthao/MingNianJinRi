#!/usr/bin/env python3
"""把 portrait-raw2/ 的 AI 肖像处理成 App 素材：
奶油底转透明（按与底色的距离做软 alpha），缩到 900px，
写入 App/Assets.xcassets/<name>.imageset/。
App 内 DoodleCover 按种子选图、翻转、缩放、叠专辑名与道具。"""
import glob
import json
import os

import numpy as np
from PIL import Image, ImageEnhance

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAW = os.path.join(ROOT, "portrait-raw2")
ASSETS = os.path.join(ROOT, "App", "Assets.xcassets")
SIZE = 900


def to_alpha(im: Image.Image) -> Image.Image:
    im = im.convert("RGB")
    # 轻微加深墨线、提橙色，让小尺寸封面更接近样图的粗墨感
    im = ImageEnhance.Contrast(im).enhance(1.12)
    im = ImageEnhance.Color(im).enhance(1.15)
    arr = np.asarray(im).astype(np.float32)
    # 底色取四角中位数
    corners = np.concatenate([
        arr[:40, :40].reshape(-1, 3), arr[:40, -40:].reshape(-1, 3),
        arr[-40:, :40].reshape(-1, 3), arr[-40:, -40:].reshape(-1, 3),
    ])
    bg = np.median(corners, axis=0)
    dist = np.sqrt(((arr - bg) ** 2).sum(axis=2))
    # 距离 <10 全透明，>55 全不透明，中间软过渡保留铅笔淡线
    alpha = np.clip((dist - 10) / 45.0, 0, 1)
    alpha = (alpha * alpha * (3 - 2 * alpha) * 255).astype(np.uint8)
    out = np.dstack([np.asarray(im), alpha])
    return Image.fromarray(out, "RGBA")


def main() -> None:
    files = sorted(glob.glob(os.path.join(RAW, "cover-*.png")))
    assert len(files) == 20, f"expected 20 portraits, got {len(files)}"
    total = 0
    for f in files:
        name = os.path.splitext(os.path.basename(f))[0]
        im = Image.open(f)
        im = im.resize((SIZE, SIZE), Image.LANCZOS)
        im = to_alpha(im)
        dest_dir = os.path.join(ASSETS, f"{name}.imageset")
        os.makedirs(dest_dir, exist_ok=True)
        dest = os.path.join(dest_dir, f"{name}.png")
        # 256 色量化：墨线图几乎无损，体积从 ~900KB 降到 ~130KB
        im = im.quantize(colors=256, method=Image.Quantize.FASTOCTREE)
        im.save(dest, optimize=True)
        with open(os.path.join(dest_dir, "Contents.json"), "w") as fh:
            json.dump({
                "images": [{"filename": f"{name}.png", "idiom": "universal", "scale": "1x"}],
                "info": {"author": "xcode", "version": 1},
            }, fh, indent=2)
        total += os.path.getsize(dest)
        print(name, f"{os.path.getsize(dest)//1024}KB")
    print(f"total {total/1024/1024:.1f}MB")


if __name__ == "__main__":
    main()
