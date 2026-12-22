# port.py [project ...]: puts the shared window (top.lua, panel.lua, tail.lua) into every project's main.lua.
# Can be run again any time: it replaces what stands between the section headers. A project's own code is left alone.
import re, sys, os
HERE = os.path.dirname(os.path.abspath(__file__)); R = os.path.dirname(os.path.dirname(HERE))
rd = lambda n: open(os.path.join(HERE, n), encoding="utf8").read().replace("\r\n", "\n")
TOP, PANEL, TAIL, OWN = rd("top.lua"), rd("panel.lua"), rd("tail.lua"), rd("own.lua")
# the painting's shape, what the game is called until Roblox says, and the names of the two figures on the home page
# what they were called before: a copy still running under the old name is shut down like one under the new name
OLD = { "nightwatch": "eve", "babel": "enos", "wrath": "kenan" }
P = {
    "adam": (2.2026, "Legends Of Speed", "Money", "Level", "true"),
    "nightwatch": (1.9819, "Deadline", "Money", "Level", "true"),
    "babel": (1.8991, "Ore Tycoon", "Money", "Progress", 'doing ~= "off" and doing ~= "starting in a moment"'),
    "wrath": (1.8898, "Dungeon Quest", "Gold", "Level", 'doing ~= "off" and doing ~= "in the lobby"'),
    "kanagawa": (1.8913, "Surfing", "XP", "Level", 'doing ~= "off"'),
    "rebel": (1.8853, "Balanced Craftwars Overhaul", "Cash", "Rank", 'doing ~= "off"'),
}
# names of settings are written Like This everywhere
CASE = { "adam": ["Auto farm", "Auto orbs", "Auto gems", "Auto rebirth", "Collect calls per second", "Remote calls / sec", "Auto win races", "Auto join races", "Hoops & chests", "Hoops follow you",
    "Hide hoops", "Collect hoops", "Collect chests", "Open amount", "Open crystals", "Go to crystal", "Auto daily rewards", "Redeem all codes", "Spam duplicate", "Auto evolve", "Delete all",
    "Delete selected", "Keep only selected", "Apply speed", "Apply jump", "Rejoin server"] }
SMALL = { "per", "to", "of", "and" }
def own(name):
    m = re.search(r"^--\[\[ %s \]\]\n(.*?)^--\[\[ end \]\]$" % re.escape(name), OWN, re.S | re.M)
    return m.group(1) if m else ""
def head(s, name, start=0):
    m = re.compile(r"^-{90,} " + re.escape(name) + r"\b.*$", re.M).search(s, start)
    assert m, "no section " + name
    return m.start()
def cutfn(s, name, a, b):
    """take a top-level function (and the comment right above it) out of s[a:b]"""
    m = re.compile(r"(?:^--(?!-{40})[^\n]*\n)*^local function %s\(.*?^end\n" % name, re.S | re.M).search(s, a, b)
    return (s[:m.start()] + s[m.end():], b - (m.end() - m.start())) if m else (s, b)

FONTS = '''-- fonts: Eden's own cuts of Inter and Pinyon Script (both SIL Open Font License), with the design's letter-spacing built in
local function loadFamily(family, faces)
	local list = {}
	for _, f in ipairs(faces) do
		local path = FONTS .. "/" .. f[1]
		if not exists(path) then
			local body = httpGet(REPO .. "shared/assets/fonts/" .. f[1])
			if #body < 20000 then error("no font") end
			writefile(path, body)
		end
		table.insert(list, { name = f[3], weight = f[2], style = "normal", assetId = getcustomasset(path) })
	end
	local json = FONTS .. "/" .. family .. ".json"
	writefile(json, HttpService:JSONEncode({ name = family, faces = list }))
	return getcustomasset(json)
end
local SANS, HEADING, TABS_, PINYON
if CONFIG.CustomFonts then
	pcall(function() SANS = loadFamily("EdenSans", { { "EdenSans-Regular.ttf", 400, "Regular" }, { "EdenSans-Medium.ttf", 500, "Medium" },
		{ "EdenSans-SemiBold.ttf", 600, "SemiBold" }, { "EdenSans-Bold.ttf", 700, "Bold" } }) end)
	pcall(function() HEADING = loadFamily("EdenSansHead", { { "EdenSans-Head.ttf", 400, "Regular" } }) end)
	pcall(function() TABS_ = loadFamily("EdenSansTab", { { "EdenSans-Tab.ttf", 400, "Regular" } }) end)
	pcall(function() PINYON = loadFamily("EdenScript", { { "EdenScript-Regular.ttf", 400, "Regular" } }) end)
end
F = function(weight)
	if SANS then return Font.new(SANS, weight or Enum.FontWeight.Regular) end
	return Font.new("rbxasset://fonts/families/GothamSSm.json", weight or Enum.FontWeight.Regular)
end
HEAD = HEADING and Font.new(HEADING) or F(Enum.FontWeight.Bold)
TABFONT = TABS_ and Font.new(TABS_) or F(Enum.FontWeight.SemiBold)
SCRIPT = PINYON and Font.new(PINYON) or Font.fromEnum(Enum.Font.Fondamento)
end

'''

def port(name):
    ar, title, money, life, busy = P[name]
    path = os.path.join(R, name, "main.lua")
    s = open(path, encoding="utf8", newline="").read().replace("\r\n", "\n")
    fill = lambda t: (t.replace("@NAME@", name.capitalize()).replace("@name@", name).replace("@old@", OLD.get(name, name)).replace("@AR@", str(ar))
                      .replace("@MONEY@", money).replace("@LIFE@", life).replace("@BUSY@", busy))
    # pictures
    s, n = re.subn(r"^local ASSETS = \{\n.*?^\}\n", lambda m: '''local ASSETS = {
	glow = "shared/assets/glow.png",
	painting = "%s/assets/painting.jpg",
	painting_dim = "%s/assets/painting-dim.jpg",
	vignette = "shared/assets/ui/vignette.png",
	vignette_dim = "shared/assets/ui/vignette-dim.png",
	grain = "shared/assets/ui/grain.png",
}
''' % (name, name), s, count=1, flags=re.S | re.M); assert n == 1
    if '\t"search",\n' not in s: s = s.replace('\t"scan",\n', '\t"scan",\n\t"search",\n', 1)
    assert '\t"search",\n' in s
    s = s.replace('and string.sub(body, 2, 4) == "PNG" then', 'and (string.sub(body, 2, 4) == "PNG" or string.sub(body, 1, 2) == "\\255\\216") then')
    s = s.replace('\twhile left > 0 do task.wait() end\n', '\tlocal since = os.clock()\n\twhile left > 0 and os.clock() - since < 30 do task.wait() end\n')   # one hanging download doesn't hold up the rest
    assert '"\\255\\216"' in s
    # fonts
    s = re.sub(r"^local IMG, F, SCRIPT(, HEAD, TABFONT)? = .*$", "local IMG, F, SCRIPT, HEAD, TABFONT = {}, nil, nil, nil, nil", s, count=1, flags=re.M)
    i = re.search(r"^-- fonts\b", s, re.M).start(); s = s[:i] + FONTS + s[head(s, "helpers"):]
    # the game's name, as it's written
    if not re.search(r"^local GAME_TITLE", s, re.M):
        i = head(s, "sUNC"); s = s[:i] + 'local GAME_TITLE = "%s"\n\n' % title + s[i:]
    s = re.sub(r'^local GAME_TITLE = ".*"$', 'local GAME_TITLE = "%s"' % title, s, count=1, flags=re.M)
    s = s.replace("GAME_TITLE = string.upper(info.Name)", "GAME_TITLE = info.Name")
    # window and controls
    s = s[:head(s, "helpers")] + fill(TOP) + fill(own(name + " controls")) + s[head(s, "engine"):]
    # the page kit
    before = fill(own(name + " before panel"))
    if before: s = s.replace(before, "")
    a = head(s, "panel", head(s, "engine")); b = head(s, "tab contents", a)
    s = s[:a] + before + fill(PANEL) + s[b:]
    # what the pages used to draw themselves
    a = head(s, "tab contents"); b = head(s, "tab switching", a)
    for f in ("KeyRow", "InputRow", "TextBlock", "StatusRow", "SecretRow", "Chips", "buildPanel"): s, b = cutfn(s, f, a, b)
    c = s[a:b]
    c = c.replace("GS[key], function(v) GS[key] = v end)\nend", "GS[key], function(v) GS[key] = v end, key)\nend")
    c = c.replace("GS[key], function(v) GS[key] = v end, width)\nend", "GS[key], function(v) GS[key] = v end, width, key)\nend")
    extra = own(name + " rows")
    if extra and extra not in c: k = c.index("\n") + 1; c = c[:k] + extra + c[k:]
    for t in CASE.get(name, ()): c = c.replace('"%s"' % t, '"%s"' % " ".join(w if w in SMALL else w[0].upper() + w[1:] for w in t.split(" ")))
    c = c.replace('cap .. " rarities"', 'cap .. " Rarities"')
    for old, new_ in re.findall(r"^--\[\[ %s swap \]\]\n(.*?)^--\[\[ for \]\]\n(.*?)^--\[\[ end \]\]$" % name, OWN, re.S | re.M):
        if "\n" not in old.rstrip("\n"): old, new_ = old.rstrip("\n"), new_.rstrip("\n")   # one line: a piece of one
        if old in c: c = c.replace(old, new_)
        else: assert new_ in c, "swap: " + old[:80]
    s = s[:a] + c + fill(TAIL)
    open(path, "w", encoding="utf8", newline="\n").write(s)
    print(name, len(s.split("\n")), "lines")

for n in sys.argv[1:] or P: port(n)
