#!/usr/bin/env python3
"""Extract a small, base-game-only Brotato asset set for the native PS3 slice."""

import argparse
import json
import os
import shutil
import struct
import subprocess
import sys
import zipfile


ASSET_MAP = {
    "player/potato.png": "Brotato/entities/units/player/potato.png",
    "player/legs.png": "Brotato/entities/units/player/legs.png",
    "player/highlight.png": "Brotato/entities/units/player/highlight.png",
    "enemy/baby_alien.png": "Brotato/entities/units/enemies/crash_zone/basic/baby_alien/baby_alien.png",
    "enemy/chaser.png": "Brotato/entities/units/enemies/crash_zone/basic/chaser/chaser.png",
    "enemy/bruiser.png": "Brotato/entities/units/enemies/crash_zone/basic/bruiser/bruiser.png",
    "weapon/pistol.png": "Brotato/weapons/ranged/pistol/pistol.png",
    "projectiles/bullet_0000.png": "Brotato/projectiles/bullet/frame0000.png",
    "projectiles/bullet_0001.png": "Brotato/projectiles/bullet/frame0001.png",
    "items/material_ui.png": "Brotato/items/materials/material_ui.png",
    "title/logo.png": "Brotato/ui/menus/title_screen/title_screen_background/ui_logo.png",
    "ui/key_ps_cross.png": "Brotato/ui/menus/global/key_ps_cross.png",
    "ui/key_ps_circle.png": "Brotato/ui/menus/global/key_ps_circle.png",
    "shop/crash_zone_background.png": "Brotato/ui/menus/shop/crash_zone_background.png",
    "shop/coffee.png": "Brotato/items/all/00_base_game/coffee/coffee_icon.png",
    "shop/helmet.png": "Brotato/items/all/00_base_game/helmet/helmet_icon.png",
    "shop/cake.png": "Brotato/items/all/00_base_game/cake/cake_icon.png",
}

TITLE_LAYERS = [
    "Brotato/ui/menus/title_screen/title_screen_background/splash_art_bg.png",
    "Brotato/ui/menus/title_screen/title_screen_background/splash_art_mist_back.png",
    "Brotato/ui/menus/title_screen/title_screen_background/splash_art_mist_mid.png",
    "Brotato/ui/menus/title_screen/title_screen_background/splash_art_brotato.png",
    "Brotato/ui/menus/title_screen/title_screen_background/splash_art_mist_front.png",
    "Brotato/ui/menus/title_screen/title_screen_background/splash_art_post_processing.png",
]

MATERIAL_FRAMES = [
    "Brotato/items/materials/material_{:04d}.png".format(index)
    for index in range(11)
]


def png_size(data):
    if data[:8] != b"\x89PNG\r\n\x1a\n" or len(data) < 24:
        raise ValueError("Expected a PNG file")
    return struct.unpack(">II", data[16:24])


def resolve_ffmpeg(requested):
    candidates = [requested, os.environ.get("FFMPEG"), shutil.which("ffmpeg")]
    candidates.extend([r"C:\ffmpeg\bin\ffmpeg.exe", r"C:\Program Files\ffmpeg\bin\ffmpeg.exe"])
    for candidate in candidates:
        if candidate and os.path.isfile(candidate):
            return candidate
    raise RuntimeError("ffmpeg was not found; pass --ffmpeg with its executable path")


def safe_write(root, relative, data):
    target = os.path.abspath(os.path.join(root, *relative.split("/")))
    if os.path.commonpath([os.path.abspath(root), target]) != os.path.abspath(root):
        raise ValueError("Asset path escaped the output directory")
    parent = os.path.dirname(target)
    if not os.path.isdir(parent):
        os.makedirs(parent)
    with open(target, "wb") as stream:
        stream.write(data)
    return target


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archive", help="Path to Brotato.zip")
    parser.add_argument("--output", default=os.path.join(os.path.dirname(__file__), "..", "content", "USRDIR", "assets", "base"))
    parser.add_argument("--ffmpeg", help="Path to ffmpeg.exe")
    parser.add_argument("--width", type=int, default=1280)
    parser.add_argument("--height", type=int, default=720)
    args = parser.parse_args()

    output = os.path.abspath(args.output)
    project_root = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
    work = os.path.join(project_root, ".asset-work")
    if not os.path.isdir(output):
        os.makedirs(output)
    if not os.path.isdir(work):
        os.makedirs(work)

    mapping = dict(ASSET_MAP)
    mapping.update({
        "items/material_{:04d}.png".format(index): source
        for index, source in enumerate(MATERIAL_FRAMES)
    })
    sources = list(mapping.values()) + TITLE_LAYERS
    if any(any("dlc" in part for part in source.lower().split("/")) for source in sources):
        raise ValueError("The selected asset list must only contain base-game content")

    manifest = {"render_size": [args.width, args.height], "dlc_assets_included": False, "assets": []}
    layer_files = []
    with zipfile.ZipFile(args.archive, "r") as archive:
        names = set(archive.namelist())
        for relative, source in mapping.items():
            if source not in names:
                raise RuntimeError("Missing base-game asset in archive: " + source)
            data = archive.read(source)
            width, height = png_size(data)
            target = safe_write(output, relative, data)
            manifest["assets"].append({
                "path": relative.replace("\\", "/"),
                "source": source,
                "width": width,
                "height": height,
                "bytes": len(data),
                "dlc": False,
            })
        for index, source in enumerate(TITLE_LAYERS):
            if source not in names:
                raise RuntimeError("Missing base-game title layer in archive: " + source)
            filename = os.path.join(work, "title_layer_{:02d}.png".format(index))
            with open(filename, "wb") as stream:
                stream.write(archive.read(source))
            layer_files.append(filename)

    ffmpeg = resolve_ffmpeg(args.ffmpeg)
    output_background = os.path.join(output, "title", "background_720p.png")
    if not os.path.isdir(os.path.dirname(output_background)):
        os.makedirs(os.path.dirname(output_background))
    labels = ["bg", "back", "mid", "potato", "front", "post"]
    filters = []
    for index, label in enumerate(labels):
        filters.append("[{}:v]scale={}:{},format=rgba[{}]".format(index, args.width, args.height, label))
    filters.extend([
        "[bg][back]overlay=0:0:format=auto[l1]",
        "[l1][mid]overlay=0:0:format=auto[l2]",
        "[l2][potato]overlay=0:0:format=auto[l3]",
        "[l3][front]overlay=0:0:format=auto[l4]",
        "[l4][post]overlay=0:0:format=auto,format=rgba[out]",
    ])
    command = [ffmpeg, "-hide_banner", "-loglevel", "error", "-y"]
    for filename in layer_files:
        command.extend(["-i", filename])
    command.extend([
        "-filter_complex", ";".join(filters), "-map", "[out]", "-frames:v", "1", output_background
    ])
    subprocess.check_call(command)
    with open(output_background, "rb") as stream:
        bg_width, bg_height = png_size(stream.read(24))
    manifest["assets"].append({
        "path": "title/background_720p.png",
        "source": TITLE_LAYERS,
        "width": bg_width,
        "height": bg_height,
        "bytes": os.path.getsize(output_background),
        "dlc": False,
        "composited_layers": len(TITLE_LAYERS),
    })

    icon_path = os.path.join(project_root, "content", "ICON0.PNG")
    if not os.path.isdir(os.path.dirname(icon_path)):
        os.makedirs(os.path.dirname(icon_path))
    icon_filter = "scale=320:176:force_original_aspect_ratio=decrease,pad=320:176:(ow-iw)/2:(oh-ih)/2:color=black@0,format=rgba"
    subprocess.check_call([
        ffmpeg, "-hide_banner", "-loglevel", "error", "-y", "-i",
        os.path.join(output, "title", "logo.png"), "-vf", icon_filter,
        "-frames:v", "1", icon_path,
    ])

    manifest_path = os.path.join(output, "manifest.json")
    with open(manifest_path, "w", encoding="utf-8") as stream:
        json.dump(manifest, stream, indent=2, ensure_ascii=False)
        stream.write("\n")
    for filename in layer_files:
        os.remove(filename)
    print("Prepared {} base-game assets at {}x{} in {}".format(len(manifest["assets"]), args.width, args.height, output))


if __name__ == "__main__":
    try:
        main()
    except Exception as error:
        print("Asset preparation failed: {}".format(error), file=sys.stderr)
        sys.exit(1)
