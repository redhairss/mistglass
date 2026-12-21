"""Every zone's map into maps/<zone id>.png and maps/index.lua. Zone names come from VanaCore's zones table."""
import re,os,sys
from multiprocessing import Pool
from make_map import load,draw
K=os.environ['XIFOREVER']+'/'                 # an XI: Forever Offline folder
z=open(K+'VanaCore/addons/vanacore/libs/gamedata/zones.lua',encoding='utf-8').read()
norm=lambda t:re.sub('[^a-z0-9]','',t.lower());ids={}
for m in re.finditer(r'^\[(\d+)\]=\{(.*)$',z,re.M):
    for key in('server_name','name'):
        n=re.search(r'\b'+key+r'="(.*?)"',m.group(2))
        if n:ids.setdefault(norm(n.group(1)),int(m.group(1)))
def one(a):
    i,f=a
    try:im,t=draw(load(f),2.0);im.save('maps/%d.png'%i);return i,t,None
    except Exception as e:return i,None,repr(e)
if __name__=='__main__':
    os.makedirs('maps',exist_ok=True);d=K+'server/navmeshes/';jobs=[];miss=[]
    for f in sorted(os.listdir(d)):
        if not f.endswith('.nav'):continue
        b=f[:-4];i=int(b) if b.isdigit() else ids.get(norm(b));(jobs.append((i,d+f)) if i is not None else miss.append(b))
    best={}
    for i,f in jobs:
        if i in best:print('two for',i,os.path.basename(best[i]),os.path.basename(f))
        if i not in best or len(f)<len(best[i]):best[i]=f
    jobs=sorted(best.items())
    with Pool(3,maxtasksperchild=8) as p:r=sorted(p.map(one,jobs,chunksize=1))
    with open('maps/index.lua','w') as o:
        o.write('-- zone id -> { west edge x, north edge y, pixels per yalm, width, height }; made by make_all_maps.py\nreturn {\n')
        for i,t,e in r:
            if t:o.write('[%d]={%.3f,%.3f,%.5f,%d,%d},\n'%((i,)+t))
        o.write('}\n')
    print('maps',sum(1 for x in r if x[1]),'failed',[(i,e) for i,t,e in r if e][:5],'no zone id',miss[:12],len(miss))
