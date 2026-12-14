"""离线球面重投影。输入为北向上、全球经纬度等间距栅格，像素中心采样。"""
import argparse
import math
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image
from pyproj import Proj, network

from preprocess_heightmap import collect_images, pad_world

network.set_network_enabled(False)
ROOT = Path(__file__).resolve().parents[1]
KINDS = ("robinson", "aeqd", "ortho")


def geometry(kind, width, lat, pole):
    # 单位球上的平面范围。罗宾森使用 PROJ 的实际边界，保持横纵比例。
    if kind == "robinson":
        proj = Proj("+proj=robin +R=1")
        rx = proj(180, 0)[0]
        ry = proj(0, 90)[1]
        return proj, rx, ry, round(width * ry / rx)
    if kind == "aeqd":
        center = 90 if pole == "north" else -90
        return Proj(f"+proj=aeqd +lat_0={center} +R=1"), math.pi, math.pi, width
    if kind == "ortho":
        return Proj(f"+proj=ortho +lat_0={lat} +R=1"), 1., 1., width
    raise ValueError(kind)


def project(src, kind, width, lon=0., lat=0., pole="north"):
    h, w = src.shape[:2]
    if w != h * 2:
        raise ValueError("投影输入必须为 2:1")
    proj, rx, ry, height = geometry(kind, width, lat, pole)
    out = np.zeros((height, width, *src.shape[2:]), dtype=src.dtype)
    # 经向跨越日期变更线时两侧连续，纬向在极点截断。
    wrapped = np.concatenate((src[:, -1:], src, src[:, :1]), axis=1)
    xs = ((np.arange(width) + 0.5) * (2 / width) - 1) * rx
    step = max(1, 524288 // width)
    for first in range(0, height, step):
        last = min(first + step, height)
        ys = (1 - (np.arange(first, last) + 0.5) * (2 / height)) * ry
        x, y = np.meshgrid(xs, ys)
        east, north = proj(x, y, inverse=True)
        valid = np.isfinite(east) & np.isfinite(north) & (np.abs(east) <= 180.000001)
        if kind != "robinson":
            valid &= x*x + y*y <= rx*rx
        east[~valid] = north[~valid] = 0
        mx = ((east + lon + 180) % 360 * (w / 360) + 0.5).astype(np.float32)
        my = np.clip((90 - north) * (h / 180) - 0.5, 0, h-1).astype(np.float32)
        tile = cv2.remap(wrapped, mx, my, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
        tile[~valid] = 0
        out[first:last] = tile
    return out


def save_png(path, data):
    ok, buf = cv2.imencode(".png", data)
    if not ok:
        raise OSError(f"PNG 编码失败 {path}")
    path.write_bytes(buf.tobytes())
    print(f"  {path.name}  {data.shape[1]} x {data.shape[0]}  {data.dtype}", flush=True)


def export(path, args):
    src = cv2.imdecode(np.fromfile(path, dtype=np.uint8), cv2.IMREAD_UNCHANGED)
    if src is None or src.dtype not in (np.uint8, np.uint16):
        raise ValueError("需要可读取的 8 位或 16 位整数图片")
    if src.ndim == 3 and src.shape[2] == 4:
        # 透明处按黑色海面合成，避免插值引入隐藏颜色。
        alpha = src[:, :, 3:].astype(np.float32) / np.iinfo(src.dtype).max
        src = np.rint(src[:, :, :3] * alpha).astype(src.dtype)
    h, w = src.shape[:2]
    if max(w + w % 2, 2 * h) + 2 >= 32767:
        raise ValueError("超出 OpenCV 采样范围，母版宽度请控制在 32764 像素以内")
    folder = args.output / path.stem
    folder.mkdir(parents=True, exist_ok=True)
    print(path.name)
    if w != 2 * h:
        src = pad_world(src)
        save_png(folder / "master_2x1.png", src)
    width = args.width or src.shape[1]
    for kind in dict.fromkeys(args.projections):
        name = {"robinson": "Robinson", "aeqd": f"Azimuthal_Equidistant_{args.pole}",
                "ortho": "Orthographic"}[kind]
        if args.lon:
            name += f"_lon{args.lon:g}"
        if kind == "ortho" and args.lat:
            name += f"_lat{args.lat:g}"
        if args.width:
            name += f"_w{width}"
        save_png(folder / (name + ".png"),
                 project(src, kind, width, args.lon, args.lat, args.pole))


def main():
    ap = argparse.ArgumentParser(description="将全球等距圆柱母版导出为多种投影 PNG，非 2:1 图自动居中补黑。")
    ap.add_argument("inputs", nargs="*", type=Path, help="图片或目录，默认读取 heightmaps_output 中的 2:1 母版")
    ap.add_argument("-o", "--output", type=Path, default=ROOT / "projections", help="输出目录")
    ap.add_argument("-p", "--projections", nargs="+", choices=KINDS, default=KINDS,
                    help="robinson 罗宾森，aeqd 极地等距方位，ortho 正射。默认全部")
    ap.add_argument("--lon", type=float, default=0., help="中央经线，东为正，默认 0")
    ap.add_argument("--lat", type=float, default=0., help="正射中心纬度，北为正，默认 0")
    ap.add_argument("--pole", choices=("north","south"), default="north", help="极地中心，默认北极")
    ap.add_argument("--width", type=int, help="输出宽度或圆盘直径，默认同母版宽度")
    args = ap.parse_args()
    if not (-180 <= args.lon <= 180 and -90 <= args.lat <= 90):
        ap.error("经度范围为 -180~180，纬度范围为 -90~90")
    if args.width is not None and not 2 <= args.width <= 32766:
        ap.error("宽度必须在 2~32766 像素之间")
    files = collect_images(args.inputs or [ROOT / "heightmaps_output"])
    seen = set()
    failed = succeeded = 0
    for path in files:
        try:
            if not args.inputs:
                with Image.open(path) as im:
                    if im.width != 2 * im.height:
                        continue
            if path.stem.casefold() in seen:
                raise ValueError("同批输入出现重名，请先改名以免覆盖")
            seen.add(path.stem.casefold())
            export(path, args)
            succeeded += 1
        except Exception as exc:
            print(f"[失败] {path}: {exc}", file=sys.stderr)
            failed += 1
    if not succeeded and not failed:
        ap.error("未找到母版。请先预处理，或将图片拖到一键导出工具上")
    print(f"成功 {succeeded}，失败 {failed}。输出目录 {args.output}")
    return int(bool(failed))


if __name__ == "__main__":
    sys.exit(main())
