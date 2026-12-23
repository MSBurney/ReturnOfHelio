"""Works out the button-by-button routes the route bot follows, from the same level code that builds the levels.
    python tests/routes.py OUTPUT_FOLDER"""
import heapq, json, math, os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'tools', 'levels'))
import build
from kit import *
STAGES={
 'higuera_hills:normal':[('goal','rise',{})],
 'higuera_hills:secret':[('key','burrow',{}),('goal','hollow',{'open':1})],
 'copperline_mine:normal':[('key','flooded',{}),('goal','shaft',{'open':1})],
 'copperline_mine:secret':[('switch','deep',{}),('cracked','yard',{'ch':1,'form':'metal'}),('goal','vault',{'ch':1,'broken':1})],
 'frostbell_peaks:normal':[('key','grotto',{}),('goal','belfry',{'open':1})],
 'tempura_keep:normal':[('switch','halls',{}),('key','halls',{'ch':1}),('boss','throne',{'ch':1,'open':1}),('goal','throne',{'ch':1,'open':1})],
}
F={'higuera_hills':build.higuera,'copperline_mine':build.copperline,'frostbell_peaks':build.frostbell,'tempura_keep':build.tempura}
COST={'walk':1,'jump':4,'platform':6,'homing':4,'spring':5,'fan':5,'cart':8,'form':1,'door':1}
def run(job):
    name,folder=job
    lvl=name.split(':')[0]; out=[]
    c=Check(F[lvl]()); c.run(False)
    allo,allb,allc=set(c.open),set(c.broken),set(c.ch)
    for r in c.lv.rooms:
        for o in r.o: o['_r']=r.id
    st=[(r.id,o['x'],o['y'],'default',0) for r in c.lv.rooms for o in r.o if o['t']=='start'][0]
    starts=[(st,0)]
    for typ,room,fl in STAGES[name]:
        c.open=set(allo) if fl.get('open') else set(); c.broken=set(allb) if fl.get('broken') else set(); c.ch=set(allc) if fl.get('ch') else set()
        # forward explore ignoring wetness, from every form start
        rev={}; seen=set(); todo=[]
        for f in('default','metal','phocid','serpent','bush'):
            if f=='default' or fl: todo.append((st[0],st[1],st[2],f,0))
        todo=[(st[0],st[1],st[2],'default',0)]; seen=set(todo)
        while todo:
            a=todo.pop()
            it=c.lantern_steps(a) if a[1]=='L' else c.steps(a)
            for b,k in it:
                b=(b[0],b[1],b[2],b[3],0); rev.setdefault(b,[]).append((a,k))
                if b not in seen: seen.add(b); todo.append(b)
        tg=[o for o in c.R[room].o if o['t']==typ][0]
        ends=[a for a in seen if a[0]==room and isinstance(a[1],int) and abs(a[1]-tg['x'])+abs(a[2]-tg['y'])<=(0 if typ not in('cracked',) else 1) and (fl.get('form') in(None,a[3]))]
        dist={e:0 for e in ends}; nxt={}; h=[(0,i,e) for i,e in enumerate(ends)]; cnt=len(h); heapq.heapify(h)
        while h:
            d,_,b=heapq.heappop(h)
            if d>dist[b]: continue
            for a,k in rev.get(b,[]):
                w=COST[k]
                if k=='jump' and isinstance(a[1],int) and isinstance(b[1],int): w=3+1.3*math.hypot(a[1]-b[1],a[2]-b[2])
                r=c.R[a[0]]
                if a[1]=='P' and isinstance(b[1],int): w=6+2*min(math.hypot(x-b[1],y-b[2])+abs(z-r.surf(b[1],b[2]))/16 for x,y,z in c.plat(r.o[a[2]]))
                if isinstance(a[1],int):
                    if r.t[a[2]][a[1]]==WATER: w+=1.5
                    # stay off edges when walking
                    if k=='walk' and any(r.surf(a[1]+i,a[2]+j) is None for i,j in D): w+=1.5
                if d+w<dist.get(a,1e9): dist[a]=d+w; nxt[a]=(b,k); cnt+=1; heapq.heappush(h,(d+w,cnt,a))
        pol={f"{a[0]}|{a[1]}|{a[2]}|{a[3]}":[b[0],b[1],b[2],b[3],k] for a,(b,k) in nxt.items()}
        out.append(dict(target=typ,room=room,x=tg['x'],y=tg['y'],policy=pol))
        if st not in dist: print('FAIL no route:',name,typ)
    json.dump(dict(file=f"res://data/levels/{lvl}.json",name=name,stages=out),open(os.path.join(folder,name.replace(':','_')+'.json'),'w'))
if __name__=="__main__":
    from multiprocessing import Pool
    with Pool(min(6, os.cpu_count() or 1)) as pool: pool.map(run,[(n,sys.argv[1]) for n in STAGES])
