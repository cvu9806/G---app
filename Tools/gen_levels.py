"""Generates and verifies Cozy Closet levels. Run: python3 Tools/gen_levels.py CozyCloset/Resources/levels.json
Rules here MUST match LevelEngine.swift: place a folded item on an empty shelf or on the
same item, capacity limit; shelf-to-shelf moves move the top item. Win = basket empty,
every non-empty shelf full and uniform, row rules satisfied."""
import json, random, sys
from collections import deque

def solve(lv, limit=400000):
    cap, n, cols = lv["capacity"], lv["shelfCount"], lv["columns"]
    rows_rule = [(r["kind"], r["row"]) for r in lv["rules"] if r["type"] == "kindRow"]
    basket = [b for b in lv["basket"] if b != "keepsake"]
    start = (tuple(tuple(s) for s in lv["shelves"]), 0)
    def won(sh, bi):
        if bi < len(basket): return False
        for i, s in enumerate(sh):
            if not s: continue
            if len(s) != cap or any(x != s[0] for x in s): return False
            kind = s[0].split(":")[1]
            for k, r in rows_rule:
                if kind == k and i // cols != r: return False
        return True
    def can(s, item): return len(s) < cap and (not s or s[-1] == item)
    seen = {start: None}; q = deque([(start, 0)])
    while q:
        (sh, bi), d = q.popleft()
        if won(sh, bi):
            path = []; cur = (sh, bi)
            while seen[cur] is not None:
                prev, mv = seen[cur]; path.append(mv); cur = prev
            lv["_solution"] = path[::-1]
            return d
        if len(seen) > limit: return None
        nxt = []
        if bi < len(basket):
            it = basket[bi]
            for i in range(n):
                if can(sh[i], it):
                    l = list(sh); l[i] = sh[i] + (it,); nxt.append(((tuple(l), bi + 1), [-1, i]))
        for i in range(n):
            if not sh[i]: continue
            it = sh[i][-1]
            for j in range(n):
                if j != i and can(sh[j], it):
                    l = list(sh); l[i] = sh[i][:-1]; l[j] = sh[j] + (it,); nxt.append(((tuple(l), bi), [i, j]))
        for st, mv in nxt:
            if st not in seen:
                seen[st] = ((sh, bi), mv); q.append((st, d + 1))
    return -1  # unsolvable

def dead_end_rate(lv, trials=300, rng=None):
    """Share of random-but-sensible playthroughs that get stuck (no legal move for the basket item)."""
    rng = rng or random.Random(1)
    cap, n = lv["capacity"], lv["shelfCount"]
    basket = [b for b in lv["basket"] if b != "keepsake"]
    stuck = 0
    for _ in range(trials):
        sh = [list(s) for s in lv["shelves"]]
        ok = True
        for it in basket:
            opts = [i for i in range(n) if len(sh[i]) < cap and (not sh[i] or sh[i][-1] == it)]
            if not opts: ok = False; break
            sh[rng.choice(opts)].append(it)
        stuck += 0 if ok else 1
    return stuck / trials

def make(rng, types, n, cap, cols, rules, preplaced, mixed):
    items = [t for t in types for _ in range(cap)]
    rng.shuffle(items)
    shelves = [[] for _ in range(n)]
    pre, basket = items[:preplaced], items[preplaced:]
    for it in pre:
        if mixed:
            opts = [i for i in range(n) if len(shelves[i]) < cap - 1]
        else:
            opts = [i for i in range(n) if len(shelves[i]) < cap - 1 and (not shelves[i] or shelves[i][-1] == it)]
        if not opts: basket.append(it); continue
        shelves[rng.choice(opts)].append(it)
    rng.shuffle(basket)
    return {"capacity": cap, "shelfCount": n, "columns": cols, "rules": rules, "shelves": shelves, "basket": basket}

PLAN = [
  # id, client, types, shelves, cap, cols, rules, preplaced, mixed, keepsakePos, minOpt, maxDead
  (1, "lee",    ["blush:towel", "sage:towel"], 4, 3, 2, [], 2, False, None, 0, 1.0),
  (2, "lee",    ["blush:towel", "sage:towel", "butter:towel"], 5, 3, 3, [], 3, True, 3, 0, 1.0),
  (3, "lee",    ["blush:towel", "sage:towel", "denim:towel"], 4, 3, 2, [], 3, True, None, 0, 1.0),
  (4, "jordan", ["denim:top", "butter:top", "sage:top"], 4, 4, 2, [], 4, True, None, 0, 1.0),
  (5, "jordan", ["denim:top", "butter:top", "blush:top", "lilac:top"], 6, 3, 3, [], 5, True, 6, 0, 1.0),
  (6, "jordan", ["denim:top", "butter:top", "blush:top", "sage:top"], 5, 4, 3, [], 6, True, None, 0, 1.0),
  (7, "ava",    ["blush:top", "denim:bottom", "sage:bottom"], 6, 3, 3, [{"type":"kindRow","kind":"top","row":0},{"type":"kindRow","kind":"bottom","row":1}], 3, True, None, 0, 1.0),
  (8, "ava",    ["blush:top", "butter:top", "denim:bottom", "sage:bottom"], 6, 3, 3, [{"type":"kindRow","kind":"top","row":0},{"type":"kindRow","kind":"bottom","row":1}], 5, True, 2, 0, 1.0),
  (9, "ava",    ["blush:top", "butter:top", "lilac:top", "denim:bottom", "sage:bottom"], 6, 3, 3, [{"type":"kindRow","kind":"top","row":0},{"type":"kindRow","kind":"bottom","row":1}], 6, True, None, 0, 1.0),
  (10, "rose",  ["clay:sweater", "sage:sweater", "butter:scarf"], 6, 3, 3, [{"type":"kindRow","kind":"sweater","row":0},{"type":"kindRow","kind":"scarf","row":1}], 4, True, 4, 0, 1.0),
  (11, "rose",  ["clay:sweater", "lilac:sweater", "butter:scarf", "blush:scarf"], 6, 3, 3, [{"type":"kindRow","kind":"sweater","row":0},{"type":"kindRow","kind":"scarf","row":1}], 5, True, 7, 0, 1.0),
  (12, "rose",  ["clay:sweater", "sage:sweater", "butter:scarf", "denim:scarf"], 6, 4, 3, [{"type":"kindRow","kind":"sweater","row":0},{"type":"kindRow","kind":"scarf","row":1}], 7, True, 9, 0, 1.0),
  (13, "parkers", ["butter:kids", "sage:kids", "denim:top"], 6, 3, 3, [{"type":"kindRow","kind":"kids","row":1}], 4, True, None, 0, 1.0),
  (14, "parkers", ["butter:kids", "blush:kids", "denim:top", "clay:top"], 6, 3, 3, [{"type":"kindRow","kind":"kids","row":1}], 5, True, 5, 0, 1.0),
  (15, "parkers", ["butter:kids", "blush:kids", "denim:top", "clay:top"], 6, 4, 3, [{"type":"kindRow","kind":"kids","row":1}], 7, True, 8, 0, 1.0),
]

KEEPSAKES = {2: "napkin", 5: "jersey", 8: "clip", 10: "letters", 11: "thimble", 12: "photo", 14: "drawing", 15: "sock"}

def main(out):
    rng = random.Random(20261207)
    levels = []
    for (lid, client, types, n, cap, cols, rules, pre, mixed, kpos, _, _) in PLAN:
        best = None
        for attempt in range(120):
            lv = make(rng, types, n, cap, cols, rules, pre, mixed)
            opt = solve(lv)
            if opt is None or opt < 0: continue
            dead = dead_end_rate(lv)
            # want some challenge that grows with level id, but still solvable
            target = min(0.15 + lid * 0.04, 0.75)
            score = abs(dead - target)
            if best is None or score < best[0]:
                best = (score, lv, opt, dead)
            if score < 0.05: break
        _, lv, opt, dead = best
        if kpos is not None:
            lv["basket"].insert(min(kpos, len(lv["basket"]) - 1), "keepsake")  # never last: the win needs an empty basket
        lv.update({"id": lid, "clientId": client, "par": opt + max(2, opt // 4), "solution": lv["_solution"]})
        if kpos is not None: lv["keepsakeId"] = KEEPSAKES[lid]
        levels.append({k: lv[k] for k in ["id","clientId","columns","shelfCount","capacity","shelves","basket","rules","par","keepsakeId","solution"] if k in lv})
        print(f"L{lid:2} {client:8} opt={opt:3} par={lv['par']:3} deadEnd={dead:.2f}", file=sys.stderr)
    body = ",\n".join("  " + json.dumps(l, separators=(",", ":")) for l in levels)
    open(out, "w").write('{\n "levels": [\n' + body + "\n ]\n}\n")

if __name__ == "__main__":
    main(sys.argv[1])
