#!/usr/bin/env python3
"""
Render the moving pictures of the site by running the game's own code.

Each scene sets up the objects of a round, runs the game pass by pass in
SkoolKit's simulator and takes the screen after each pass. A clip is an animated
PNG that shows one pass per 1/50 s, which is the time a pass takes when it waits
for the frame interrupt. The loop of the sparks has no such wait, so its clip
takes the run time of each turn from the simulator.

The addresses come from the labels of the control file CTL. An address in the
middle of a routine has no label and stands here as a number.

Usage:
    render_clips.py IMAGE CTL OUTDIR --org ORG
"""

import argparse
import os
import re

from PIL import Image
from skoolkit import CCMIOSimulator, CSimulator, ROM48, read_bin_file
from skoolkit.cmiosimulator import CMIOSimulator
from skoolkit.image import ImageWriter
from skoolkit.simulator import Simulator
from skoolkit.simutils import T, from_memory

SCALE = 2
FRAME_TIME = 20                 # ms from one frame interrupt to the next
CLOCK = 3500                    # T-states per ms
LAST_FRAME_TIME = 1200          # ms before a clip starts again
TRANSPARENT, BLACK, WHITE = 16, 0, 15           # palette entries
STACK = 0x6000

PLAYFIELD_SHOWN, BRICKS_COUNTED = 0xBA61, 0xBE6D
CONTROLS_READ, OBJECTS_MOVED = 0xBA92, 0xBAED
ROCKET_PASS_END, SPARKS_PASS_END, SHIMMER_FRAME_END = 0xBBD6, 0xBD26, 0xB790
PRIZE_SPAWNED, ALIEN_SPAWNED = 0x9E49, 0x9F26
SHIMMER_FRAMES = 8
DOTS_AT_ENDS = 10
PRIZE_PLACES = 16

# An EI and HALT pair that waits for the frame interrupt, and its length. The
# simulator runs without interrupts.
WAITS = ((0xBB36, 3), (0xBBBD, 3), (0xB771, 4))

MAGNET_STAYS_ON = 0x8D97        # a JR C on a random bit
JR = 0x18

# A background tile: width and height, then its pixels.
TILE_HEADER, TILE_BYTES = 2, 32
PLAIN_TILES = 0x00, 0xFF        # all ink and all paper

DOUBLE_PLAY = 2
ALIEN_BRICKS = 43               # the most bricks left that let an alien in
RIGHT, LEFT, FIRE = 1, 2, 16
NO_PRIZE = 0xFF
GROWTH = 0x20

# A slow ball outside the picture: X, Y, heading, speed.
FAR_LEFT, FAR_RIGHT = (0x10, 0x90, 47, 1), (0xE4, 0x90, 49, 1)

(SIZE, GUN, TRIPLE_BALL, HAND, SLOW, EXTRA_LIFE, ROCKET, SMASH, POINTS_5000,
 KILL_ALIENS) = range(10)

# The offsets of the fields in the record of an object.
FIELDS = {'x': 2, 'y': 4, 'heading': 6, 'speed': 7, 'sprite_width': 8, 'contact_width': 12,
          'held': 20, 'hold': 20, 'target_heading': 20, 'growth': 21}

# Parts of the screen in character cells: left, top, width and height.
BAT_AREA = 8, 8, 16, 16
BRICK_AREA = 5, 4, 22, 17


def palette():
    """Return SkoolKit's 16 Spectrum colors as a flat list, bright ones from 8 up."""
    colors = ImageWriter().colours[1:]          # entry 0 is transparent
    # Pillow stores only the area of a frame that changed, and compares colors. So
    # the transparent entry, the last one, has a color of its own.
    entries = (*colors[:8], colors[0], *colors[8:], (1, 1, 1))
    return [level for color in entries for level in color]


def read_labels(path):
    """Return the address of each label in a control file."""
    with open(path, encoding='utf-8') as ctl:
        return {m[2]: int(m[1], 16)
                for m in re.finditer(r'^@ \$([0-9A-F]{4}) label=(\w+)', ctl.read(), re.M)}


class Game:
    """The game in the simulator, with the playfield of a round on the screen."""

    def __init__(self, data, org, labels, layout=1, contended=False):
        memory = list(read_bin_file(ROM48)) + [0] * (org - 0x4000) + list(data)
        memory += [0] * (0x10000 - len(memory))
        simulator = (CCMIOSimulator or CMIOSimulator) if contended else (CSimulator or Simulator)
        self.simulator = from_memory(simulator, memory, {'SP': STACK}, {'iff': 0})
        self.memory = self.simulator.memory
        self.labels = labels
        self.layout = layout - 1
        self.run('start', 'new_game')

    def address(self, place):
        """Return the address of a label. A number is an address already."""
        return self.labels[place] if isinstance(place, str) else place

    def run(self, start, stop):
        self.simulator.run(self.address(start), self.address(stop))

    def peek(self, place, field=None):
        return self.memory[self.address(place) + (FIELDS[field] if field else 0)]

    def poke(self, place, *values):
        address = self.address(place)
        self.memory[address:address + len(values)] = values

    def show_menu(self):
        self.run('new_game', 'menu_turn')

    def serve(self, mode=0):
        """Show the playfield as at the serve, with every magnet on."""
        self.poke('game_mode', mode)
        self.poke('layout_number', self.layout, self.layout)
        self.poke('lives', 3)
        self.poke(MAGNET_STAYS_ON, JR)
        for address, length in WAITS:
            self.poke(address, *[0] * length)
        self.run('start_round', PLAYFIELD_SHOWN)
        self.run('refill_and_count', BRICKS_COUNTED)

    def place(self, slot, **fields):
        for name, value in fields.items():
            self.memory[self.address(slot) + FIELDS[name]] = value

    def free_ball(self, x, y, heading, speed=3):
        """Put ball 1 in flight, and end the hold of the serve."""
        self.place('obj_ball_1', x=x, y=y, heading=heading, speed=speed, hold=0)
        self.place('obj_bat_1', held=NO_PRIZE)

    def draw_random_from(self, address):
        """Let the random numbers draw on the program from this address on."""
        self.poke('random_source', address % 256, address // 256)

    def spawn_prize(self, prize, x, y=0x90):
        """Let a brick at this place drop the prize."""
        places = self.address('round_prizes')
        prizes = self.memory[places:places + PRIZE_PLACES]
        self.poke(places, *[prize] * PRIZE_PLACES)
        self.poke(self.address('hit_brick_xy') + 1, x, y)
        self.run('spawn_prize', PRIZE_SPAWNED)
        # The game picks again without end if every place holds a refused prize.
        self.poke(places, *prizes)

    def spawn_bird(self, x, y, heading):
        """Send in a bird, and put it at this place."""
        # Only odd rounds have birds. A layout comes back 15 rounds later.
        if self.peek('round_number') % 2:
            self.poke('round_number', self.peek('round_number') + 15)
        self.poke('bricks_left', min(self.peek('bricks_left'), ALIEN_BRICKS))
        self.run('spawn_alien', ALIEN_SPAWNED)
        self.place('obj_alien', x=x, y=y, heading=heading, target_heading=heading)

    def play(self, controls=0):
        """Run one pass. Return the routine that ends the round, or None."""
        self.run('main_loop', CONTROLS_READ)
        self.poke('controls', controls)
        self.run(CONTROLS_READ, OBJECTS_MOVED)
        if self.peek('obj_rocket'):
            return 'fly_rocket'
        if not self.peek('balls_in_play'):
            return 'end_play'
        self.run(OBJECTS_MOVED, 'main_loop')
        return None

    def follow_ball(self):
        """Return the controls that take the bat under ball 1."""
        middle = self.peek('obj_bat_1', 'x') + self.peek('obj_bat_1', 'contact_width') // 2
        gap = self.peek('obj_ball_1', 'x') - middle
        return RIGHT if gap > 6 else LEFT if gap < -10 else 0

    def screen(self, x, y, width, height):
        """Return a part of the screen, in character cells, as a palette image."""
        img = Image.new('P', (width * 8, height * 8))
        img.putpalette(palette())
        pixels = []
        for row in range(y * 8, (y + height) * 8):
            line = 0x4000 | (row & 0xC0) << 5 | (row & 7) << 8 | (row & 0x38) << 2
            for column in range(x, x + width):
                attr = self.memory[0x5800 + row // 8 * 32 + column]
                bright = attr >> 3 & 8
                colors = (attr >> 3 & 7) | bright, (attr & 7) | bright
                byte = self.memory[line + column]
                pixels += [colors[byte >> bit & 1] for bit in range(7, -1, -1)]
        img.putdata(pixels)
        return img


class Clip:
    """The pictures of a part of the screen, each with its time in ms."""

    def __init__(self, game, x, y, width, height, scale=SCALE):
        self.game, self.area, self.scale = game, (x, y, width, height), scale
        self.frames, self.times = [], []
        self.options = {}

    def take(self, time=FRAME_TIME):
        img = self.game.screen(*self.area)
        self.frames.append(img.resize((img.width * self.scale, img.height * self.scale)))
        self.times.append(time)

    def play(self, passes, controls=lambda: 0):
        """Run up to that many passes. Return the routine that ends the round, or None."""
        for _ in range(passes):
            end = self.game.play(controls())
            if end:
                return end
            self.take()
        return None

    def save(self, path, last=LAST_FRAME_TIME):
        first, *rest = self.frames
        if not rest:
            first.save(path, **self.options)
            return
        self.times[-1] += last
        first.save(path, save_all=True, append_images=rest, duration=self.times, loop=0,
                   **self.options)


def cut_out(clips):
    """Return the objects of a scene without the background.

    The clips show the same scene, one on ink and one on paper. A pixel of an
    object is the same in both.
    """
    first, second = clips
    clip = Clip(first.game, *first.area, scale=first.scale)
    clip.times, clip.options = first.times, {'transparency': TRANSPARENT}
    for frame, other in zip(first.frames, second.frames, strict=True):
        clip.frames.append(frame.copy())
        clip.frames[-1].putdata([
            (WHITE if a % 8 else BLACK) if a == b else TRANSPARENT
            for a, b in zip(frame.tobytes(), other.tobytes())])
    return clip


def fly_rocket(clip):
    game = clip.game
    game.run('fly_rocket', 'rocket_pass')
    clip.take()
    while game.peek('obj_rocket'):
        clip.take()
        game.run('rocket_pass', ROCKET_PASS_END)
    clip.take()


def fly_sparks(clip):
    game = clip.game
    game.run('end_play', 'sparks_pass')
    clock = game.simulator.registers
    while game.peek('obj_ball_2'):
        start = clock[T]
        game.run('sparks_pass', SPARKS_PASS_END)
        clip.take(round((clock[T] - start) / CLOCK))


def catch_size(game):
    game.free_ball(*FAR_LEFT)
    game.spawn_prize(SIZE, 0x74)
    clip = Clip(game, *BAT_AREA)
    clip.play(76)
    return clip


def grow_bat(game):
    """The growth of the bat alone."""
    game.free_ball(*FAR_LEFT)
    clip = Clip(game, 13, 21, 7, 3, scale=3)
    game.play()
    clip.take(LAST_FRAME_TIME)
    if game.peek('pass_counter') % 2:           # growth begins on an odd pass
        game.play()
    game.place('obj_bat_1', growth=GROWTH)
    game.poke('obj_bat_part_old_rows', 0)       # no earlier picture to erase
    clip.play(20)
    return clip


def catch_gun(game):
    game.free_ball(*FAR_LEFT)
    game.draw_random_from(0x8040)               # no brick drops a prize
    game.spawn_prize(GUN, 0x74)
    clip = Clip(game, *BAT_AREA)
    clip.play(76)
    clip.play(75, lambda: FIRE)
    return clip


def catch_triple_ball(game):
    game.free_ball(0xA4, 0x5A, 20)
    game.spawn_prize(TRIPLE_BALL, 0x74, 0x98)
    clip = Clip(game, *BAT_AREA)
    clip.play(66)
    return clip


def catch_hand(game):
    game.free_ball(0x40, 0x98, 52)
    game.spawn_prize(HAND, 0x74)
    clip = Clip(game, *BAT_AREA)
    clip.play(90)
    clip.play(30, lambda: FIRE)
    return clip


def catch_slow(game):
    game.free_ball(0x42, 0x98, 52, speed=6)
    game.spawn_prize(SLOW, 0x74)
    game.draw_random_from(0x8000)               # no brick drops a prize
    clip = Clip(game, 12, 8, 16, 16)
    clip.play(41)
    clip.play(100, game.follow_ball)
    return clip


def catch_extra_life(game):
    game.free_ball(*FAR_RIGHT)
    game.place('obj_bat_1', x=0x4C)
    game.spawn_prize(EXTRA_LIFE, 0x4C)
    clip = Clip(game, 1, 8, 16, 16)
    clip.play(76)
    return clip


def catch_rocket(game):
    game.free_ball(*FAR_LEFT)
    game.spawn_prize(ROCKET, 0x74)
    clip = Clip(game, *BAT_AREA)
    clip.play(76)
    fly_rocket(clip)
    return clip


def catch_smash(game):
    game.spawn_prize(SMASH, 0x74)
    game.draw_random_from(0x8B00)               # no brick drops a prize
    clip = Clip(game, *BAT_AREA)
    clip.play(90)
    return clip


def catch_5000(game):
    game.free_ball(*FAR_RIGHT)
    game.place('obj_bat_1', x=0x4C)
    game.spawn_prize(POINTS_5000, 0x4C)
    clip = Clip(game, 1, 0, 16, 24)             # with the score of player 1
    clip.play(76)
    return clip


def catch_kill_aliens(game):
    game.free_ball(*FAR_LEFT)
    game.spawn_bird(0x74, 0x64, 0)
    game.spawn_prize(KILL_ALIENS, 0x74)
    clip = Clip(game, *BAT_AREA)
    clip.play(80)
    return clip


def launch(game):
    """The flight of the rocket, over the whole height of the playfield."""
    game.spawn_prize(ROCKET, 0x74, 0xA6)
    clip = Clip(game, 8, 0, 16, 24)
    clip.play(76)
    fly_rocket(clip)
    return clip


def lose_life(game):
    clip = Clip(game, 0, 8, 32, 16)
    fly_sparks(clip)
    return clip


def shimmer(game):
    """The shimmer before a serve. A picture stays for two frame interrupts."""
    clip = Clip(game, 5, 5, 22, 10)
    game.run(PLAYFIELD_SHOWN, 'shimmer_layout')
    clip.take(LAST_FRAME_TIME)
    game.run('shimmer_layout', 'show_shimmer_frame')
    for _ in range(SHIMMER_FRAMES):
        game.run('show_shimmer_frame', SHIMMER_FRAME_END)
        clip.take(2 * FRAME_TIME)
    return clip


def break_brick(game):
    game.free_ball(0x74, 0x78, 52)
    clip = Clip(game, *BRICK_AREA)
    clip.play(40)
    return clip


def gap(game):
    """The bricks after the ball broke one of them and left the picture."""
    game.free_ball(0x74, 0x78, 52)
    clip = Clip(game, 10, 6, 11, 5, scale=4)
    for _ in range(40):
        game.play()
    clip.take()
    return clip


def run_dots(game, wide):
    """One round trip of the dots."""
    game.free_ball(0x20, 0x90, 60, speed=2)
    if wide:
        game.place('obj_bat_1', x=0x6C, growth=0x81, contact_width=0x2C, sprite_width=6)
    game.place('obj_bat_1', held=NO_PRIZE)
    clip = Clip(game, 13, 21, 7, 3, scale=3)
    while game.peek('bat_dots_pos') != DOTS_AT_ENDS:
        game.play()
    clip.play(1)
    while game.peek('bat_dots_pos') != DOTS_AT_ENDS:
        clip.play(1)
    return clip


def ground(game):
    """The background alone, to the right of the bat."""
    clip = Clip(game, 20, 18, 8, 6)
    clip.take()
    return clip


def playfield(game):
    clip = Clip(game, 0, 0, 32, 24)
    clip.play(1)
    return clip


def menu(game):
    clip = Clip(game, 0, 0, 32, 24)
    clip.take()
    return clip


# The clips of a serve: name, layout, scene.
SCENES = (
    ('prize-size', 3, catch_size),
    ('prize-gun', 1, catch_gun),
    ('prize-triple-ball', 1, catch_triple_ball),
    ('prize-hand', 1, catch_hand),
    ('prize-slow', 1, catch_slow),
    ('prize-extra-life', 2, catch_extra_life),
    ('prize-rocket', 2, catch_rocket),
    ('prize-smash', 13, catch_smash),
    ('prize-5000', 2, catch_5000),
    ('prize-kill-aliens', 3, catch_kill_aliens),
    ('rocket-launch', 1, launch),
    ('shimmer', 11, shimmer),
    ('brick-break', 1, break_brick),
    ('brick-gap', 1, gap),
    ('ground-1', 1, ground),
    ('ground-2', 2, ground),
    ('ground-3', 3, ground),
    ('ground-4', 4, ground),
)
# The clips of a bat without the background: name, scene.
BATS = (
    ('spr_bat_grows', grow_bat),
    ('spr_bat_dots_normal', lambda game: run_dots(game, wide=False)),
    ('spr_bat_dots_wide', lambda game: run_dots(game, wide=True)),
)
NO_LAST_FRAME_TIME = {'spr_bat_dots_normal', 'spr_bat_dots_wide'}


def main():
    parser = argparse.ArgumentParser(description=__doc__.strip().split('\n')[0])
    parser.add_argument('image', help='the program image')
    parser.add_argument('ctl', help='the control file with the labels')
    parser.add_argument('outdir', help='the directory for the PNG files')
    parser.add_argument('--org', required=True, type=lambda s: int(s, 0),
                        help='the address of the image\'s first byte')
    args = parser.parse_args()
    data = open(args.image, 'rb').read()
    labels = read_labels(args.ctl)
    os.makedirs(args.outdir, exist_ok=True)

    def new_game(layout, mode=0, contended=False, tile=None):
        game = Game(data, args.org, labels, layout, contended)
        if tile is not None:
            game.poke(game.address('pic_background_1') + TILE_HEADER, *[tile] * TILE_BYTES)
        game.serve(mode)
        return game

    def save(name, clip):
        path = os.path.join(args.outdir, name + '.png')
        clip.save(path, 0 if name in NO_LAST_FRAME_TIME else LAST_FRAME_TIME)
        print(f'Wrote {path}: {len(clip.frames)} pictures')

    for name, layout, scene in SCENES:
        save(name, scene(new_game(layout)))
    for name, scene in BATS:
        save(name, cut_out([scene(new_game(1, tile=tile)) for tile in PLAIN_TILES]))
    save('sparks', lose_life(new_game(3, contended=True)))
    save('playfield', playfield(new_game(1)))
    save('playfield-double-play', playfield(new_game(4, mode=DOUBLE_PLAY)))
    game = Game(data, args.org, labels)
    game.show_menu()
    save('main-menu', menu(game))


if __name__ == '__main__':
    main()
