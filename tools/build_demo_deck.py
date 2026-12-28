"""Build a small judge-demo deck from the local full deck.

GRID license: data may not be redistributed; small excerpts may be shown to judges.
So: ~40 cards, balanced across call types, no player names (the full deck has none),
written to data_demo/ which is git-ignored. It ships only inside the password-protected
web build for judges.
"""
import json, random, os, collections
SRC = "data_local/calls_deck.json"
OUT = "data_demo/demo_deck.json"
PER_KIND = 4
random.seed(9)
cards = json.load(open(SRC))["cards"]
by = collections.defaultdict(list)
for c in cards: by[c["kind"]].append(c)
demo = []
for kind, cs in sorted(by.items()):
    demo += random.sample(cs, min(PER_KIND, len(cs)))
os.makedirs("data_demo", exist_ok=True)
json.dump({"cards": demo, "note": "Judge demo excerpt of GRID-derived calls. Not for redistribution."}, open(OUT, "w"), indent=1)
print(len(demo), "cards ->", OUT)
