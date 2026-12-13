# Dangerous II: Relax Dangerous - Commodore 64 build (run from this directory)
#   make            -> build/rd.d64 (disk) and build/rd.tap (tape)
#   make run        -> x64sc with the disk autostarted
#   make test       -> every tests/*.txt script, headless in VICE (tools/c64run.py)
#   make shots      -> docs/img/{en,gr}/*.png, docs/img/traps.png (the manuals' pictures)
#   make manuals    -> docs/MANUAL.pdf, docs/MANUAL_GR.pdf
#   make video      -> build/video/relax_dangerous_{en,gr}.mp4: five minutes of it
#   make art        -> check the pictures (they are painted by tools/art/gen_c64_art.lua
#                      in Aseprite)

TASS    ?= 64tass
C1541   ?= c1541
X64     ?= x64sc
PY      ?= python3
B       := build

BUILDINGS := airport ship hotel tomb ski volcano gallery
CAMPAIGN  := airport ship hotel tomb ski volcano
OUTDOORS  := outdoor outdoor_ship outdoor_tomb outdoor_ski outdoor_volcano
ROUTES    := $(CAMPAIGN:%=tests/route_%.txt)
GFX_IN    := $(wildcard assets/gfx/*.png)
GEN    := $(B)/gfx.asm $(B)/sprites.asm $(B)/music.asm $(B)/strings.asm $(OUTDOORS:%=$(B)/room_%.asm) $(B)/title.asm \
          $(BUILDINGS:%=$(B)/bld_%.asm)
SRC    := $(wildcard src/*.asm src/*.inc)
PRG    := $(B)/rd.prg

# -C case-sensitive labels, -B long branches where needed, -Wall all warnings
TASSFLAGS := -C -B -Wall -I src

all: $(B)/rd.d64 $(B)/rd.tap

$(B):
	mkdir -p $@

$(B)/gfx.asm $(B)/sprites.asm &: $(GFX_IN) tools/c64gfx.py | $(B)
	$(PY) tools/c64gfx.py gfx $@

$(B)/music.asm: $(wildcard music/*.txt) tools/mkmusic64.py | $(B)
	$(PY) tools/mkmusic64.py

$(B)/strings.asm: assets/text/strings.txt tools/c64gfx.py | $(B)
	$(PY) tools/c64gfx.py text $< $@

$(B)/room_%.asm: assets/rooms/%.txt tools/c64gfx.py | $(B)
	$(PY) tools/c64gfx.py room $< $@ room_$*

$(B)/title.asm: assets/title.txt tools/c64gfx.py | $(B)
	$(PY) tools/c64gfx.py tilemap $< $@ title_logo

$(B)/bld_%.asm: assets/buildings/%.txt $(wildcard assets/rooms/*.txt) tools/c64gfx.py | $(B)
	$(PY) tools/c64gfx.py building $< $@ bld_$*

# The game as it is in memory, from $0801 (with a gap to $d000), then packed with its
# unpacker in front (src/unpack.asm, tools/mkprg.py): one file, the title in seconds.
$(B)/rd.img $(B)/labels.txt &: $(SRC) $(GEN)
	$(TASS) $(TASSFLAGS) -b src/main.asm -o $(B)/rd.img --vice-labels -l $(B)/labels.txt -L $(B)/rd.lst

$(PRG): $(B)/rd.img $(B)/labels.txt src/unpack.asm tools/mkprg.py tools/lz.py
	$(PY) tools/mkprg.py $(B)/rd.img $(B)/labels.txt $@

# The disk: one file, LOAD"RD",8 and RUN (or LOAD"*",8). No loading pictures.
$(B)/rd.d64: $(PRG)
	rm -f $@
	$(C1541) -format "relax dangerous,rd" d64 $@ -write $(PRG) rd >/dev/null

# The cassette: a small boot file at the KERNAL's speed, then the game in turbo.
$(B)/rd.tap: $(PRG) src/tapeboot.asm src/tape.asm tools/mktap.py
	$(TASS) $(TASSFLAGS) src/tapeboot.asm -o $(B)/tapeboot.prg
	$(PY) tools/mktap.py $@ $(B)/tapeboot.prg "RELAX DANGEROUS" $(PRG)@0x0810

# Planned clean runs through each campaign building (tools/route.py), run by `make test`.
tests/route_%.txt: assets/buildings/%.txt $(wildcard assets/rooms/*.txt) tools/route.py tools/c64gfx.py
	$(PY) tools/route.py $< $@

test: $(PRG) $(ROUTES)
	$(PY) tools/c64run.py --all tests/*.txt

art:
	$(PY) tools/c64gfx.py check

# The manuals' pictures (docs/shots.txt -> docs/img) from VICE, and the PDFs
# (pip install markdown fpdf2; the DejaVu fonts).
shots: $(PRG)
	$(PY) tools/shots.py

manuals: docs/MANUAL.pdf docs/MANUAL_GR.pdf

docs/%.pdf: docs/%.md tools/mkmanual.py $(wildcard docs/img/*.png docs/img/*/*.png)
	$(PY) tools/mkmanual.py $< $@

# Five minutes of it, cut (videos/trip_en.txt) from a whole game that tools/play.py plays by
# itself in VICE, at VICE's own speed (about half an hour), in English and in Greek
# (videos/trip_gr.txt): build/video/relax_dangerous_{en,gr}.mp4, 1920x1080. Needs ffmpeg.
video: $(B)/video/relax_dangerous_en.mp4 $(B)/video/relax_dangerous_gr.mp4

$(B)/video/trip_en.mkv: $(PRG) tools/play.py tools/route.py
	mkdir -p $(B)/video
	$(PY) tools/play.py $(B)/video/trip_en --lang en --wait 313

$(B)/video/trip_gr.mkv: $(PRG) tools/play.py tools/route.py
	mkdir -p $(B)/video
	$(PY) tools/play.py $(B)/video/trip_gr --lang gr --wait 373

$(B)/video/relax_dangerous_%.mp4: videos/trip_%.txt $(B)/video/trip_%.mkv tools/video.py
	$(PY) tools/video.py $< $(B)/video/trip_$* $@

run: $(B)/rd.d64
	$(X64) -autostart $(B)/rd.d64

clean:
	rm -rf $(B)

.PHONY: all test art shots manuals video run clean
