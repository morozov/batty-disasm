"""The rounds of Batty as the program image holds them: bricks by layout
and the prize lists."""

ORG = 0x4000

LAYOUTS, LAYOUT_COUNT = 0x6CBD, 15
ROWS, COLUMNS = 12, 15
LAYOUT_MAGNETS = 0x8E06
BRICK_COLORS = 0xAEEC          # one attribute per kind of brick, from kind 1
METAL_KINDS = 0xB8CD           # operand: the first kind that takes two hits
EARLY_PRIZES, LATE_PRIZES = 0x9E6A, 0x9E8A
LATE_PRIZES_ROUND = 0xB893     # operand: the first round of the late list, from 0
PRIZES_LISTED = 16

GAP, UNBREAKABLE, KIND = 0x80, 0x20, 0x0F
BRIGHT = 0x40
COLOR_NAMES = ('black', 'blue', 'red', 'magenta', 'green', 'cyan', 'yellow', 'white')

# The prizes in the order of their codes.
PRIZES = ('Size', 'Gun', 'Triple ball', 'Hand', 'Slow', 'Extra life', 'Rocket',
          'Smash', '5000 points', 'Kill Aliens')


class Program:
    """The program image, read by address."""

    def __init__(self, path):
        with open(path, 'rb') as f:
            self.data = f.read()

    def byte(self, address):
        return self.data[address - ORG]

    def word(self, address):
        return self.byte(address) | self.byte(address + 1) << 8

    def span(self, address, length, step=1):
        return self.data[address - ORG:address - ORG + length * step:step]


class Brick:
    def __init__(self, program, cell):
        self.kind = cell & KIND
        self.color = program.byte(BRICK_COLORS + self.kind - 1)
        if cell & UNBREAKABLE:
            self.hits = 0
        else:
            self.hits = 2 if self.kind >= program.byte(METAL_KINDS) else 1


class Layout:
    """One layout, by its number from 0."""

    def __init__(self, program, index):
        self.index = index
        self.number = index + 1
        self.address = program.word(LAYOUTS + 2 * index)
        cells = program.span(self.address, ROWS * COLUMNS)
        self.bricks = [Brick(program, cell) for cell in cells if not cell & GAP]


def layouts(program):
    return [Layout(program, index) for index in range(LAYOUT_COUNT)]


def color_name(attr):
    """Name the paper of an attribute, which fills a brick."""
    paper = attr >> 3 & 7
    return ('bright ' if attr & BRIGHT and paper else '') + COLOR_NAMES[paper]


def early_rounds(program):
    """Return the number of the last round that uses the early prizes."""
    return program.byte(LATE_PRIZES_ROUND)


def prize_places(program):
    """Return each prize with its number of places in the early and the late list."""
    early, late = (program.span(a, PRIZES_LISTED) for a in (EARLY_PRIZES, LATE_PRIZES))
    return [(name, early.count(code), late.count(code)) for code, name in enumerate(PRIZES)]
