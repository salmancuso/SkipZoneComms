#!/usr/bin/env python3
"""
check_store_assets.py  (SkipZone Comms, created 2026-12-09)

Two jobs, plain functions only:
  1. --convert : turn the Gemini JPEGs into PNGs (RGB, no alpha). Originals are never touched.
  2. (default) : check every upload-ready image under marketing/ against App Store specs:
                 exact size, aspect, PNG format, no transparency, and set consistency.

Run on the Mac:
  /Users/smancuso/salPython3/bin/python marketing/check_store_assets.py --convert
  /Users/smancuso/salPython3/bin/python marketing/check_store_assets.py
  /Users/smancuso/salPython3/bin/python marketing/check_store_assets.py --resize   (ADDED 2026-12-09)
    --resize : raw/iphone -> final/iphone-6.3 (1206 x 2622), raw/ipad -> final/ipad-13 (2048 x 2732)

Needs Pillow:  /Users/smancuso/salPython3/bin/pip install pillow

SPEC SOURCES (verify in App Store Connect before uploading; web pages disagree in places):
  - Apple "App Store asset best practices" PDF (Sal, 2026-12-09): names the header, search results,
    screenshots and icon, but gives NO pixel sizes. It links to the spec pages.
  - Screenshot sizes: Apple Screenshot specifications page, as reported by search results 2026-12-09.
  - Header / search results sizes: third-party guides only (StoreGlaze, ScreenshotBro, NeoAds). Not
    confirmed on an Apple page yet.
"""

from __future__ import annotations

import argparse
import logging
import sys
from pathlib import Path

from PIL import Image

# ---------------------------------------------------------------------------
# Paths
# ---------------------------------------------------------------------------
MARKETING_DIR: Path = Path(__file__).resolve().parent
REPORT_FILE: Path = MARKETING_DIR / "asset-check-report.txt"

# ---------------------------------------------------------------------------
# Job 1: JPEG -> PNG conversions (source, destination, color mode)
#   "rgb"  = keep color, drop any alpha
#   "gray" = fully desaturate (Tinted icon), saved as RGB with equal channels
# ---------------------------------------------------------------------------
CONVERSIONS: list[tuple[str, str, str]] = [
    ("icon/gemini/iconRegular.jpeg", "icon/final/AppIcon-Any.png", "rgb"),
    ("icon/gemini/iconDark.jpeg", "icon/final/AppIcon-Dark.png", "rgb"),
    ("icon/gemini/iconGreyscale.jpeg", "icon/final/AppIcon-Tinted.png", "gray"),
    ("header/sphereHeader.jpeg", "header/sphereHeader.png", "rgb"),
    ("screenshots/backgrounds/WaveformBackground.jpeg", "screenshots/backgrounds/WaveformBackground.png", "rgb"),
]

# ---------------------------------------------------------------------------
# Job 2: specs. Each rule = one folder of upload-ready images.
#   sizes      : exact (width, height) list that App Store Connect accepts
#   ratio_range: for "any exact size of this ratio between min and max" assets
#   landscape  : also accept each size rotated
#   required   : True = FAIL if the folder is empty; False = INFO only
#   count      : (min, max) number of files allowed in the set
# ---------------------------------------------------------------------------
SPECS: dict[str, dict] = {
    "icon/final": {
        "label": "App icon (Any / Dark / Tinted)",
        "sizes": [(1024, 1024)],
        "landscape": False,
        "required": True,
        "count": (1, 3),
    },
    "header/final": {
        "label": "Product page header (iOS 27+, 21:9)",
        "sizes": [(3840, 1646)],
        "landscape": False,
        "required": False,
        "count": (1, 1),
    },
    "search/final": {
        "label": "Search results asset (iOS 27+, 3:2)",
        "ratio_range": {"ratio": (3, 2), "min": (1920, 1280), "max": (3840, 2560)},
        "landscape": False,
        "required": False,
        "count": (1, 1),
    },
    "screenshots/final/iphone-6.3": {
        "label": "iPhone 6.3in screenshots (REQUIRED set)",
        "sizes": [(1206, 2622), (1179, 2556)],
        "landscape": True,
        "required": True,
        "count": (1, 10),
    },
    "screenshots/final/iphone-6.9": {
        "label": "iPhone 6.9in screenshots (optional set)",
        "sizes": [(1320, 2868), (1290, 2796), (1260, 2736)],
        "landscape": True,
        "required": False,
        "count": (1, 10),
    },
    "screenshots/final/ipad-13": {
        "label": "iPad 13in screenshots (required; app runs on iPad)",
        "sizes": [(2064, 2752), (2048, 2732)],
        "landscape": True,
        "required": True,
        "count": (1, 10),
    },
}

IMAGE_SUFFIXES: set[str] = {".png", ".jpg", ".jpeg"}

# ---------------------------------------------------------------------------
# ADDED 2026-12-09 (Sal OK'd): Job 3, --resize raw screenshots into upload sets.
#   (raw folder, final folder, target size in PORTRAIT). Landscape sources get the
#   target rotated automatically. Originals are never touched; outputs never overwrite.
# ---------------------------------------------------------------------------
RESIZE_JOBS: list[tuple[str, str, tuple[int, int]]] = [
    ("screenshots/raw/iphone", "screenshots/final/iphone-6.3", (1206, 2622)),
    ("screenshots/raw/ipad", "screenshots/final/ipad-13", (2048, 2732)),
]
CROP_WARN_PERCENT: float = 3.0  # warn if more than this much of the image is cropped away

log = logging.getLogger("store_assets")


# ===========================================================================
# Job 1 functions
# ===========================================================================
def convert_one(src: Path, dst: Path, mode: str) -> None:
    """Convert one JPEG to PNG. Skips if the PNG already exists (never overwrites)."""
    if not src.exists():
        log.warning("SKIP  %s (source not found)", src.relative_to(MARKETING_DIR))
        return
    if dst.exists():
        log.info("SKIP  %s (already exists; delete it to redo)", dst.relative_to(MARKETING_DIR))
        return

    dst.parent.mkdir(parents=True, exist_ok=True)
    with Image.open(src) as im:
        if mode == "gray":
            out = im.convert("L").convert("RGB")  # pure gray, still RGB for Xcode
        else:
            out = im.convert("RGB")  # drops alpha if there was any
        out.save(dst, format="PNG", optimize=True)
    log.info("PNG   %s -> %s", src.relative_to(MARKETING_DIR), dst.relative_to(MARKETING_DIR))


def run_conversions() -> None:
    log.info("=== Converting JPEG to PNG ===")
    for src_rel, dst_rel, mode in CONVERSIONS:
        convert_one(MARKETING_DIR / src_rel, MARKETING_DIR / dst_rel, mode)


# ===========================================================================
# Job 2 functions
# ===========================================================================
def allowed_sizes(spec: dict) -> list[tuple[int, int]]:
    """Exact sizes for a rule, plus rotated versions when landscape is allowed."""
    sizes = list(spec.get("sizes", []))
    if spec.get("landscape"):
        sizes += [(h, w) for (w, h) in sizes if (h, w) not in sizes]
    return sizes


def size_ok(spec: dict, w: int, h: int) -> tuple[bool, str]:
    """Return (ok, explanation) for one image size against one rule."""
    if "ratio_range" in spec:
        rr = spec["ratio_range"]
        rw, rh = rr["ratio"]
        (min_w, min_h), (max_w, max_h) = rr["min"], rr["max"]
        exact_ratio = w * rh == h * rw
        in_range = min_w <= w <= max_w and min_h <= h <= max_h
        if exact_ratio and in_range:
            return True, f"{w}x{h} is an exact {rw}:{rh} size in range"
        return False, (f"{w}x{h} needs an exact {rw}:{rh} size from "
                       f"{min_w}x{min_h} to {max_w}x{max_h}")
    sizes = allowed_sizes(spec)
    if (w, h) in sizes:
        return True, f"{w}x{h} accepted"
    wanted = ", ".join(f"{a}x{b}" for a, b in sizes)
    return False, f"{w}x{h} not accepted (wanted {wanted})"


def has_transparency(im: Image.Image) -> bool:
    """True if the image carries an alpha channel or a transparent palette entry."""
    if im.mode in ("RGBA", "LA", "PA"):
        return True
    if im.mode == "P" and "transparency" in im.info:
        return True
    return False


def check_image(path: Path, spec: dict) -> list[tuple[str, str]]:
    """Check one file. Returns a list of (level, message); level is PASS, WARN or FAIL."""
    results: list[tuple[str, str]] = []
    try:
        with Image.open(path) as im:
            im.load()
            w, h = im.size
            fmt = im.format
            mode = im.mode
            transparent = has_transparency(im)
            icc = im.info.get("icc_profile")
    except Exception as exc:  # unreadable or not an image
        return [("FAIL", f"cannot open image ({exc})")]

    ok, why = size_ok(spec, w, h)
    results.append(("PASS" if ok else "FAIL", why))

    results.append(("PASS", "PNG") if fmt == "PNG"
                   else ("FAIL", f"format is {fmt}; Sal wants PNG for every upload"))

    if transparent:
        results.append(("FAIL", f"has transparency (mode {mode}); App Store wants no alpha"))
    elif mode not in ("RGB", "L"):
        results.append(("WARN", f"color mode {mode}; RGB is safest"))
    else:
        results.append(("PASS", f"no alpha (mode {mode})"))

    if icc is None:
        results.append(("WARN", "no color profile embedded (treated as sRGB; usually fine)"))

    return results


def list_images(folder: Path) -> list[Path]:
    if not folder.is_dir():
        return []
    return sorted(p for p in folder.iterdir()
                  if p.is_file() and p.suffix.lower() in IMAGE_SUFFIXES)


def check_set(rel_folder: str, spec: dict) -> list[str]:
    """Check one folder (one upload set). Returns report lines; logs as it goes."""
    lines: list[str] = []
    folder = MARKETING_DIR / rel_folder
    files = list_images(folder)
    header = f"--- {spec['label']}  [{rel_folder}] ---"
    lines.append(header)

    if not files:
        level = "FAIL" if spec["required"] else "INFO"
        lines.append(f"  {level}  no images yet")
        return lines

    lo, hi = spec["count"]
    if not lo <= len(files) <= hi:
        lines.append(f"  FAIL  {len(files)} files; this set allows {lo} to {hi}")

    sizes_seen: set[tuple[int, int]] = set()
    for path in files:
        lines.append(f"  {path.name}")
        for level, msg in check_image(path, spec):
            lines.append(f"    {level}  {msg}")
        try:
            with Image.open(path) as im:
                sizes_seen.add(im.size)
        except Exception:
            pass

    # Consistency: one set should be one size and one orientation
    if len(sizes_seen) > 1:
        seen = ", ".join(f"{w}x{h}" for w, h in sorted(sizes_seen))
        lines.append(f"  WARN  mixed sizes in one set ({seen}); keep every image the same size")
    orientations = {"portrait" if h > w else "landscape" if w > h else "square"
                    for w, h in sizes_seen}
    if len(orientations) > 1:
        lines.append(f"  WARN  mixed orientations ({', '.join(sorted(orientations))})")

    return lines


def check_cross_sets() -> list[str]:
    """Consistency between sets (e.g. both iPhone sets tell the same story)."""
    lines: list[str] = ["--- Cross-set consistency ---"]
    a = list_images(MARKETING_DIR / "screenshots/final/iphone-6.3")
    b = list_images(MARKETING_DIR / "screenshots/final/iphone-6.9")
    if a and b and len(a) != len(b):
        lines.append(f"  WARN  iPhone 6.3 has {len(a)} screenshots, 6.9 has {len(b)}; usually the same story")
    icons = {p.stem for p in list_images(MARKETING_DIR / "icon/final")}
    for needed in ("AppIcon-Any", "AppIcon-Dark", "AppIcon-Tinted"):
        if needed not in icons:
            level = "FAIL" if needed == "AppIcon-Any" else "INFO"
            lines.append(f"  {level}  icon/final/{needed}.png missing")
    if len(lines) == 1:
        lines.append("  PASS  nothing to flag")
    return lines


def run_checks() -> int:
    """Run every check, write the report, return the number of FAILs."""
    all_lines: list[str] = ["SkipZone Comms App Store asset check", ""]
    for rel_folder, spec in SPECS.items():
        all_lines += check_set(rel_folder, spec)
        all_lines.append("")
    all_lines += check_cross_sets()

    fails = sum(1 for ln in all_lines if ln.strip().startswith("FAIL"))
    warns = sum(1 for ln in all_lines if ln.strip().startswith("WARN"))
    all_lines += ["", f"Summary: {fails} FAIL, {warns} WARN",
                  "Specs: verify against App Store Connect before upload."]

    for ln in all_lines:
        log.info(ln)
    REPORT_FILE.write_text("\n".join(all_lines) + "\n", encoding="utf-8")
    log.info("Report saved: %s", REPORT_FILE)
    return fails


# ===========================================================================
# ADDED 2026-12-09: Job 3 functions (--resize)
# ===========================================================================
def resize_one(src: Path, dst: Path, target_portrait: tuple[int, int]) -> None:
    """Scale one screenshot to fill the target size, center-crop the tiny excess, save PNG RGB."""
    if dst.exists():
        log.info("SKIP  %s (already exists; delete it to redo)", dst.relative_to(MARKETING_DIR))
        return
    with Image.open(src) as im:
        im.load()
        src_w, src_h = im.size
        tw, th = target_portrait
        if src_w > src_h:  # landscape source -> landscape target
            tw, th = th, tw

        # Scale so the image covers the whole target, then crop the overflow equally.
        scale = max(tw / src_w, th / src_h)
        new_w, new_h = round(src_w * scale), round(src_h * scale)
        scaled = im.convert("RGB").resize((new_w, new_h), Image.Resampling.LANCZOS)
        left, top = (new_w - tw) // 2, (new_h - th) // 2
        out = scaled.crop((left, top, left + tw, top + th))

        cropped_pct = 100.0 * (1 - (tw * th) / (new_w * new_h))
        dst.parent.mkdir(parents=True, exist_ok=True)
        icc = im.info.get("icc_profile")  # keep the device color profile (Display P3) so colors don't shift
        if icc:
            out.save(dst, format="PNG", optimize=True, icc_profile=icc)
        else:
            out.save(dst, format="PNG", optimize=True)

    log.info("SIZE  %s %dx%d -> %s %dx%d (%.1f%% cropped)",
             src.relative_to(MARKETING_DIR), src_w, src_h,
             dst.relative_to(MARKETING_DIR), tw, th, cropped_pct)
    if scale > 1.0:
        log.warning("WARN  %s was enlarged %.2fx; check it still looks sharp", src.name, scale)
    if cropped_pct > CROP_WARN_PERCENT:
        log.warning("WARN  %s lost %.1f%% to cropping; it may be from a different device", src.name, cropped_pct)


def run_resizes() -> None:
    log.info("=== Resizing raw screenshots into upload sets ===")
    for raw_rel, final_rel, target in RESIZE_JOBS:
        files = list_images(MARKETING_DIR / raw_rel)
        if not files:
            log.info("SKIP  %s (no screenshots yet)", raw_rel)
            continue
        for src in files:
            resize_one(src, MARKETING_DIR / final_rel / f"{src.stem}.png", target)


def main() -> None:
    logging.basicConfig(level=logging.INFO, format="%(message)s")
    parser = argparse.ArgumentParser(description="Convert and check App Store artwork.")
    parser.add_argument("--convert", action="store_true",
                        help="convert the Gemini JPEGs to PNG first, then check")
    parser.add_argument("--resize", action="store_true",  # ADDED 2026-12-09
                        help="resize raw screenshots into the upload sets first, then check")
    args = parser.parse_args()

    if args.convert:
        run_conversions()
        log.info("")
    if args.resize:  # ADDED 2026-12-09
        run_resizes()
        log.info("")
    fails = run_checks()
    sys.exit(1 if fails else 0)


if __name__ == "__main__":
    main()
