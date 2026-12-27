#!/usr/bin/env python3
"""
Write a game's character font as a TrueType font and a WOFF2 web font.

A glyph is HEIGHT bytes, 8 by default, one byte per pixel row with the top row
first. With --first and --last, the glyph for character code c is at
BASE + c*HEIGHT, the layout of the Spectrum ROM font and of every font a game sets
through CHARS. With --chars, the glyphs are in an order of the game's own: BASE is
the address of the first glyph, and TEXT holds the character that each glyph
draws, in that order. If TEXT holds a letter in one case only, both cases draw it.

Each set pixel becomes one square of the outline, so the font draws the game's
characters pixel for pixel at any multiple of 8 px. With --double-height each
set pixel becomes one rectangle twice as tall. The character width and advance
stay the same.

Each glyph advances 8 px. With --proportional, a glyph starts at its leftmost set
column and advances one pixel past its rightmost one, 8 px at most. A blank glyph
advances 8 px.

Both files are byte-identical across runs.

Usage:
    font.py IMAGE --org ORG --base BASE (--first CODE --last CODE | --chars TEXT)
                  --family NAME [--id ID] [--height HEIGHT] [--double-height]
                  [--proportional] --out STEM
"""

import argparse

from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib import TTFont
from fontTools.ttLib.woff2 import WOFF2FlavorData

PIXEL = 128                 # font units per glyph pixel
UNITS_PER_EM = 8 * PIXEL    # 1024: an 8x8 cell fills the em square


def char_positions(chars):
    """Return {code: glyph position} for the characters of a font in glyph order.

    A letter in one case only stands for both cases.
    """
    positions = {ord(char): i for i, char in enumerate(chars)}
    for i, char in enumerate(chars):
        for other in (char.lower(), char.upper()):
            if len(other) == 1:
                positions.setdefault(ord(other), i)
    return positions


def read_glyphs(image, org, base, positions, height):
    """Return {code: ``height`` bytes} from the program image, for {code: glyph position}."""
    data = open(image, "rb").read()
    glyphs = {}
    for code, position in positions.items():
        off = base - org + position * height
        if off < 0 or off + height > len(data):
            raise SystemExit(f"font: glyph {code:#04x} is outside {image}")
        glyphs[code] = data[off:off + height]
    return glyphs


def glyph_name(code):
    return f"u{code:04X}"


def ink_columns(rows):
    """Return (leftmost, rightmost) set column of ``rows``, or None for a blank glyph."""
    columns = [col for col in range(8) if any(byte & (0x80 >> col) for byte in rows)]
    return (columns[0], columns[-1]) if columns else None


def build_outline(rows, double_height=False, left=0):
    """Return a TrueType glyph with one clockwise rectangle per set bit of ``rows``,
    one byte per pixel row with the top row first. Column ``left`` is drawn at x = 0."""
    pen = TTGlyphPen(None)
    height = 2 if double_height else 1
    for r, byte in enumerate(rows):
        y_top = (len(rows) - r) * PIXEL * height
        y_bot = (len(rows) - r - 1) * PIXEL * height
        for col in range(8):
            if byte & (1 << (7 - col)):
                x0 = (col - left) * PIXEL
                x1 = (col - left + 1) * PIXEL
                pen.moveTo((x0, y_top))
                pen.lineTo((x1, y_top))
                pen.lineTo((x1, y_bot))
                pen.lineTo((x0, y_bot))
                pen.closePath()
    return pen.glyph()


def main():
    parser = argparse.ArgumentParser(description=__doc__.strip().split('\n')[0])
    parser.add_argument('image', help='the program image')
    parser.add_argument('--org', required=True, type=lambda s: int(s, 0),
                        help='the address of the image\'s first byte')
    parser.add_argument('--base', required=True, type=lambda s: int(s, 0),
                        help='the address the glyph of code 0 would sit at, '
                             'or with --chars the address of the first glyph')
    parser.add_argument('--first', type=lambda s: int(s, 0),
                        help='the first character code to emit')
    parser.add_argument('--last', type=lambda s: int(s, 0),
                        help='the last character code to emit')
    parser.add_argument('--chars', metavar='TEXT',
                        help='the characters that the glyphs draw, in glyph order')
    parser.add_argument('--height', default=8, type=lambda s: int(s, 0),
                        help='the pixel rows of a glyph (default: 8)')
    parser.add_argument('--family', required=True, help='the font family name')
    parser.add_argument('--id', default=None,
                        help='the unique font identifier (default: FAMILY)')
    parser.add_argument('--double-height', action='store_true',
                        help='draw each glyph row twice as tall, at the same width')
    parser.add_argument('--proportional', action='store_true',
                        help='advance each glyph by the width it draws')
    parser.add_argument('--out', required=True,
                        help='output stem; writes STEM.ttf and STEM.woff2')
    args = parser.parse_args()

    if args.height < 1:
        parser.error('--height must be at least 1')
    if args.chars is not None:
        if args.first is not None or args.last is not None:
            parser.error('--chars takes no --first or --last')
        if not args.chars:
            parser.error('--chars is empty')
        if len(set(args.chars)) != len(args.chars):
            parser.error('--chars must name each character once')
        positions = char_positions(args.chars)
    else:
        if args.first is None or args.last is None:
            parser.error('give --first and --last, or --chars')
        if args.first > args.last:
            parser.error('--first must not be above --last')
        positions = {code: code for code in range(args.first, args.last + 1)}

    src_glyphs = read_glyphs(args.image, args.org, args.base, positions, args.height)

    fb = FontBuilder(UNITS_PER_EM, isTTF=True)

    names = [glyph_name(c) for c in sorted(src_glyphs)]
    glyph_order = [".notdef"] + names
    fb.setupGlyphOrder(glyph_order)
    fb.setupCharacterMap({c: glyph_name(c) for c in src_glyphs})

    glyphs = {".notdef": TTGlyphPen(None).glyph()}
    metrics = {".notdef": (8 * PIXEL, 0)}
    for code, rows in src_glyphs.items():
        left, advance = 0, 8
        ink = ink_columns(rows) or (0, 0)
        if args.proportional and any(rows):
            left = ink[0]
            advance = min(ink[1] - left + 2, 8)
        glyphs[glyph_name(code)] = build_outline(rows, args.double_height, left)
        metrics[glyph_name(code)] = (advance * PIXEL, (ink[0] - left) * PIXEL)
    fb.setupGlyf(glyphs)
    fb.setupHorizontalMetrics(metrics)
    ascent = args.height * PIXEL * (2 if args.double_height else 1)
    fb.setupHorizontalHeader(ascent=ascent, descent=0)

    # Fixed timestamps keep the output byte-identical across runs.
    fb.setupHead(created=0, modified=0, unitsPerEm=UNITS_PER_EM)

    family = args.family
    fb.setupNameTable({
        "familyName": family,
        "styleName": "Regular",
        "uniqueFontIdentifier": args.id or family,
        "fullName": family,
        "psName": family.replace(" ", "") + "-Regular",
        "version": "1.0",
    })
    fb.setupOS2(sTypoAscender=ascent, sTypoDescender=0,
                usWinAscent=ascent, usWinDescent=0)
    fb.setupPost(keepGlyphNames=False)

    ttf_path = args.out + ".ttf"
    fb.save(ttf_path)

    # recalcTimestamp=False: saving would otherwise set head.modified to the current time.
    ttf = TTFont(ttf_path, recalcTimestamp=False)
    ttf.flavor = "woff2"
    # Untransformed: the glyf transform's output depends on PYTHONHASHSEED.
    ttf.flavorData = WOFF2FlavorData(transformedTables=[])
    ttf.save(args.out + ".woff2")

    first, last = min(src_glyphs), max(src_glyphs)
    print(f"Emitted {len(src_glyphs)} glyphs, "
          f"codes {first}..{last} (${first:02X}..${last:02X})")


if __name__ == "__main__":
    main()
