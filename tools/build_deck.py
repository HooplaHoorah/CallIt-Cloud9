#!/usr/bin/env python3
"""CALL-IT! Booth Edition - call deck builder.

Reads the official Sky's The Limit 2026 GRID data starter (a separate local clone,
never committed) and turns real Cloud9 match moments into call cards for the game.

    STL_DATA_DIR=../stl-hackathon-2026-grid-starter python tools/build_deck.py

Writes data_local/calls_deck.json, which is git-ignored: the deck is derived from
licensed data and must not be committed or redistributed. Player names are never used.
"""
import csv, json, os, pathlib, random, sys
from collections import defaultdict

try:
    from compression import zstd            # Python 3.14+
    def zopen(p): return zstd.open(p, "rt", encoding="utf-8")
except ImportError:
    import zstandard                        # pip install zstandard
    def zopen(p): return zstandard.open(p, "rt", encoding="utf-8")

DATA = pathlib.Path(os.environ.get("STL_DATA_DIR", "../stl-hackathon-2026-grid-starter"))
OUT = pathlib.Path(__file__).resolve().parent.parent / "data_local" / "calls_deck.json"
TEAMS = {"val": ("Cloud9", "Cloud9 GC"), "lol": ("Cloud9 Kia",)}

def events(path):
    with zopen(path) as f:
        for line in f:
            env = json.loads(line)
            for e in env["events"]:
                yield e

def is_c9(name, title):
    return name in TEAMS[title]

def actor_team(e, names):
    a = e["actor"]
    if a["type"] == "team":
        return names.get(a["id"], (a.get("state") or {}).get("name"))
    tid = (a.get("state") or {}).get("teamId")
    return names.get(tid)

def collect_names(path):
    names = {}
    for e in events(path):
        for side in ("actor", "target"):
            o = e.get(side) or {}
            if o.get("type") == "team":
                n = (o.get("state") or {}).get("name")
                if n: names[o["id"]] = n
    return names

def val_series(row, path):
    names = collect_names(path)
    cards, game, rnd = [], 0, 0
    score = defaultdict(int)
    first_kill = planted = None
    kills = defaultdict(int)
    mapname = "?"
    c9 = opp = None
    for e in events(path):
        t = e["type"]
        if t == "series-started-game":
            game += 1; rnd = 0; score.clear()
        elif t == "game-started-round":
            rnd += 1; first_kill = None; planted = False; kills.clear()
            m = ((e["actor"].get("state") or {}).get("map") or {}).get("name")
            if m: mapname = m.title()
            pre = dict(score)
        elif t == "player-killed-player" and rnd:
            team = actor_team(e, names)
            if first_kill is None: first_kill = team
            kills[e["actor"]["id"]] += 1
        elif t == "player-completed-plantBomb" and rnd:
            planted = True
        elif t == "team-won-round" and rnd:
            winner = names.get(e["actor"]["id"], (e["actor"].get("state") or {}).get("name"))
            teams = [n for n in names.values()]
            c9 = next((n for n in teams if is_c9(n, "val")), None)
            opp = next((n for n in teams if not is_c9(n, "val")), None)
            if not c9 or not opp:
                score[winner] += 1; continue
            ctx = f"{c9} vs {opp} · {row['event']} · Map {game} ({mapname}) · Round {rnd}"
            c9won = winner == c9
            if rnd in (1, 13):
                cards.append(dict(kind="val_pistol", context=ctx, prompt="Pistol round. Does Cloud9 take it?", a="C9 WINS", b="NOPE", yes=c9won))
            cs, os_ = pre.get(c9, 0), pre.get(opp, 0)
            if os_ - cs >= 3:
                cards.append(dict(kind="val_comeback", context=ctx, prompt=f"Cloud9 down {cs}-{os_}. Do they win this round?", a="C9 WINS", b="NOPE", yes=c9won))
            if first_kill:
                cards.append(dict(kind="val_firstblood", context=ctx, prompt="Who draws first blood this round?", a="CLOUD9", b=opp.upper(), yes=first_kill == c9))
            cards.append(dict(kind="val_plant", context=ctx, prompt="Does the spike go down this round?", a="PLANTED", b="NO PLANT", yes=bool(planted)))
            ace = any(v >= 5 for v in kills.values())
            cards.append(dict(kind="val_ace", context=ctx, prompt="Anybody ace this round?", a="ACE", b="NO ACE", yes=ace))
            score[winner] += 1
    return cards

def lol_series(row, path):
    names = collect_names(path)
    cards, game = [], 0
    firsts = {}
    def flush():
        if not firsts.get("_teams"): return
        c9, opp = firsts["_teams"]
        ctx = f"{c9} vs {opp} · {row['event']} · Game {game}"
        if "blood" in firsts:
            cards.append(dict(kind="lol_firstblood", context=ctx, prompt="Who draws first blood?", a="CLOUD9", b=opp.upper(), yes=firsts["blood"] == c9))
        if "tower" in firsts:
            cards.append(dict(kind="lol_firsttower", context=ctx, prompt="First tower goes to...", a="CLOUD9", b=opp.upper(), yes=firsts["tower"] == c9))
        if "drake" in firsts:
            cards.append(dict(kind="lol_firstdrake", context=ctx, prompt="Who slays the first dragon?", a="CLOUD9", b=opp.upper(), yes=firsts["drake"] == c9))
        if "baron" in firsts:
            cards.append(dict(kind="lol_baron", context=ctx, prompt="Who takes the first Baron?", a="CLOUD9", b=opp.upper(), yes=firsts["baron"] == c9))
        if "win" in firsts:
            cards.append(dict(kind="lol_win", context=ctx, prompt="Who wins this game?", a="CLOUD9", b=opp.upper(), yes=firsts["win"] == c9))
    for e in events(path):
        t = e["type"]
        if t == "series-started-game":
            flush(); game += 1; firsts = {}
            teams = list(dict.fromkeys(names.values()))
            c9 = next((n for n in teams if is_c9(n, "lol")), None)
            opp = next((n for n in teams if not is_c9(n, "lol")), None)
            if c9 and opp: firsts["_teams"] = (c9, opp)
            continue
        team = actor_team(e, names)
        if not team: continue
        if t == "player-killed-player": firsts.setdefault("blood", team)
        elif t in ("player-destroyed-tower", "team-destroyed-tower"): firsts.setdefault("tower", team)
        elif t.startswith("player-completed-slay") and t.endswith("Drake"): firsts.setdefault("drake", team)
        elif t == "player-completed-slayBaron": firsts.setdefault("baron", team)
        elif t == "team-won-game": firsts.setdefault("win", team)
    flush()
    return cards

def main():
    if not DATA.exists():
        sys.exit(f"Data not found at {DATA}. Set STL_DATA_DIR to your clone of stl-hackathon-2026-grid-starter.")
    cards = []
    for title, fn in (("val", val_series), ("lol", lol_series)):
        with open(DATA / title / "series.csv", newline="", encoding="utf-8") as f:
            for row in csv.DictReader(f):
                if not any(t in row["teams"] for t in TEAMS[title]): continue
                p = DATA / row["file"]
                if not p.exists(): continue
                try:
                    for c in fn(row, p): c["game"] = title; cards.append(c)
                except Exception as ex:
                    print("skip", row["series_id"], ex, file=sys.stderr)
    # Odds per call kind come from how often it really happened.
    by = defaultdict(list)
    for c in cards: by[c["kind"]].append(c)
    rng = random.Random(9)
    deck = []
    for kind, cs in by.items():
        rate = sum(c["yes"] for c in cs) / len(cs)
        rate = min(max(rate, 0.08), 0.92)
        # Keep rare outcomes in the deck: all "yes" cards for rare kinds, a sample of the rest.
        if rate < 0.3:
            pick = [c for c in cs if c["yes"]] + rng.sample([c for c in cs if not c["yes"]], min(len(cs), 3 * max(1, sum(c["yes"] for c in cs))) - sum(c["yes"] for c in cs))
        else:
            pick = rng.sample(cs, min(len(cs), 120))
        for c in pick:
            deck.append({"game": c["game"], "kind": kind, "context": c["context"], "prompt": c["prompt"],
                         "a": c["a"], "b": c["b"], "chance_a": round(rate, 3), "answer": 0 if c["yes"] else 1})
        print(f"{kind:16} {len(cs):5} found  yes-rate {rate:.2f}  kept {len(pick)}")
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(json.dumps({"source": "GRID via Sky's The Limit 2026 starter (licensed, do not redistribute)", "cards": deck}, indent=1), encoding="utf-8")
    print(f"wrote {len(deck)} cards -> {OUT}")

if __name__ == "__main__":
    main()
