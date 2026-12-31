"""mist/bossplan.lua: what each dungeon boss does at which health, per difficulty, worked out by the Dungeons mod's own code.
Run it after a boss changed:  python3 make_bossplan.py [xi-dungeons folder]"""
import re,glob,os,sys,subprocess
D=sys.argv[1] if len(sys.argv)>1 else os.path.expanduser('~/Projects/xi-dungeons'); L=D+'/mod/files/dungeons/lua/'
s=open(L+'dungeons.lua').read()
tiers=re.search(r'^D\.tiers\s*=\s*\n\{.*?^\}',s,re.M|re.S)[0]; plan=re.search(r'^D\.extra = .*?^end\n',s,re.M|re.S)[0]
code='local any; any = setmetatable({}, { __index = function() return any end, __call = function() return any end })\nxi = setmetatable({ dungeons = { places = {} } }, { __index = function() return any end })\nlocal D = {}\n'+tiers+'\n'+plan+'\nlocal out = {}\nlocal function add(p) for _, st in ipairs(p.steps or {}) do for _, m in ipairs(st.mobs or {}) do if m.tricks then local t = {}; for n, tier in ipairs(D.tiers) do local q = {}; for i, x in ipairs(D.planOf(tier, m)) do q[i] = string.format("{ \'%s\', %d }", x[1], x[2]) end; t[n] = "{ " .. table.concat(q, ", ") .. " }" end; out[#out + 1] = string.format("    [%q] = { %s },", m.name, table.concat(t, ", ")) end end end end\n'
for f in sorted(glob.glob(L+'dungeons_*.lua')):
    if re.search('pops|spots|settings',f): continue
    code+=f'dofile("{f}")\n'
code+='local l = {}; for _, p in pairs(xi.dungeons.places) do l[#l + 1] = p end; table.sort(l, function(a, b) return a.order < b.order end); for _, p in ipairs(l) do add(p) end\n'
code+='print(table.concat(out, "\\n"))'
r=subprocess.run(['luajit','-'],input=code,capture_output=True,text=True)
if r.returncode: sys.exit(r.stderr[:600])
o='-- what each dungeon boss does at which part of its health, on Normal, Heroic and Mythic (made by make_bossplan.py)\nreturn {\n'+r.stdout+'}\n'
open(os.path.dirname(os.path.abspath(__file__))+'/addon/mistglass/mist/bossplan.lua','w').write(o); print(r.stdout.count('\n'),'bosses')
