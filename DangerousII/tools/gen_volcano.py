# generates music/volcano.txt: In the Hall of the Mountain King, a speed a pass
Q = 16
TOK = {4: '/16', 6: '/16.', 8: '/8', 12: '/8.', 16: '/4', 24: '/4.', 32: '/2', 48: '/2.', 64: '/1'}
AV = sorted(TOK, reverse=True)

def rest_ok(r):
    return r == 0 or (r >= 4 and r % 2 == 0)

def rest_tokens(r):
    out = []
    while r:
        for v in AV:
            if v <= r and rest_ok(r - v):
                out.append('r' + TOK[v]); r -= v; break
    return out

def event(note, total, gate):
    total = int(total)
    if note is None:
        return rest_tokens(total)
    for v in AV:
        if v <= min(gate, total) and rest_ok(total - v):
            return [note + TOK[v]] + rest_tokens(total - v)
    raise SystemExit(f"no fit {note} {total} {gate}")

# the CPC's melody, in eighths
MEL_A = [("B3",1),("C#4",1),("D4",1),("E4",1),("F#4",1),("D4",1),("F#4",2),
         ("F4",1),("C#4",1),("F4",2),("E4",1),("C4",1),("E4",2),
         ("B3",1),("C#4",1),("D4",1),("E4",1),("F#4",1),("D4",1),("F#4",1),("B4",1),
         ("A4",1),("F#4",1),("D4",1),("F#4",1),("A4",4)]
MEL_B = [("F#4",1),("G#4",1),("A#4",1),("B4",1),("C#5",1),("A#4",1),("C#5",2),
         ("D5",1),("A#4",1),("D5",2),("C#5",1),("A#4",1),("C#5",2),
         ("F#4",1),("G#4",1),("A#4",1),("B4",1),("C#5",1),("A#4",1),("C#5",2),
         ("D5",1),("A#4",1),("D5",2),("C#5",4)]
assert sum(k for _, k in MEL_A) == 32 and sum(k for _, k in MEL_B) == 32

# speed: eighth in ticks, instrument, gate per eighth count
SPEEDS = [
    (16, "dbass", {1: 8, 2: 8, 4: 32}),
    (14, "lead",  {1: 8, 2: 8, 4: 32}),
    (12, "saw",   {1: 8, 2: 8, 4: 24}),
    (10, "brass", {1: 6, 2: 8, 4: 24}),
    (8,  "brass", {1: 8, 2: 8, 4: 16}),
]
BASS = {
    16: [("C2",4,24),("G1",4,24)],
    14: [("C2",2,12),("C2",2,12),("G1",2,12),("G1",2,12)],
    12: [("C2",1,8),("C3",1,6),("C2",1,8),("C3",1,6),("G1",1,8),("G2",1,6),("G1",1,8),("G2",1,6)],
    10: [("C2",1,8),("C3",1,6),("C2",1,8),("C3",1,6),("G1",1,8),("G2",1,6),("G1",1,8),("G2",1,6)],
    8:  [("C2",1,8),("C3",1,8),("C2",1,8),("C3",1,8),("G1",1,8),("G2",1,8),("G1",1,8),("G2",1,8)],
}
K, S, H, D = ("kick","C3"), ("snare","C3"), ("hat","C3"), ("dist","C4")
DRUMS = {
    16: [(K,2),(D,2),(K,2),(D,2)],
    14: [(K,1),(H,1),(D,1),(H,1),(K,1),(H,1),(D,1),(H,1)],
    12: [(K,1),(H,1),(D,1),(S,1),(K,1),(H,1),(D,1),(S,1)],
    10: [(K,1),(H,1),(D,1),(S,1),(K,1),(K,1),(D,1),(S,1)],
    8:  [(K,1),(S,1),(D,1),(S,1),(K,1),(S,1),(D,1),(S,.5),(S,.5)],
}

out = ["# The Grand Volcano: In the Hall of the Mountain King (Grieg, 1875), faster and",
       "# faster: five passes of the CPC's eight bars, the eighth note 16, 14, 12, 10 and",
       "# 8 ticks (the CPC's tempo 8 down to 4), each pass busier and the tune an octave",
       "# up from the third; it loops on the fastest. A staccato note and its rest make",
       "# each beat (so 14 and 10 ticks can be written at quarter 16).",
       "# tune: volcano", f"# quarter: {Q}", "# loop: yes", ""]
for s, ins, gate in SPEEDS:
    for half, mel in (("a", MEL_A), ("b", MEL_B)):
        toks = [f"@{ins}"]
        for n, k in mel:
            toks += event(n, k * s, gate[k])
        lines, line = [], []
        for t in toks:
            line.append(t)
            if len(line) == 14:
                lines.append(' '.join(line)); line = []
        if line: lines.append(' '.join(line))
        out.append(f"pat m{s}{half}: " + "\n        ".join(lines))
out.append("")
for s, ev in BASS.items():
    toks = ["@bass"]
    for n, k, g in ev:
        toks += event(n, k * s, g)
    out.append(f"pat b{s}: " + ' '.join(toks))
out.append("")
for s, ev in DRUMS.items():
    toks, cur = [], None
    for (ins, n), k in ev:
        if ins != cur:
            toks.append("@" + ins); cur = ins
        toks += event(n, k * s, 64)
    out.append(f"pat d{s}: " + ' '.join(toks))
out.append("")
out.append("# the chords a bar: Bm Bm Bm D F# F# F# F# (the bass on C2, the power chord on C4)")
for s, _, _ in SPEEDS:
    out.append(f"seq B{s}: b{s}-1*3 b{s}+2 b{s}+6*4")
    out.append(f"seq D{s}: d{s}-1*3 d{s}+2 d{s}-6*4")
out.append("")
first = [s for s, _, _ in SPEEDS[:-1]]
out.append("v1: " + ' '.join(f"m{s}a m{s}b" for s in first) + " > m8a+12 m8b+12")
out[-1] = out[-1].replace("m16a m16b", "m16a m16b").replace("m12a m12b", "m12a+12 m12b+12").replace("m10a m10b", "m10a+12 m10b+12")
out.append("v2: " + ' '.join(f"B{s}" for s in first) + " > B8")
out.append("v3: " + ' '.join(f"D{s}" for s in first) + " > D8")
import os
open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'music', 'volcano.txt'), 'w').write('\n'.join(out) + '\n')
