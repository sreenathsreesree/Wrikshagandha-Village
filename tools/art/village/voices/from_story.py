"""Collects every spoken line of Part One from its chapters (scripts/village/village_chapter_*.gd,
the shadow tale, the first lamp) and adds those that are new to the scripts of the voices here
(malli.txt, keeper.txt, ...), each with the feeling that stands beside it.
    python from_story.py [--list]      then record them with make_voices.py (NEW=1)"""
import os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__)); GAME = os.path.join(HERE, "../../../../scripts/village")
WHO = dict(malli="malli", keeper="keeper", anu="anu", meera="meera", kumar="kumar", ravi="ravi", aunty="villager", uncle="villager2", crier="villager3", neighbour="villager4", granny="villager5", boy="villager6", girl="villager7")
TONES = ("plain", "amused", "wonder", "tender", "sad", "firm", "call", "low")
found = []


def add(who, words, tone): found.append((WHO[who], words, tone if tone in TONES else "plain"))


for name in ("one", "two", "three", "four"):
    text = open(f"{GAME}/village_chapter_{name}.gd", encoding="utf-8").read(); leads = [(m.start(), m.group(1)) for m in re.finditer(r'\.lead\("(\w+)"', text)]
    lead_of = lambda at: [w for p, w in leads if p < at][-1]
    for m in re.finditer(r'\["(\w+)", "([^"]+)"(?:, "(\w*)")?', text):
        if m.group(1) in WHO: add(m.group(1), m.group(2), m.group(3) or "amused")
    for m in re.finditer(r'\[0\.\d+, "([^"]+)"(?:, "(\w+)")?\]', text): add(m.group(2) or lead_of(m.start()), m.group(1), "call" if name == "one" and "!" in m.group(1) or m.group(2) else "tender")
    for m in re.finditer(r'"calls": \[([^\]]+)\]', text): [add(lead_of(m.start()), w, "call") for w in re.findall(r'"([^"]+)"', m.group(1))]
    for m in re.finditer(r'bark\("(\w+)", "([^"]+)"\)', text): add(m.group(1), m.group(2), "call")
    for m in re.finditer(r'"(\w+)", "([^"]+)", Vector2', text): add(m.group(1), m.group(2), "call" if "!" in m.group(2) else "amused")
tale = open(f"{GAME}/village_shadow_tale.gd", encoding="utf-8").read(); [add("keeper", w, t) for w, t in re.findall(r'\["([^"]+)", "(\w+)"\]', tale)]
add("anu", re.search(r'IT_IS_YOURS := "([^"]+)"', open(f"{GAME}/village_moment_flame.gd", encoding="utf-8").read()).group(1), "wonder")
new = {}
for who, words, tone in found:
    file = f"{HERE}/{who}.txt"; had = [re.sub(r"\[\w+\] ?", "", l).strip() for l in open(file, encoding="utf-8").read().splitlines()]
    if words not in had and words not in [w for w, _ in new.get(who, [])]: new.setdefault(who, []).append((words, tone))
for who, lines in new.items():
    if "--list" in sys.argv: [print(who, f"[{t}] {w}") for w, t in lines]; continue
    old = open(f"{HERE}/{who}.txt", encoding="utf-8").read(); open(f"{HERE}/{who}.txt", "a", encoding="utf-8").write(("" if old.endswith("\n") else "\n") + "".join(f"[{t}] {w}\n" for w, t in lines))
print({w: len(l) for w, l in new.items()}, "longest", max(len(w) for _, w, _ in found))
