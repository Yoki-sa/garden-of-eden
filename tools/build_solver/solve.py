import os, re, csv, sys, functools
SCR, CSV = sys.argv[1], sys.argv[2]
WEAPON = sys.argv[3]
files = {}
for fn in os.listdir(SCR):
    if fn.endswith(".lua"): files[fn] = fn
def read(fn):
    s = open(os.path.join(SCR, fn), encoding="utf-8", errors="replace").read()
    m = re.search(r"^-- same code as (\S+)", s, re.M)
    if m and m.group(1) in files:
        body = open(os.path.join(SCR, m.group(1)), encoding="utf-8", errors="replace").read()
        return s.splitlines()[0], body
    return s.splitlines()[0], s
def tbl_block(s, key):
    i = s.find(key + " = {")
    if i < 0: return None
    j = s.index("{", i); d = 0
    for k in range(j, len(s)):
        if s[k] == "{": d += 1
        elif s[k] == "}":
            d -= 1
            if d == 0: return s[j:k+1]
    return None
def entries(block):
    out, d, start = [], 0, None
    for k, ch in enumerate(block):
        if ch == "{":
            d += 1
            if d == 2: start = k
        elif ch == "}":
            if d == 2: out.append(block[start:k+1])
            d -= 1
    return out
def sval(e, key):
    m = re.search(r'(?<![a-z_])' + key + r' = "([^"]*)"', e); return m.group(1) if m else None
items = {}   # class -> list of item dicts
TREE = os.path.join(os.path.dirname(SCR), "tree.txt")
lines = open(TREE, encoding="utf-8", errors="replace").read().splitlines()
start = next(i for i, l in enumerate(lines) if l.startswith("  attachments  ["))
hdr2file = {}
for fn in files:
    if fn[0].isdigit():
        with open(os.path.join(SCR, fn), encoding="utf-8", errors="replace") as fh: hdr2file[fh.readline().strip()[3:]] = fn
stack = [(2, "attachments", "Folder")]
for l in lines[start + 1:]:
    m = re.match(r"^( *)(\S.*?)  \[(\w+)\]", l)
    if not m: continue
    ind, name, klass = len(m.group(1)), m.group(2), m.group(3)
    if ind <= 2: break
    while stack and stack[-1][0] >= ind: stack.pop()
    parent = stack[-1] if stack else None
    stack.append((ind, name, klass))
    if klass != "ModuleScript" or not parent or parent[2] != "ModuleScript" or name in ("attributes", "runtime_properties"): continue
    path = "ReplicatedStorage." + ".".join(x[1] for x in stack)
    fn = hdr2file.get(path)
    if not fn: continue
    head, s = read(fn)
    cls = parent[1]
    mp = tbl_block(s, "map")
    slots = []
    if mp:
        for e in entries(mp):
            c = sval(e, "class")
            if not c: continue
            mt = re.search(r'mount_type = (\{[^}]*\}|"[^"]*")', e)
            mts = re.findall(r'"([^"]*)"', mt.group(1)) if mt else None
            iw = re.findall(r'"([^"]+)"', tbl_block(e, "incompatible_with_when_mounted") or "")
            slots.append((c, sval(e, "default"), tuple(mts) if mts else None, tuple(iw)))
    mtb = tbl_block(s, "mountable_types")
    mountable = set(re.findall(r'\[?"?([A-Za-z0-9_.!-]+)"?\]? = true', mtb)) if mtb else None
    inc = re.findall(r'"([^"]+)"', tbl_block(s, "incompatible_attachments") or "")
    cat = sval(s, "incompatible_category")
    if cat is None:
        cb = tbl_block(s, "incompatible_category")
        cat = re.findall(r'"([^"]+)"', cb) if cb else None
    disp = tbl_block(s, "display") or ""
    items.setdefault(cls, []).append(dict(name=name, slots=slots, mountable=mountable, inc=inc, cat=cat, pretty=sval(disp, "name") or name, gp="gamepass_requirements" in s, unknown=("Empty bytecode" in s or "-- Decompile" not in s and "return" not in s)))
RAILS = set()
for fn in files:
    if fn[0].isdigit():
        hd, body = read(fn)
        if ("is_rail = true" in body or "is_single_mount_rail = true" in body) and hd.startswith("-- ReplicatedStorage.attachments."):
            RAILS.add(hd.strip().split(".")[-1])
print("rails", sorted(RAILS))
print("classes", len(items), "items", sum(len(v) for v in items.values()))
rows = list(csv.reader(open(os.path.join(CSV, "csv_stats.csv"), encoding="utf-8-sig"))); H = {k: i for i, k in enumerate(rows[1])}
stats = {}
for r in rows[2:]:
    if r[2]:
        g = lambda k: float(r[H[k]]) if r[H[k]] not in ("", None) else 0.0
        stats[r[2]] = dict(dmg=g("bullet_damage"), rate=g("fire_rate"), vel=g("bullet_velocity"), cap=g("magazine_capacity"), w=g("weight"), price=g("price"))
def fits(it, mts):
    mt = it["mountable"]
    if mt is not None:
        weap = [k for k in mt if k.startswith("WEAPON_")]
        if weap and ("WEAPON_" + WEAPON) not in weap: return False
    if mts is None or mt is None: return True
    ok = False
    for v in mts:
        if v.startswith("!"):
            if v[1:] in mt: return False
            ok = True
        elif v in mt: ok = True
    return ok
SKIP = {c for c in ["ammo_762x51","ammo_556x45"]}          # ammo picked separately (damage comes from the calibre)
def key(t): return (round(t[0], 4), round(t[1], 4), round(t[2], 2), t[3], -round(t[4], 3))
ZERO = (0.0, 0.0, 0.0, 0.0, 0.0)
def add(a, b): return tuple(x + y for x, y in zip(a, b))
@functools.lru_cache(None)
def best(cls, default, mts, depth=0):
    if cls in SKIP or cls.startswith("ammo_") or depth > 14: return ZERO, ()
    # a part whose module the dump couldn't read has unknown rules: only the slot's own default (the game
    # guarantees it fits) or ammo (any round of the magazine's calibre fits) may be used
    cands = [it for it in items.get(cls, []) if fits(it, mts) and not it["gp"]
             and (not it["unknown"] or it["name"] == default or cls.startswith("ammo_"))]
    opts = []
    if default is None and not cls.startswith("magazine_"): opts.append((ZERO, ()))   # optional slot: may stay empty (a gun always keeps a magazine)
    for it in cands:
        st = stats.get(it["name"], dict(dmg=0, rate=0, vel=0, cap=0, w=0))
        tot = (st["dmg"], st["rate"], st["vel"], st["cap"], st["w"]); picks = [(cls, it["pretty"])]
        for c, d, m, _iw in it["slots"]:
            v, p = best(c, d, m, depth + 1); tot = add(tot, v); picks += list(p)
        opts.append((tot, tuple(picks)))
    if not opts: return ZERO, ()
    return max(opts, key=lambda o: key(o[0]))
import json
if len(sys.argv) > 6:
    allp = {}
    for c, lst in items.items():
        for it in lst: allp[it["name"]] = {"class": c, "slots": it["slots"], "unknown": it["unknown"], "price": stats.get(it["name"], {}).get("price", 0), "mountable": sorted(it["mountable"]) if it["mountable"] is not None else None, "inc": it["inc"], "cat": it["cat"], "gp": it["gp"]}
    json.dump({"parts": allp, "rails": sorted(RAILS)}, open(sys.argv[6], "w"))
ROOT_MT = tuple(x for x in os.environ.get("ROOT_MT", "").split(",") if x) or None   # the gun's root slot mount_type
# ROOTS="class:default;class:default" for guns with several root slots (data.item.<gun>.defaults map)
if os.environ.get("ROOTS"):
    v, picks = ZERO, ()
    for r in os.environ["ROOTS"].split(";"):
        c, d = (r.split(":") + [""])[:2]
        rv, rp = best(c, d or None, None); v = add(v, rv); picks = picks + rp
else:
    v, picks = best(sys.argv[4], sys.argv[5], ROOT_MT)
print("TOTAL: damage +%.2f  fire rate +%.3f  velocity +%.0f  mag %d  weight %.2f" % v)
for c, p in picks: print(f"  {c:38} {p}")
print("SPEC")
for c, p in picks:
    it = next(x for x in items[c] if x["pretty"] == p)
    print(f'\t{{ "{c}", "{it["name"]}" }},  -- {p}')
