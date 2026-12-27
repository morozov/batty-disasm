#!/usr/bin/env python3
"""
Compose the page frame of the site from the pieces of the game's border, and the
patterns around it from the game's background tiles.

Every picture is written at one PNG pixel per game pixel.

The frame grows from its corners by whole periods, and a bar in the middle of
each side takes up the rest. The middle of a bar is uniform, so a bar can have
any length. The game's border has no bottom, so the bottom here is its top
upside down.

    frame-corner-{tl,tr,bl,br}.png   32x8, a corner
    frame-band-{tl,tr,bl,br}.png     64x8, the period of a top or bottom half:
                                     a pipe and a bar
    frame-side-{left,right}.png      8x56, the period of a side: a bar over a
                                     pipe
    frame-bar-{top,bottom}.png       40x8, a bar
    frame-bar-{left,right}.png       8x32, a bar
    scenery-{1,2,3,4}.png            16x16, a background tile: its lines are
                                     black, and its areas are transparent

Usage:
    page_frame.py IMAGE OUTDIR --org ORG
"""

import argparse
import os

from PIL import Image, ImageOps
from skoolkit.image import ImageWriter

TOP_PIECES = 0xBFE7         # eight addresses, from left to right
TOP_PIECE_COUNT = 8
LEFT_BAR = 0x6B3F           # each right piece follows its left piece
LEFT_PIPE = 0x6B8F
PIPE_LENGTH = 24            # in a top piece, before the bar starts
BACKGROUND_TILES = 0x8EE0   # four addresses
BACKGROUND_TILE_COUNT = 4

TRANSPARENT = (0, 0, 0, 0)
BLACK = (0, 0, 0, 255)


def zx_palette():
    """Return the 16 Spectrum colors that SkoolKit's images use, as RGBA by
    color number, with the bright ones from 8 up."""
    colors = ImageWriter().colours[1:]          # entry 0 is transparent
    normal, bright = colors[:8], colors[:1] + colors[8:]
    return [tuple(c) + (255,) for c in (*normal, *bright)]


def read_piece(data, org, addr, palette):
    """Return (picture, address after it) for the border piece at ``addr``.

    A piece is its width in bytes, its height, its pixel rows, then the width,
    height and rows of its attributes. Rows run from the bottom up.
    """
    pos = addr - org
    width, height = data[pos], data[pos + 1]
    rows = pos + 2
    cells = rows + width * height
    cell_width, cell_height = data[cells], data[cells + 1]
    if (cell_width, cell_height * 8) != (width, height):
        raise SystemExit(f"page_frame: no border piece at ${addr:04X}")
    attrs = cells + 2
    img = Image.new("RGBA", (width * 8, height))
    for row in range(height):
        for x in range(width * 8):
            attr = data[attrs + row // 8 * width + x // 8]
            is_ink = data[rows + row * width + x // 8] & (0x80 >> x % 8)
            color = (attr if is_ink else attr >> 3) & 7
            img.putpixel((x, height - 1 - row), palette[color + (attr >> 3 & 8)])
    return img, attrs + cell_width * cell_height + org


def join(images, across):
    """Return the images in one row, or in one column."""
    widths, heights = zip(*(img.size for img in images))
    size = (sum(widths), max(heights)) if across else (max(widths), sum(heights))
    joined = Image.new("RGBA", size)
    offset = 0
    for img in images:
        joined.paste(img, (offset, 0) if across else (0, offset))
        offset += img.width if across else img.height
    return joined


def read_words(data, org, addr, count):
    """Return the ``count`` words from ``addr`` on."""
    pos = addr - org
    return [int.from_bytes(data[pos + 2 * i:pos + 2 * i + 2], "little")
            for i in range(count)]


def read_scenery(data, org, addr):
    """Return the background tile at ``addr`` with transparent areas.

    A tile has the layout of a border piece. Its ink is the areas, and its paper
    is the lines.
    """
    pos = addr - org
    width, height = data[pos], data[pos + 1]
    if (width, height) != (2, 16):
        raise SystemExit(f"page_frame: no background tile at ${addr:04X}")
    img = Image.new("RGBA", (width * 8, height), BLACK)
    for row in range(height):
        for x in range(width * 8):
            if data[pos + 2 + row * width + x // 8] & (0x80 >> x % 8):
                img.putpixel((x, height - 1 - row), TRANSPARENT)
    return img


def main():
    parser = argparse.ArgumentParser(description=__doc__.strip().split('\n')[0])
    parser.add_argument('image', help='the program image')
    parser.add_argument('outdir', help='the directory for the PNG files')
    parser.add_argument('--org', required=True, type=lambda s: int(s, 0),
                        help='the address of the image\'s first byte')
    args = parser.parse_args()

    data = open(args.image, "rb").read()
    palette = zx_palette()

    top = [read_piece(data, args.org, addr, palette)[0]
           for addr in read_words(data, args.org, TOP_PIECES, TOP_PIECE_COUNT)]
    pictures = {
        "frame-corner-tl": top[0],
        "frame-band-tl": join(top[1:3], across=True),
        "frame-band-tr": join(top[-3:-1], across=True),
        "frame-corner-tr": top[-1],
    }
    band = pictures["frame-band-tl"]
    pictures["frame-bar-top"] = band.crop((PIPE_LENGTH, 0, *band.size))
    for name in list(pictures):
        below = name.replace("-top", "-bottom").replace("-t", "-b")
        pictures[below] = ImageOps.flip(pictures[name])

    left_bar, right_bar_addr = read_piece(data, args.org, LEFT_BAR, palette)
    left_pipe, right_pipe_addr = read_piece(data, args.org, LEFT_PIPE, palette)
    right_bar = read_piece(data, args.org, right_bar_addr, palette)[0]
    right_pipe = read_piece(data, args.org, right_pipe_addr, palette)[0]
    pictures["frame-bar-left"] = left_bar
    pictures["frame-bar-right"] = right_bar
    pictures["frame-side-left"] = join([left_bar, left_pipe], across=False)
    pictures["frame-side-right"] = join([right_bar, right_pipe], across=False)

    tiles = read_words(data, args.org, BACKGROUND_TILES, BACKGROUND_TILE_COUNT)
    for i, addr in enumerate(tiles, 1):
        pictures[f"scenery-{i}"] = read_scenery(data, args.org, addr)

    for name, img in pictures.items():
        path = os.path.join(args.outdir, f"{name}.png")
        img.save(path)
        print(f"Wrote {path}: {img.width}x{img.height} px")


if __name__ == "__main__":
    main()
