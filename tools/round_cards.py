#!/usr/bin/env python3
"""Write the generated parts of the rounds page as a ref file.

Usage: round_cards.py IMAGE REF

IMAGE is the program from $4000. REF gets the sections RoundPrizes, a table of
the prizes by round, and RoundCards, one card per layout.
"""
import sys
from collections import Counter

from batty_rounds import (LAYOUT_COUNT, Program, color_name, early_rounds,
                          layouts, prize_places)

IMAGES = 'images/rounds'


def swatches(bricks):
    colors = {brick.kind: brick.color for brick in bricks}
    counts = Counter(brick.kind for brick in bricks)
    items = ''.join(
        f'<span class="round-brick"><img src="{IMAGES}/brick-{kind:02d}.png" '
        f'alt="{color_name(colors[kind])}" width="30" height="14" />&#215;{counts[kind]}</span>'
        for kind in sorted(counts))
    return f'<span class="round-bricks">{items}</span>'


def facts(layout):
    """Return the labels and values of a card."""
    rows = []
    for label, hits in (('One hit', 1), ('Two hits', 2), ('Unbreakable', 0)):
        bricks = [brick for brick in layout.bricks if brick.hits == hits]
        if bricks:
            rows.append((label, swatches(bricks)))
    return rows


def card(layout):
    number = layout.number
    runs = ', '.join(str(number + LAYOUT_COUNT * i) for i in range(3))
    lines = [
        f'<div class="round-card" id="layout-{number}">',
        f'<div class="round-head"><h3>#R${layout.address:04X}(Layout {number})</h3>'
        f'<div class="round-numbers">Rounds {runs} and so on</div></div>',
        f'<img class="round-field" src="{IMAGES}/round-{number:02d}.png" '
        f'alt="Playfield of layout {number}" width="512" height="384" />',
        '<dl class="round-facts">',
    ]
    lines += [f'<dt>{label}</dt><dd>{value}</dd>' for label, value in facts(layout)]
    lines += ['</dl>', '</div>']
    return lines


def prize_table(program):
    last = early_rounds(program)
    lines = ['#TABLE(default,,centre,centre)',
             f'{{ =h Prize | =h Rounds 1 to {last} | =h From round {last + 1} }}']
    lines += [f'{{ {name} | {early or "–"} | {late or "–"} }}'
              for name, early, late in prize_places(program)]
    return lines + ['TABLE#']


def main():
    if len(sys.argv) != 3:
        raise SystemExit('usage: round_cards.py IMAGE REF')
    program = Program(sys.argv[1])
    lines = ['[RoundPrizes]', *prize_table(program), '', '[RoundCards]', '<div class="round-grid">']
    for layout in layouts(program):
        lines += card(layout)
    lines.append('</div>')
    with open(sys.argv[2], 'w') as f:
        f.write('\n'.join(lines) + '\n')


if __name__ == '__main__':
    main()
