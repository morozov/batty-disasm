#!/usr/bin/env python3
"""Render the pictures of the rounds page from the program image.

Usage: render_rounds.py IMAGE OUTDIR

IMAGE is the program from $4000. OUTDIR gets:

  round-01.png to round-15.png   the playfield of each layout, with every magnet
                                 on, three lives and the scores of a new game
  brick-01.png and so on         one brick of each kind that a layout holds
  path-under-on.png and so on    the path of a ball past a magnet
"""
import os
import sys

from PIL import Image

from skoolkit import ROM48, CSimulator, read_bin_file
from skoolkit.simulator import Simulator
from skoolkit.simutils import from_memory

from batty_rounds import BRIGHT, COLUMNS, LAYOUT_MAGNETS, ROWS, Program, layouts

SCALE = 2
WIDTH, HEIGHT = 256, 192

STARTUP, MENU = 0x6800, 0xB9E8
PUT_BACK_BRICKS, DRAW_PLAYFIELD = 0xBE54, 0xBE8B
SHOW_PIXELS, SHOW_COLORS = 0xBDCF, 0xBDF6
MOVE_BALL, SET_BUFFER_ADDRESS, DRAW_OBJECT = 0xA27E, 0xB684, 0x9910
LIVES, LAYOUT = 0xB7E8, 0xB7EA
START_LIVES = 0xBA11           # operand
SERVE_SPEED = 0xB870           # operand
MAGNET_STAYS_ON = 0x8D97       # JR C: a random bit decides
BALL = 0x9AD0
BRICK_PICTURE = 0xAEFF


class Game:
    """The game in the simulator, stopped before its menu."""

    STOP, STACK = 0x5B00, 0x5FF0
    FREE = 0x6100              # the bricks of player 2, unused with one player

    def __init__(self, program):
        memory = list(read_bin_file(ROM48)) + list(program.data)
        memory += [0] * (0x10000 - len(memory))
        self.simulator = from_memory(CSimulator or Simulator, memory)
        self.memory = self.simulator.memory
        self.simulator.run(STARTUP, MENU)
        self.memory[LIVES] = self.memory[START_LIVES]

    def call(self, routine, ix=0):
        self.memory[self.STACK:self.STACK + 2] = (self.STOP & 255, self.STOP >> 8)
        registers = self.simulator.registers
        registers[12] = self.STACK                      # SP
        registers[8], registers[9] = ix >> 8, ix & 255  # IX
        self.simulator.run(routine, self.STOP)

    def draw_playfield(self, layout, magnets_on=True):
        """Draw a layout in the screen buffer, with its magnets all on or all off."""
        self.memory[LAYOUT] = layout.index
        # JR, or a jump to the next instruction
        self.memory[MAGNET_STAYS_ON:MAGNET_STAYS_ON + 2] = (0x18, 7 if magnets_on else 0)
        self.call(PUT_BACK_BRICKS)
        self.call(DRAW_PLAYFIELD)

    def draw_lone_magnet(self, layout, magnet, on):
        """Draw a playfield on the background of a layout, with one magnet and
        no bricks."""
        self.memory[layout.address:layout.address + ROWS * COLUMNS] = [0xC0] * (ROWS * COLUMNS)
        self.memory[self.FREE:self.FREE + 3] = (1, *magnet)
        entry = LAYOUT_MAGNETS + 2 * layout.index
        self.memory[entry:entry + 2] = (self.FREE & 255, self.FREE >> 8)
        self.draw_playfield(layout, on)

    def draw_ball_path(self, x, y, heading, passes, step):
        """Move ball 1 past the magnet at the speed of a serve, and draw it at
        the start and after every step passes."""
        frame = x % 8          # the copy of the sprite at this shift
        self.memory[BALL + 1:BALL + 8] = (frame, x, 0, y, 0, heading, self.memory[SERVE_SPEED])
        for i in range(passes + 1):
            if i:
                self.call(MOVE_BALL, BALL)
            if i % step == 0:
                self.call(SET_BUFFER_ADDRESS, BALL)
                self.call(DRAW_OBJECT, BALL)

    def image(self, box=(0, 0, WIDTH, HEIGHT), scale=SCALE):
        """Return the image of a box: left, top, right and bottom in pixels."""
        self.call(SHOW_PIXELS)
        self.call(SHOW_COLORS)
        img = Image.new('RGB', (WIDTH, HEIGHT))
        img.putdata([self.color(x, y) for y in range(HEIGHT) for x in range(WIDTH)])
        img = img.crop(box)
        return img.resize((img.width * scale, img.height * scale), Image.NEAREST)

    def color(self, x, y):
        row = 0x4000 | (y & 0xC0) << 5 | (y & 7) << 8 | (y & 0x38) << 2
        attr = self.memory[0x5800 + y // 8 * 32 + x // 8]
        return cell_rgb(attr, self.memory[row + x // 8] >> 7 - x % 8 & 1)


def cell_rgb(attr, lit):
    """Return the RGB triplet of the ink or the paper of an attribute."""
    index = attr & 7 if lit else attr >> 3 & 7
    value = 0xFF if attr & BRIGHT else 0xCD
    return tuple(value if index & bit else 0 for bit in (2, 4, 1))


def brick_swatch(program, color):
    """Return the image of one brick without its black line."""
    img = Image.new('RGB', (15, 7))
    for y in range(7):
        row = int.from_bytes(program.span(BRICK_PICTURE + 2 * y, 2), 'big')
        for x in range(15):
            img.putpixel((x, y), cell_rgb(color, row >> 15 - x & 1))
    return img.resize((15 * SCALE, 7 * SCALE), Image.NEAREST)


# The magnet of the example pictures.
EXAMPLE_MAGNET = (116, 92)
PATH_BOX = (72, 72, 184, 136)
PASSES_BETWEEN_BALLS = 3
# Start, heading and passes of the ball for each path. Every path crosses the
# picture.
PATHS = {'under': (75, 124, 60, 36), 'over': (75, 82, 4, 36)}


def main():
    if len(sys.argv) != 3:
        raise SystemExit('usage: render_rounds.py IMAGE OUTDIR')
    program, outdir = Program(sys.argv[1]), sys.argv[2]
    os.makedirs(outdir, exist_ok=True)

    def save(img, name):
        img.save(os.path.join(outdir, name + '.png'))

    rounds = layouts(program)
    game = Game(program)
    for layout in rounds:
        game.draw_playfield(layout)
        save(game.image(), f'round-{layout.number:02d}')
    colors = {brick.kind: brick.color for layout in rounds for brick in layout.bricks}
    for kind, color in colors.items():
        save(brick_swatch(program, color), f'brick-{kind:02d}')
    for state in ('on', 'off'):
        for name, path in PATHS.items():
            game = Game(program)
            game.draw_lone_magnet(rounds[0], EXAMPLE_MAGNET, state == 'on')
            game.draw_ball_path(*path, PASSES_BETWEEN_BALLS)
            save(game.image(PATH_BOX, 3), f'path-{name}-{state}')


if __name__ == '__main__':
    main()
