"""Writes addon/mistglass/maps/marks.lua: the places of every quest and mission, and what is worth knowing of each area
(ways out, home points, shops and so on), from an XI: Forever Offline server folder (LandSandBoat, GPLv3).
usage: make_marks.py <server folder> [places.tsv]     Run it again after a Forever update. places.tsv: see walkthrough_places.lua."""
import os,re,sys,glob
import yaml
S=sys.argv[1];OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'addon/mistglass/maps/marks.lua')
Load=getattr(yaml,'CSafeLoader',yaml.SafeLoader)
norm=lambda s:re.sub(r'[^a-z0-9]','',s.lower())
LATER={'abyssea','soa','rov','tvr','voidwatch','daily_tally','wotg'}
# --- the areas: their people and things, and the ways out
ids={}
for l in open(glob.glob(S+'/scripts/enum/zone*.lua')[0],encoding='utf-8'):
    m=re.match(r'\s*([A-Z][A-Z0-9_]+)\s*=\s*(\d+)',l)
    if m:ids[m[1]]=int(m[2])
zid={norm(k):v for k,v in ids.items()};real={zid[norm(d)]:d for d in os.listdir(S+'/scripts/zones') if norm(d) in zid};npcs={};exits={};folder={};mobs={}
def load(z):
    i=zid.get(norm(z));
    if i is None:return z,None,None,None,None
    d=f'{S}/data/zones/{z}/'
    def rd(f):
        try:return yaml.load(open(d+f,encoding='utf-8'),Loader=Load) or {}
        except FileNotFoundError:return {}
    a=rd('npcs.yaml');b=rd('zone.yaml');c=rd('mobs.yaml')
    a=a.get('npcs',a);return z,i,a,b,c
def spot(v):
    at=v.get('at') if isinstance(v,dict) else None
    return (at[0],at[2],at[1]) if isinstance(at,list) and len(at)>=3 and any(at[:3]) else None

# --- the scripts: which people and things a quest or mission uses, by area
AREAS={'otherAreas':'other','crystalWar':'wotg','ahtUrhgan':'toau'}
def numbers(path,kind):
    """xi.quest.id.<area>.<NAME> = number, from scripts/globals/quests.lua and missions.lua"""
    out={};log=None;text=open(path,encoding='utf-8').read()
    logs={}
    for m in re.finditer(r'\[xi\.(?:mission\.log_id|questLog)\.(\w+)\]\s*=\s*\'(\w+)\'',text):logs[m[1]]=m[2]
    for l in text.split('\n'):
        m=re.match(r'\s*\[xi\.(?:mission|quest)\.area\[xi\.(?:mission\.log_id|questLog)\.(\w+)\]\]\s*=',l)
        if m:log=logs.get(m[1],m[1].lower());out.setdefault(log,{});continue
        m=re.match(r'\s*([A-Z][A-Z0-9_]+)\s*=\s*(\d+)\s*,',l)
        if m and log:out[log].setdefault(m[1],int(m[2]))
        elif re.match(r'^\S',l) and l[0]=='}':log=None
    return out
SMALL={'of','the','and','in','to','a','an','for','on','from','at','with','by'}
def title(s):
    w=s.replace('_',' ').lower().split();return ' '.join(x if i and x in SMALL else x.capitalize() for i,x in enumerate(w))
DOES=re.compile(r'progress|complete|begin|giveKeyItem|onTrade|popFromQM|startEvent|setVar|setMissionStatus|addKeyItem|giveItem|delKeyItem|incrementVar|cutscene',re.I)
GIVE=re.compile(r'(?:give\w*|addKeyItem)\([^\n]*?(?:keyItem|ki)\.(\w+)');DEL=re.compile(r'delKeyItem\([^\n]*?(?:keyItem|ki)\.(\w+)')
def split(text,head):
    """the blocks that begin with a line like `head`, as (match, its lines)"""
    out=[];cur=None
    for l in text.split('\n'):
        m=re.match(head,l)
        if m:cur=(m,[l]);out.append(cur)
        elif cur:cur[1].append(l)
    return [(m,'\n'.join(b)) for m,b in out]
def sections(text):
    """(start, open or done; area; its people and things with their code; the key items got there) for each part of a container"""
    for _,sec in split(text,r'^ {4}\{'):
        head=sec.split('[xi.zone.')[0]
        if 'QUEST_AVAILABLE' in head and 'QUEST_ACCEPTED' not in head or 'nation.NONE' in head:phase='start'
        elif 'QUEST_COMPLETED' in head and 'QUEST_ACCEPTED' not in head or 'hasCompletedMission(' in head and 'currentMission ==' not in head:phase='done'
        else:phase='open'
        for m,zone in split(sec,r'^ {8}\[xi\.zone\.(\w+)\]'):
            people=[(e[1],code) for e,code in split(re.sub(r"(?m)^( {12})(?!\[')([a-zA-Z]\w*)\s*=",r"\1['~\2'] =",zone),r"^ {12}\['([^']+)'\]")]
            yield phase,m[1],[(n,c) for n,c in people if not n.startswith('~')],set(GIVE.findall(zone))
def label(names,script):
    n=names.strip()
    if re.match(r'qm_?|\?+$|blank|csnpc|$',script.lower()) and (not n or norm(n)==norm(script) or 'blank' in n.lower()) or n.startswith('qm') or '???' in n:return '???'
    if n.startswith('_') or re.fullmatch(r'[_\d\w]{3,4}',n) and re.search(r'\d',n):return 'Door'
    return '???' if n.lower().startswith('blank') or re.search(r'(?:\b|_)qm\d*\b',n) else n.replace('_',' ')
# --- what an area has: kind, name. By what its script does
PLACE=[('home',r'^HomePoint'),('book',r'^Survival_Guide$'),('maw',r'^Cavernous_Maw$'),('auction',r'^Auction_Counter')]
CODE=[('chocobo',r'xi\.chocobo\.renterOn|Chocobo Renter'),('outpost',r'Type: Outpost (?:Conquest|Vendor)|xi\.conquest\.vendorOn'),
    ('guild',r'generalGuild\(|sendGuild|openGuildShop|Type: Guild Merchant'),('mail',r'Type: Item Deliver|sendMenu\(xi\.menuType\.DELIVERY'),('shop',r'xi\.shop\.(?:general|nation|handleRegionalShop)\(')]
EXTRA=[(('m','zilart','THE_CHAMBER_OF_ORACLES'),168,['Pedestal_of_'+x for x in ('Fire','Earth','Water','Wind','Ice','Lightning','Light','Darkness')])]
ANGELS=['SHARD_OF_APATHY','SHARD_OF_COWARDICE','SHARD_OF_ENVY','SHARD_OF_ARROGANCE','SHARD_OF_RAGE']
GUILDS={'fish':'Fishing','smith':'Smithing','wood':'Woodworking','gold':'Goldsmithing','cloth':'Clothcraft','weav':'Clothcraft','leather':'Leathercraft','tanner':'Leathercraft','bone':'Bonecraft','alchem':'Alchemy','cook':'Cooking','culinar':'Cooking'}
q=lambda s:"'"+s.replace('\\','').replace("'","\\'")+"'"
n1=lambda v:('%.1f'%v).rstrip('0').rstrip('.') if abs(v)>=.05 else '0'
def near(a,b,d):return (a[0]-b[0])**2+(a[1]-b[1])**2<d*d
def main(npcs,exits,folder):
    kis={}
    for l in open(glob.glob(S+'/scripts/enum/key_item*.lua')[0],encoding='utf-8'):
        m=re.match(r'\s*(\w+)\s*=\s*(\d+)',l)
        if m:kis[m[1]]=int(m[2])
    num={'q':numbers(S+'/scripts/globals/quests.lua','quest'),'m':numbers(S+'/scripts/globals/missions.lua','mission')}
    story={};story_of={};miss=[];count={'places':0,'ticks':0}
    for f in sorted(glob.glob(S+'/scripts/quests/**/*.lua',recursive=True)+glob.glob(S+'/scripts/missions/**/*.lua',recursive=True)):
        text=open(f,encoding='utf-8').read()
        m=re.search(r'(Quest|Mission):new\([^,]+,\s*xi\.(?:quest|mission)\.id\.(\w+)\.(\w+)\)',text)
        if not m:continue
        k,area,name='q' if m[1]=='Quest' else 'm',m[2],m[3]
        if area in('abyssea','adoulin','coalition','soa','rov','tvr','acp','amk','asa'):continue
        i=num[k].get(area,{}).get(name)
        if i is None:miss.append((area,name));continue
        head=re.search(r'^-----+\n-- (?:\[[^\]]*\]\s*)?(.+)',text);nice=head[1].strip() if head else ''
        if norm(nice)!=norm(name):nice=title(name)
        gone=set(DEL.findall(text));spots=[];hints=re.findall(r'^--\s*(.*?)\s*:?\s*!pos\s+(-?[\d.]+)\s+(-?[\d.]+)\s+(-?[\d.]+)(?:\s+(\d+))?',text,re.M)
        for phase,zone,people,got in sections(text):
            z=ids.get(zone)
            if phase=='done' or z is None:continue
            use=[(n,c) for n,c in people if DOES.search(c)]
            if phase=='start' and k=='m':continue
            tick=[g for g in got if g in kis and g not in gone]
            for n,c in use:
                at=npcs.get(z,{}).get(norm(n),[]);found=[]
                for p,shown,_ in at:
                    if not any(near(p,o[0],6) for o in found):found.append((p,shown))
                if not found:
                    for h in hints:
                        if norm(h[0]).startswith(norm(n)) and len(norm(n))>3 and (not h[4] or int(h[4])==z):found=[((float(h[1]),float(h[3]),float(h[2])),h[0])];break
                if not found:miss.append((name,zone,n))
                if len(found)>4:continue                                 # (the same thing all over the place: no help)
                for p,shown in found:
                    says=label(shown or n,n)
                    if says in('???','Door'):
                        for h in hints:
                            w=re.sub(r'\s*\(.*?\)','',h[0]).strip(' -:')
                            if (not h[4] or int(h[4])==z) and near(p,(float(h[1]),float(h[3])),8) and 3<len(w)<34 and not re.search(r'(?i)\bqm|_qm',w) and not re.match(r'(?i)qm|blank|_|\?|npc',w):says=w.replace('_',' ');break
                    ki=kis[tick[0]] if len(tick)==1 and len(use)==1 and phase=='open' else None
                    old=next((s for s in spots if s[0]==phase and s[1]==z and near(s[2],p,3)),None)
                    if old:
                        if ki and not old[4]:old[4]=ki
                        continue
                    spots.append([phase,z,p,says,ki])
        story_of[(k,area,name)]=(f'{k}:{AREAS.get(area,area)}:{i}',nice,hints)
        if spots:
            key=f'{k}:{AREAS.get(area,area)}:{i}'
            s=story.setdefault(key,[nice,[]]);s[1]+=spots;count['places']+=len(spots);count['ticks']+=sum(1 for x in spots if x[4])
    # the fights: where you go in
    for f in sorted(glob.glob(S+'/scripts/battlefields/**/*.lua',recursive=True)):
        text=open(f,encoding='utf-8').read();z=re.search(r'zoneId\s*=\s*xi\.zone\.(\w+)',text);m=re.search(r'^\s+(mission|quest)\s*=\s*xi\.(?:mission|quest)\.id\.(\w+)\.(\w+)',text,re.M)
        ins=re.search(r"entryNpcs?\s*=\s*(\{[^}]*\}|'[^']*')",text)
        if not z or not m or not ins or z[1] not in ids:continue
        who=story_of.get((m[1][0],m[2],m[3]))
        if not who:continue
        s=story.setdefault(who[0],[who[1],[]]);z=ids[z[1]];angel=re.search(r'ark_angels_(\d)',f)
        names=re.findall(r"'([^']+)'",ins[1])
        for n in names[:1]:
            for p,shown,_ in npcs.get(z,{}).get(norm(n),[])[:1]:
                old=next((x for x in s[1] if x[1]==z and near(x[2],p,3)),None)
                if old:old[3]='The fight: '+label(shown or n,n)
                else:s[1].append(['open',z,p,'The fight: '+label(shown or n,n),kis.get(ANGELS[int(angel[1])-1]) if angel else None]);count['fights']=count.get('fights',0)+1
    # places Wayfarer's own walkthroughs name (its dump: key, name, zone, x, y, height, what), when given
    if len(sys.argv)>2:
        for l in open(sys.argv[2],encoding='utf-8'):
            k,name,z,x,y,h,what=l.rstrip('\n').split('\t');p=(float(x),float(y),float(h));s=story.setdefault(k,[name,[]])
            if not any(o[1]==int(z) and near(o[2],p,12) for o in s[1]):s[1].append(['open',int(z),p,what,None]);count['walk']=count.get('walk',0)+1
    for key,nice,hints in story_of.values():                                 # (only said in words at its head)
        if key in story:continue
        l=[]
        for h in hints:
            w=re.sub(r'\s*\(.*?\)','',h[0]).strip(' -:').replace('_',' ')
            if h[4] and re.match(r'[A-Z]',w) and len(w)<34:l.append(['open',int(h[4]),(float(h[1]),float(h[3]),float(h[2])),w,None])
        if l:story[key]=[nice,l];count['words']=count.get('words',0)+1
    for (k,area,name),z,names in EXTRA:                                      # what the scripts say in a way this can't follow
        who=story_of.get((k,area,name))
        if not who:continue
        s=story.setdefault(who[0],[who[1],[]])
        for n in names:
            for p,shown,_ in npcs.get(z,{}).get(norm(n),[])[:1]:s[1].append(['open',z,p,n.replace('_',' '),None]);count['extra']=count.get('extra',0)+1
    here={}
    for z,t in npcs.items():
        out=[]
        def put(kind,name,p,d=25):
            if not any(o[0]==kind and o[1]==name and near(o[2],p,d) for o in out):out.append((kind,name,p))
        for script,l in t.items():
            code=None
            for p,shown,v in l:
                raw=str(v.get('script') or '');tag=str(v.get('content_tag') or '').lower()
                if norm(raw)!=script or v.get('status') in('invisible','cutscene_only') or tag in LATER:continue
                kind=next((k for k,r in PLACE if re.match(r,raw)),None)
                if kind:
                    m=re.search(r'#(\d)',raw);put(kind,{'home':'Home Point'+(' #'+m[1] if m else ''),'book':'Survival Guide','maw':'Cavernous Maw','auction':'Auction House'}[kind],p);continue
                if code is None:
                    try:code=open(f'{S}/scripts/zones/{real.get(z,"")}/npcs/{raw}.lua',encoding='utf-8').read()
                    except OSError:code=''
                kind=next((k for k,r in CODE if re.search(r,code)),None)
                if not kind:continue
                if kind=='guild':
                    g=next((v2 for w,v2 in GUILDS.items() if w in code.lower()),None);put(kind,(g+' Guild') if g else shown.replace('_',' '),p)
                else:put(kind,{'chocobo':'Chocobos','outpost':'Outpost','mail':'Delivery','shop':'Shop: '+shown.replace('_',' ')}[kind],p,40 if kind!='shop' else 1)
        for to,x,y,h in exits.get(z,[]):put('exit',to,(x,y,h),30)
        if out:here[z]=out
    with open(OUT,'w',encoding='utf-8') as o:
        o.write('-- What is where (generated by make_marks.py from the XI: Forever Offline server\'s data, LandSandBoat, GPLv3). Do not edit.\n'
            '-- areas[zone] = { { kind, name (an exit: the area it leads to), x, y, height }, ... }\n'
            '-- story["q:log:number" or "m:log:number"] = { name, { zone, x, y, height, what it is, the key item you get there or 0, 1: where it starts }, ... }\nreturn { areas = {\n')
        for z in sorted(here):o.write('[%d]={%s},\n'%(z,','.join('{%s,%s,%s,%s,%s}'%(q(k),q(n) if isinstance(n,str) else n,n1(p[0]),n1(p[1]),n1(p[2])) for k,n,p in here[z])))
        o.write('}, story = {\n')
        for k in sorted(story):
            n,l=story[k];o.write('[%s]={%s,%s},\n'%(q(k),q(n),','.join('{%d,%s,%s,%s,%s%s}'%(z,n1(p[0]),n1(p[1]),n1(p[2]),q(says),(',%d'%(ki or 0)+(',1' if ph=='start' else '')) if ki or ph=='start' else '') for ph,z,p,says,ki in l)))
        o.write('} }\n')
    print('areas',len(here),'marks',sum(map(len,here.values())),'| stories',len(story),count,'| not found',len(miss),miss[:25]);print(os.path.getsize(OUT)//1024,'KB')

if __name__=='__main__':
    from multiprocessing import Pool
    with Pool(3) as p:zones=p.map(load,sorted(os.listdir(S+'/data/zones')),chunksize=8)
    for z,i,a,b,c in zones:
        if i is None:print('no id',z);continue
        folder[i]=z;t=npcs[i]={}
        for v in (a or {}).values():
            p=spot(v)
            if p:t.setdefault(norm(str(v.get('script') or '')),[]).append((p,str(v.get('display_name') or v.get('script') or '').strip(),v))
            if p and v.get('display_name') and norm(str(v['display_name']))!=norm(str(v.get('script') or '')):t.setdefault(norm(str(v['display_name'])),[]).append((p,str(v['display_name']),v))
        exits[i]=[]
        for v in ((b or {}).get('zonelines') or {}).values():
            f,to=v.get('from'),zid.get(norm(str(v.get('to') or '')))
            if f and to is not None and to!=i:exits[i].append((to,f[0],f[2],f[1]))
    main(npcs,exits,folder)
