#!/usr/bin/env python3
"""Deterministic generator for the 24 Salt Mosaic board queues.

Each level is a fixed polyomino queue on an 8x8 board. Full rows and columns
are lifted after every placement. A beam search builds a proof solution that
reaches the level's target number of bands; the proof is stored in GDScript and
replayed by tests/test_rules.gd.
"""
import json
import os
import random
import sys

N = 8
FULL = (1 << 64) - 1
ROW_MASKS = [sum(1 << (r * N + c) for c in range(N)) for r in range(N)]
COL_MASKS = [sum(1 << (r * N + c) for r in range(N)) for c in range(N)]

SHAPES = {
    "dot": [(0, 0)],
    "d2h": [(0, 0), (0, 1)],
    "d2v": [(0, 0), (1, 0)],
    "i3h": [(0, 0), (0, 1), (0, 2)],
    "i3v": [(0, 0), (1, 0), (2, 0)],
    "l3a": [(0, 0), (1, 0), (1, 1)],
    "l3b": [(0, 0), (0, 1), (1, 0)],
    "l3c": [(0, 0), (0, 1), (1, 1)],
    "l3d": [(0, 1), (1, 0), (1, 1)],
    "i4h": [(0, 0), (0, 1), (0, 2), (0, 3)],
    "i4v": [(0, 0), (1, 0), (2, 0), (3, 0)],
    "o4": [(0, 0), (0, 1), (1, 0), (1, 1)],
    "l4a": [(0, 0), (1, 0), (2, 0), (2, 1)],
    "l4b": [(0, 0), (0, 1), (0, 2), (1, 0)],
    "l4c": [(0, 1), (1, 1), (2, 1), (2, 0)],
    "l4d": [(0, 0), (0, 1), (0, 2), (1, 2)],
    "t4a": [(0, 0), (0, 1), (0, 2), (1, 1)],
    "t4b": [(0, 1), (1, 0), (1, 1), (1, 2)],
    "s4a": [(0, 1), (0, 2), (1, 0), (1, 1)],
    "s4b": [(0, 0), (0, 1), (1, 1), (1, 2)],
    "s4c": [(1, 0), (2, 0), (0, 1), (1, 1)],
    "s4d": [(0, 0), (1, 0), (1, 1), (2, 1)],
    "i5h": [(0, 0), (0, 1), (0, 2), (0, 3), (0, 4)],
    "i5v": [(0, 0), (1, 0), (2, 0), (3, 0), (4, 0)],
}

def anchor_mask(anchor, cells):
    r0, c0 = divmod(anchor, N)
    m = 0
    for dr, dc in cells:
        r, c = r0 + dr, c0 + dc
        if r < 0 or r >= N or c < 0 or c >= N:
            return None
        m |= 1 << (r * N + c)
    return m

PLACEMENTS = {
    s: [(a, m) for a in range(64) for m in [anchor_mask(a, cells)] if m is not None]
    for s, cells in SHAPES.items()
}

def legal(board, shape):
    return [(a, m) for a, m in PLACEMENTS[shape] if not (m & board)]

def clear(board):
    m = 0
    for rm in ROW_MASKS:
        if board & rm == rm:
            m |= rm
    for cm in COL_MASKS:
        if board & cm == cm:
            m |= cm
    if not m:
        return board, 0
    nl = sum(1 for x in ROW_MASKS if (m & x) == x) + sum(1 for x in COL_MASKS if (m & x) == x)
    return board & ~m, nl

def board_score(b):
    s = 0
    for rm in ROW_MASKS:
        n = (b & rm).bit_count()
        s += n * n if n < 8 else 0
    for cm in COL_MASKS:
        n = (b & cm).bit_count()
        s += n * n if n < 8 else 0
    return s

def best_placements(board, shape, limit=4):
    opts = legal(board, shape)
    if not opts:
        return []
    scored = []
    for a, m in opts:
        nb, nl = clear(board | m)
        sc = nl * 2000 + board_score(nb) * 0.8
        scored.append((sc, a, m, nb, nl))
    scored.sort(reverse=True, key=lambda x: x[0])
    return scored[:limit]

def gen_for_seq(seq, target, rng, beam=70):
    P = len(seq)
    states = [(0, 0, [], [], [])]
    for step, shape in enumerate(seq):
        new = {}
        for board, lines, pieces, sol, hist in states:
            for _sc, a, _m, nb, nl in best_placements(board, shape, 4):
                nlines = lines + nl
                if nlines > target:
                    continue
                if step < P - 3 and nlines >= target:
                    continue
                key = (nb, nlines)
                val = (nlines, board_score(nb), rng.random() * 0.01)
                prev = new.get(key)
                if prev is None or val > prev[0]:
                    new[key] = (val, (nb, nlines, pieces + [shape], sol + [a], hist + [nlines]))
        top = sorted(new.values(), key=lambda x: x[0], reverse=True)[:beam]
        states = [v[1] for v in top]
        if not states:
            return None
    cands = [s for s in states if s[1] == target and not any(h >= target for h in s[4][:-3])]
    if not cands:
        return None
    def quality(s):
        hist = s[4]
        return sum(1 for b in range(P // 3) if hist[b * 3 + 2] > (hist[b * 3 - 1] if b > 0 else 0))
    cands.sort(key=quality, reverse=True)
    return cands[0]

def make_seq(P, ci, rng):
    small = ["dot", "d2h", "d2v", "i3h", "i3v", "l3a", "l3b", "l3c", "l3d"]
    four = ["o4", "i4h", "i4v", "l4a", "l4b", "l4c", "l4d"]
    if ci >= 2:
        four += ["t4a", "t4b", "s4a", "s4b", "s4c", "s4d"]
    caps = {}
    seq = []
    for _ in range(P):
        r = rng.random()
        if ci >= 4 and r < 0.07:
            group = ["i5h", "i5v"]
        elif r < 0.15:
            group = ["dot", "d2h", "d2v"]
        elif r < 0.52:
            group = small
        else:
            group = four
        choices = [s for s in group if caps.get(s, 0) < (1 if s.startswith("i5") else (1 if s in ("dot", "d2h", "d2v") else 2))]
        if not choices:
            choices = [s for s in (small + four) if caps.get(s, 0) < 2]
        s = rng.choice(choices)
        caps[s] = caps.get(s, 0) + 1
        seq.append(s)
    return seq

def main():
    rng = random.Random(20261219)
    plans = [(9, 3), (12, 4), (15, 5), (18, 6), (21, 7), (24, 8)]
    levels = []
    for ci, (P, target) in enumerate(plans):
        for li in range(4):
            found = None
            for _attempt in range(300):
                seq = make_seq(P, ci, rng)
                res = gen_for_seq(seq, target, rng, beam=70)
                if res:
                    found = res
                    break
            if not found:
                raise SystemExit("generation failed at level %d" % (ci * 4 + li + 1))
            board, lines, pieces, sol, hist = found
            colored = []
            for i, shape in enumerate(pieces):
                color = (ci * 2 + li + i * 3 + len(SHAPES[shape])) % 7
                colored.append([shape, color])
            levels.append({
                "target": target,
                "pieces": colored,
                "sol": sol,
            })
            print("L%02d ch%d P%d T%d ok" % (ci * 4 + li + 1, ci + 1, P, target))

    # Emit GDScript data module.
    out = []
    out.append("extends RefCounted")
    out.append("## Generated by tools/gen_levels.py — do not edit by hand.")
    out.append("## Each level is a fixed sequence of 8x8 polyomino shards with a")
    out.append("## proof solution (anchor cell per shard) and target band count.")
    out.append("")
    out.append("const SHAPES := {")
    for sid in sorted(SHAPES):
        cells = ", ".join("[%d, %d]" % (r, c) for r, c in SHAPES[sid])
        out.append('\t"%s": [%s],' % (sid, cells))
    out.append("}")
    out.append("")
    out.append("const QUEUES := [")
    for lv in levels:
        pieces = ", ".join('["%s", %d]' % (s, c) for s, c in lv["pieces"])
        sol = ", ".join(str(a) for a in lv["sol"])
        out.append('\t{"target": %d, "pieces": [%s], "sol": [%s]},' % (lv["target"], pieces, sol))
    out.append("]")
    out.append("")
    path = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "scripts", "level_data.gd")
    with open(path, "w", encoding="utf-8") as f:
        f.write("\n".join(out) + "\n")
    with open(os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "tools", "levels_preview.json"), "w") as f:
        json.dump(levels, f, indent=1)
    print("wrote", path, "with", len(levels), "levels")

if __name__ == "__main__":
    main()
