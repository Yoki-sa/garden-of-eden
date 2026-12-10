import json
D=json.load(open('parts.json')); P=D['parts']; RAILS=set(D['rails'])
# slot lists the dump couldn't read (module not streamed in yet), from parts of the same kind
P['5.56x45_centrefire_mag5100_100r_mag']['slots']=[['ammo_556x45','5.56x45_federal_m193_55gr_fmjbt',None,[]]]
P['holostar_aero_low_mount']['slots']=[['holostar_aero_series',None,None,[]]]
P['tt33_std_8rnd']['slots']=[['ammo_762x25',None,None,[]]]
exec(open('builds.py').read())
ROOTMT = {'MK-17': None, 'AR-15': ('regular',)}   # from data.item.<gun>.defaults map
def lua_str(s): return '"' + s.replace('\\','\\\\').replace('"','\\"') + '"'

def fits(name, mts, weapon):
    mt = P[name]['mountable']
    if mt is not None:
        mt = set(mt)
        weap = [k for k in mt if k.startswith('WEAPON_')]
        if weap and ('WEAPON_' + weapon) not in weap: return False, 'only for ' + ','.join(weap)
    if not mts or mt is None: return True, ''
    ok = False
    for v in mts:
        if v.startswith('!'):
            if v[1:] in mt: return False, 'slot refuses ' + v[1:]
            ok = True
        elif v in mt: ok = True
    return ok, '' if ok else ('slot wants %s, part mounts on %s' % (list(mts), sorted(mt)))

def parse(expr):
    def pat(p):
        p = p.strip()
        if p.startswith('$'):
            return ({'invert': True, 'type': 'category', 'name': p[2:]} if p[1:2] == '!' else {'type': 'category', 'name': p[1:]})
        return ({'invert': True, 'type': 'attachment', 'name': p[1:]} if p.startswith('!') else {'type': 'attachment', 'name': p})
    def por(e):
        parts = e.split('|'); n = pat(parts[0])
        for x in parts[1:]: n = {'op': 'OR', 'l': n, 'r': pat(x)}
        return n
    parts = expr.replace('\n', '').split('&'); n = por(parts[0])
    for x in parts[1:]: n = {'op': 'AND', 'l': n, 'r': por(x)}
    return n

out = []; report = []
for key, (w, roots, parts) in BUILDS.items():
    q = {}
    for i, pt in enumerate(parts): q.setdefault(pt[0], []).append(i)
    used = set(); prices = []; placed = []; problems = []; unverified = []
    def place(name, slot, picked):
        if name not in P: problems.append('unknown part ' + name); return []
        if picked and P[name]['class'] != slot[0]: problems.append('%s is a %s, slot wants %s' % (name, P[name]['class'], slot[0]))
        ok, why = fits(name, slot[2], w)
        if not ok: problems.append('%s does not mount here: %s' % (name, why))
        if P[name]['gp']: problems.append(name + ' needs a gamepass')
        if P[name]['unknown']:
            unverified.append(name)
            # rules unknown: only the slot's default, ammo, or the sight you already ran on the AR-15
            if picked and name != slot[1] and not slot[0].startswith('ammo_') and not name.startswith('holostar_aero'):
                problems.append(name + ': its rules are not in the dump and it is not the slot default')
        placed.append((name, slot))
        if picked: prices.append((name, int(P[name]['price'])))
        return [node(s) for s in P[name]['slots']]
    def node(slot):
        c, d = slot[0], slot[1]
        if c in RAILS:
            kids = []
            # a part may name the rail it belongs on (its mount type); otherwise the first rail of its class
            take = [i for i in q.get(c, []) if len(parts[i]) < 3 or (slot[2] and parts[i][2] in slot[2])]
            for i in take:
                q[c].remove(i); used.add(i); n = parts[i][1]
                sub = place(n, slot, True)
                kids.append('{' + lua_str(n) + ', {' + ', '.join(sub) + '}, "0.500"}')
            return '{"", {' + ', '.join(kids) + '}}'
        pick = None
        if q.get(c): i = q[c].pop(0); used.add(i); pick = parts[i][1]
        name = pick or d
        if not name: return 'false'
        sub = place(name, slot, bool(pick))
        return '{' + (lua_str(pick) if pick else '""') + (', {' + ', '.join(sub) + '}' if sub else '') + '}'
    tree = ', '.join(node((rc, rd, rm, [])) for rc, rd, rm in roots)
    for i in range(len(parts)):
        if i not in used: problems.append('not placed: ' + parts[i][1])
    # incompatibility patterns, as check_compatibility evaluates them
    info = []
    for n, slot in placed:
        info.append(('attachment', n))
        cat = P[n]['cat']
        for cc in ([cat] if isinstance(cat, str) else (cat or [])): info.append(('category', cc))
    names = {n for n, _ in placed}
    pats = []
    for n, slot in placed:
        for p in P[n]['inc']: pats.append((n, p))
        for p in (slot[3] if len(slot) > 3 else []): pats.append((n + ' (slot)', p))
    def ev(t):
        if 'op' not in t:
            if t['name'].startswith('WEAPON_'):
                hit = (t['name'] == 'WEAPON_' + w)
                return hit != bool(t.get('invert'))
            if t.get('invert'): return t['name'] not in names
            return any(ty == t['type'] and nm == t['name'] for ty, nm in info)
        a, b = ev(t['l']), ev(t['r'])
        return (a and b) if t['op'] == 'AND' else (a or b)
    for src, p in pats:
        if ev(parse(p)): problems.append('incompatible: %s rules out "%s"' % (src, p))
    if len(placed) > 200: problems.append('over 200 parts')
    report.append((key, len(placed), problems, sorted(set(unverified))))
    out.append('TREES["%s"] = { %s }' % (key, tree))
    out.append('PRICES["%s"] = { ' % key + ', '.join('[%s] = %d' % (lua_str(n), p) for n, p in prices) + ' }')
open('trees.lua', 'w').write('\n'.join(out) + '\n')
for key, n, pr, un in report:
    print('==', key, n, 'parts placed')
    print('   problems:', pr or 'none')
    print('   rules not in the dump (module not streamed):', un)
