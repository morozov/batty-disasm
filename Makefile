# SkoolKit disassembly — game Makefile. Set the name and the five numbers below.
#
# The site build is the copy of the skill's site/ at $(SITE_DIR), which
# `make vendor` writes and git tracks, so `make html` needs only SkoolKit and
# tools/requirements.txt. Every other target comes from the skill at $(SKILL).
#
#   make          The gate: round-trip cmp + the .ctl linters + the HTML build
#   make gate     The same gate, logged, ending in one verdict line
#   make coverage The "is it done?" gauge
#   make reloc    The relocation proof in the emulator, ending in one verdict line
#   make html     Build the HTML site (needs no skill)
#   make vendor   Copy the skill's site build into $(SITE_DIR)
#   make clean    Remove all generated files (build/)
#
# A rule that renders a site file from the image writes into $(SITE_RENDERS),
# keeps its stamp in $(BUILD)/stamps/, and runs the site's scripts from
# $(SITE_HOME), for example:
#
#   RENDERS = $(BUILD)/stamps/renders.stamp
#   $(RENDERS): tools/render.py $(BIN)
#   	@mkdir -p $(dir $@)
#   	python3 tools/render.py $(BIN) $(SITE_RENDERS)/renders
#   	@touch $@
#   $(HTML_DIR)/.stamp: $(RENDERS)
#
# A rule that runs a skill script from $(SCRIPTS) goes inside `ifdef SKILL_HOME`,
# because the site build defines neither.

GAME = batty

# The game's program origin, its length in bytes, its entry point and its stack
# pointer. Each has no default: set it from the game's snapshot.
ORG  = 16384    # $4000
SIZE = 33396    # $4000-$C273
PC   = 26624    # $6800, where the loader jumps
SP   = 24576    # $6000, the game's own LD SP
RELOC_FLOOR = 0x5B00   # refs at/above must be labels (below = ROM/screen, fixed)

$(foreach v,ORG SIZE PC SP,$(if $($(v)),,$(error set $(v) to the game's value)))

SKILL ?= $(HOME)/.agents/skills/zx-game-disasm
SITE_DIR = vendor/zx-game-disasm
DEV_MK = $(SKILL)/tools/disassembly.mk

-include $(SITE_DIR)/site.mk
ifneq ($(wildcard $(DEV_MK)),)
    include $(DEV_MK)
else ifndef SITE_HOME
    $(error $(SITE_DIR)/site.mk not found, and no skill at $(SKILL) to vendor it from)
else
    $(info $(DEV_MK) not found: only the site build is available)
endif

FONT = $(SITE_RENDERS)/batty-font.ttf $(SITE_RENDERS)/batty-font.woff2

# The characters are the game's glyphs, in glyph order.
$(FONT) &: $(BIN) $(SITE_HOME)/render/font.py
	@mkdir -p $(SITE_RENDERS)
	$(SITE_HOME)/render/font.py $(BIN) --org $(ORG) --base 0x6A15 --height 6 --proportional \
	    --chars '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ., -_Ⅱ=' \
	    --family Batty --id 'Batty;Hit Pak 1987;extracted' --out $(SITE_RENDERS)/batty-font

PAGE_FRAME = $(patsubst %,$(SITE_RENDERS)/frame-%.png, \
    corner-tl corner-tr corner-bl corner-br band-tl band-tr band-bl band-br \
    side-left side-right bar-top bar-bottom bar-left bar-right) \
    $(patsubst %,$(SITE_RENDERS)/scenery-%.png,1 2 3 4)

$(PAGE_FRAME) &: $(BIN) tools/page_frame.py
	@mkdir -p $(SITE_RENDERS)
	tools/page_frame.py $(BIN) $(SITE_RENDERS) --org $(ORG)

# The rendered site files, which the framework's stamp rule does not list.
$(HTML_DIR)/.stamp: $(FONT) $(PAGE_FRAME)

STAMPS = $(BUILD)/stamps

# The clips of the graphics and the prizes page.
CLIPS = $(STAMPS)/clips.stamp

$(CLIPS): $(BIN) src/batty.ctl tools/render_clips.py
	@mkdir -p $(dir $@)
	tools/render_clips.py $(BIN) src/batty.ctl $(SITE_RENDERS)/clips --org $(ORG)
	@touch $@

# The pictures of the rounds page. The stamp stands in for all of them.
ROUND_RENDERS = $(STAMPS)/rounds.stamp

$(ROUND_RENDERS): tools/render_rounds.py tools/batty_rounds.py $(BIN)
	@mkdir -p $(dir $@)
	python3 tools/render_rounds.py $(BIN) $(SITE_RENDERS)/rounds
	@touch $@

# The cards and the prize table of the rounds page.
ROUND_CARDS = $(BUILD)/round-cards.ref

$(ROUND_CARDS): tools/round_cards.py tools/batty_rounds.py $(BIN)
	python3 tools/round_cards.py $(BIN) $@

HTML_REFS += $(ROUND_CARDS)

$(HTML_DIR)/.stamp: $(CLIPS) $(ROUND_RENDERS) $(ROUND_CARDS)
