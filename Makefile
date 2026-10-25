# Build Dangerous - Commodore 64 build
#   make            -> build/bd.d64 (disk) and build/bd.tap (tape)
#   make run        -> x64sc with the disk autostarted
#   make test       -> every tests/*.txt script, headless in VICE (tools/c64run.py)
#   make shots      -> docs/img/*.png and docs/screenshots.png (the manuals' pictures)
#   make manuals    -> docs/MANUAL.pdf, docs/MANUAL_GR.pdf
#   make art        -> check the pictures (they are painted by tools/art/gen_c64_art.lua
#                      in Aseprite)

TASS    ?= 64tass
C1541   ?= c1541
X64     ?= x64sc
PY      ?= python3
B       := build

BUILDINGS := sunnyvale test gallery mall hotel hospital hardknock skyscraper
CAMPAIGN  := sunnyvale mall hotel hospital hardknock skyscraper
ROUTES    := $(CAMPAIGN:%=tests/route_%.txt)
GFX_IN    := $(wildcard assets/gfx/*.png)
GEN    := $(B)/gfx.asm $(B)/music.asm $(B)/strings.asm $(B)/room_outdoor.asm $(B)/title.asm \
          $(BUILDINGS:%=$(B)/bld_%.asm)
SRC    := $(wildcard src/*.asm src/*.inc)
PRG    := $(B)/bd.prg

# -C case-sensitive labels, -B long branches where needed, -Wall all warnings
TASSFLAGS := -C -B -Wall -I src

all: $(B)/bd.d64 $(B)/bd.tap

$(B):
	mkdir -p $@

$(B)/gfx.asm: $(GFX_IN) tools/c64gfx.py | $(B)
	$(PY) tools/c64gfx.py gfx $@

$(B)/music.asm: $(wildcard music/*.txt) tools/mkmusic64.py | $(B)
	$(PY) tools/mkmusic64.py

$(B)/strings.asm: assets/text/strings.txt tools/c64gfx.py | $(B)
	$(PY) tools/c64gfx.py text $< $@

$(B)/room_outdoor.asm: assets/rooms/outdoor.txt tools/c64gfx.py | $(B)
	$(PY) tools/c64gfx.py room $< $@ room_outdoor

$(B)/title.asm: assets/title.txt tools/c64gfx.py | $(B)
	$(PY) tools/c64gfx.py tilemap $< $@ title_logo

$(B)/bld_%.asm: assets/buildings/%.txt $(wildcard assets/rooms/*.txt) tools/c64gfx.py | $(B)
	$(PY) tools/c64gfx.py building $< $@ bld_$*

$(PRG): $(SRC) $(GEN)
	$(TASS) $(TASSFLAGS) src/main.asm -o $@ --vice-labels -l $(B)/labels.txt -L $(B)/bd.lst

# The disk: one file, LOAD"BD",8 and RUN (or LOAD"*",8). No loading pictures.
$(B)/bd.d64: $(PRG)
	rm -f $@
	$(C1541) -format "build dangerous,bd" d64 $@ -write $(PRG) bd >/dev/null

# The cassette: a small boot file at the KERNAL's speed, then the game in turbo.
$(B)/bd.tap: $(PRG) src/tapeboot.asm src/tape.asm tools/mktap.py
	$(TASS) $(TASSFLAGS) src/tapeboot.asm -o $(B)/tapeboot.prg
	$(PY) tools/mktap.py $@ $(B)/tapeboot.prg "BUILD DANGEROUS" \
	    $(PRG)@0x$$(awk '$$3 == ".start" {print $$2}' $(B)/labels.txt)

# Planned clean runs through each campaign building (tools/route.py), run by `make test`.
tests/route_%.txt: assets/buildings/%.txt $(wildcard assets/rooms/*.txt) tools/route.py tools/c64gfx.py
	$(PY) tools/route.py $< $@

test: $(PRG) $(ROUTES)
	$(PY) tools/c64run.py --all tests/*.txt

art:
	$(PY) tools/c64gfx.py check

# The manuals' pictures (docs/img, docs/screenshots.png) from VICE, and the PDFs
# (pip install markdown fpdf2; the DejaVu fonts).
shots: $(PRG)
	$(PY) tools/screenshots.py

manuals: docs/MANUAL.pdf docs/MANUAL_GR.pdf

docs/%.pdf: docs/%.md tools/mkmanual.py $(wildcard docs/img/*.png)
	$(PY) tools/mkmanual.py $< $@

run: $(B)/bd.d64
	$(X64) -autostart $(B)/bd.d64

clean:
	rm -rf $(B)

.PHONY: all test art shots manuals run clean
