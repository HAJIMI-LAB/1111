#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
AI 灰度高程图（Heightmap）批量预处理工具
用途：将 AI 生成的伪灰度/含噪点/有色阶断层的地形图，批量转换为适合
      Azgaar's Fantasy Map Generator 与 QGIS 直接导入的标准单通道纯灰度高程图。

核心处理流程：
1. 自动转为单通道纯灰度（消除 RGB 伪灰度通道差异）
2. 32-bit 浮点高精度轻微高斯平滑（消除 8-bit AI 图像的色阶断层与高频噪点）
3. 按指定阈值将海洋区域压成纯黑（0），并可选对陆地做动态范围拉伸与海岸线羽化
4. 输出 8-bit 单通道 PNG（直接喂给 Azgaar's）以及可选 16-bit PNG（喂给 QGIS 生成无断层等高线）
"""

import argparse
import sys
from pathlib import Path
from typing import Iterable, Tuple

import numpy as np
from PIL import Image, ImageFilter

try:
    import cv2  # type: ignore
    HAS_CV2 = True
except ImportError:
    HAS_CV2 = False

SUPPORTED_EXTS = {".png", ".jpg", ".jpeg", ".webp", ".bmp", ".tif", ".tiff"}


def pad_world(arr: np.ndarray) -> np.ndarray:
    """居中放入最小的 2:1 画布。奇数差值多出的一像素留在右侧或底部。"""
    h, w = arr.shape[:2]
    if w == 2 * h:
        return arr
    height = max(h, (w + 1) // 2)
    top, left = (height - h) // 2, (2 * height - w) // 2
    world = np.zeros((height, 2 * height, *arr.shape[2:]), dtype=arr.dtype)
    world[top:top + h, left:left + w] = arr
    return world


def gaussian_smooth_float(arr: np.ndarray, sigma: float) -> np.ndarray:
    """在 float32 精度下执行高斯平滑，有效消除 8-bit 色阶断层。"""
    if sigma <= 0:
        return arr
    if HAS_CV2:
        # ksize=0 让 OpenCV 根据 sigma 自动计算核大小
        return cv2.GaussianBlur(arr, (0, 0), sigmaX=sigma, sigmaY=sigma, borderType=cv2.BORDER_REPLICATE)
    # 兜底：无 OpenCV 时使用 Pillow 高斯模糊
    pil_f = Image.fromarray(arr, mode="F")
    blurred = pil_f.filter(ImageFilter.GaussianBlur(radius=sigma))
    return np.asarray(blurred, dtype=np.float32)


def process_single_heightmap(
    src_path: Path,
    dst_dir: Path,
    sea_level: float = 38.0,
    blur_sigma: float = 1.2,
    stretch_land: bool = True,
    land_min_value: float = 12.0,
    coast_feather: float = 0.0,
    export_16bit: bool = True,
    resize_wh: Tuple[int, int] | None = None,
    world: bool = True,
) -> Tuple[Path, Path | None]:
    """处理单张高程图并保存结果。"""
    with Image.open(src_path) as img:
        # 16 位灰度保留分数精度，阈值仍以 0~255 为单位。
        high_depth = img.mode.startswith("I;16")
        gray_img = img.convert("F" if high_depth else "L")
        if resize_wh is not None:
            gray_img = gray_img.resize(resize_wh, Image.Resampling.LANCZOS)
        arr = np.asarray(gray_img, dtype=np.float32)
        if high_depth:
            arr = arr / 257.0

    # 2. 浮点高斯平滑，消除 8-bit 色阶断层与微噪点
    smooth = gaussian_smooth_float(arr, blur_sigma)

    # 3. 海洋阈值压成纯黑，陆地平滑映射
    sea_mask = smooth <= sea_level
    result = np.zeros_like(smooth, dtype=np.float32)

    land_mask = ~sea_mask
    if np.any(land_mask):
        land_vals = smooth[land_mask]
        if stretch_land:
            lo = float(sea_level)
            hi = float(np.percentile(land_vals, 99.8))
            if hi <= lo + 1e-3:
                hi = 255.0
            norm = np.clip((land_vals - lo) / (hi - lo), 0.0, 1.0)
            # 可选海岸线轻微过渡，避免硬切台阶
            if coast_feather > 0:
                norm = np.power(norm, 1.0 / (1.0 + coast_feather * 0.1))
            mapped = land_min_value + norm * (255.0 - land_min_value)
            result[land_mask] = mapped
        else:
            result[land_mask] = np.clip(land_vals, 1.0, 255.0)

    # 确保海洋区域严格为纯黑 0
    result[sea_mask] = 0.0

    dst_dir.mkdir(parents=True, exist_ok=True)
    stem = src_path.stem
    if world:
        # 在滤波、拉伸之后补边，保证新增海洋严格为零。
        result = pad_world(result)
        stem += "_2x1"

    # 输出 8-bit 单通道纯灰度 PNG（Azgaar's 直接导入）
    out_8bit = dst_dir / f"{stem}_heightmap_8bit.png"
    arr_8 = np.clip(np.rint(result), 0, 255).astype(np.uint8)
    Image.fromarray(arr_8).save(out_8bit, format="PNG", optimize=True)

    # 可选输出 16-bit 单通道纯灰度 PNG（QGIS 渲染山体阴影与等高线无断层）
    out_16bit = None
    if export_16bit:
        out_16bit = dst_dir / f"{stem}_heightmap_16bit.png"
        arr_16 = np.clip(np.rint(result * 257.0), 0, 65535).astype(np.uint16)
        if HAS_CV2:
            # 用 imencode 兼容中文路径
            ok, buf = cv2.imencode(".png", arr_16)
            if not ok:
                raise OSError("16 位 PNG 编码失败")
            out_16bit.write_bytes(buf.tobytes())
        else:
            Image.fromarray(arr_16).save(out_16bit, format="PNG")

    return out_8bit, out_16bit


def collect_images(inputs: Iterable[Path]) -> list[Path]:
    files: list[Path] = []
    for p in inputs:
        if p.is_file() and p.suffix.lower() in SUPPORTED_EXTS:
            files.append(p)
        elif p.is_dir():
            for child in sorted(p.iterdir()):
                if child.is_file() and child.suffix.lower() in SUPPORTED_EXTS:
                    files.append(child)
    return files


def parse_resize(val: str | None) -> Tuple[int, int] | None:
    if not val:
        return None
    parts = val.lower().replace("*", "x").split("x")
    if len(parts) != 2:
        raise argparse.ArgumentTypeError("尺寸格式应为 宽x高，例如 1920x1080")
    return int(parts[0]), int(parts[1])


def main() -> int:
    parser = argparse.ArgumentParser(
        description="批量预处理 AI 灰度高程图（单通道纯灰度 + 高斯去断层 + 海洋压纯黑），适配 Azgaar's 与 QGIS。"
    )
    parser.add_argument(
        "inputs",
        nargs="*",
        help="输入图片文件或文件夹路径（留空则默认读取脚本上级目录的 heightmaps_input 文件夹）",
    )
    parser.add_argument(
        "-o", "--output",
        default="",
        help="输出目录（默认：heightmaps_output）",
    )
    parser.add_argument(
        "-t", "--sea-level",
        type=float,
        default=38.0,
        help="海洋阈值 0~255（小于等于该值的像素压为纯黑 0，默认 38；Azgaar 默认海平面约 20%% 即 51）",
    )
    parser.add_argument(
        "-b", "--blur",
        type=float,
        default=1.2,
        help="高斯平滑半径 sigma（默认 1.2，设为 0 关闭平滑；建议 0.8~2.5 消除 8-bit 断层）",
    )
    parser.add_argument(
        "--no-stretch",
        action="store_true",
        help="关闭陆地高度动态范围自动拉伸（保留原始灰度值）",
    )
    parser.add_argument(
        "--land-min",
        type=float,
        default=12.0,
        help="陆地最低灰度值（默认 12，确保在 Azgaar 中与纯黑海洋清晰分离）",
    )
    parser.add_argument(
        "--no-16bit",
        action="store_true",
        help="仅输出 8-bit PNG，不额外生成 QGIS 专用的 16-bit PNG",
    )
    parser.add_argument(
        "--resize",
        type=parse_resize,
        default=None,
        help="可选统一缩放分辨率，例如 1920x1080 或 2048x1024",
    )

    parser.add_argument("--keep-size", action="store_true",
                        help="保留处理尺寸及旧文件名，跳过默认的 2:1 居中补黑")
    args = parser.parse_args()
    base_dir = Path(__file__).resolve().parent.parent
    in_paths = [Path(x) for x in args.inputs] if args.inputs else [base_dir / "heightmaps_input"]
    out_dir = Path(args.output) if args.output else (base_dir / "heightmaps_output")

    if not args.inputs:
        in_paths[0].mkdir(parents=True, exist_ok=True)

    images = collect_images(in_paths)
    if not images:
        print(f"[提示] 未找到可处理的图片。请将 AI 灰度图放入：{in_paths[0]}")
        print("       或直接将图片/文件夹拖拽到 工具_批量预处理灰度高程图.bat 图标上。")
        return 0

    backend = "OpenCV + NumPy + Pillow" if HAS_CV2 else "Pillow + NumPy"
    print(f"处理引擎: {backend}")
    print(f"参数设置: 海洋阈值<={args.sea_level} 压纯黑 | 高斯平滑 sigma={args.blur} | 陆地拉伸={not args.no_stretch}")
    print(f"共找到 {len(images)} 张图片，输出目录: {out_dir}\n")

    failed = 0
    for idx, img_path in enumerate(images, 1):
        try:
            out8, out16 = process_single_heightmap(
                src_path=img_path,
                dst_dir=out_dir,
                sea_level=args.sea_level,
                blur_sigma=args.blur,
                stretch_land=not args.no_stretch,
                land_min_value=args.land_min,
                export_16bit=not args.no_16bit,
                resize_wh=args.resize,
                world=not args.keep_size,
            )
            extra = f" + {out16.name}" if out16 else ""
            print(f"[{idx}/{len(images)}] 完成: {img_path.name} -> {out8.name}{extra}")
        except Exception as exc:
            failed += 1
            print(f"[{idx}/{len(images)}] 失败: {img_path.name} ({exc})", file=sys.stderr)

    print(f"\n处理完成，成功 {len(images) - failed}，失败 {failed}")
    return int(bool(failed))


if __name__ == "__main__":
    raise SystemExit(main())
