"""Small kit for writing levels in Python: a room canvas, plus a checker that proves a level can be finished.

Directions: N up-right on screen, E down-right, S down-left, W up-left (0..3).
Heights are in blocks. Jump clears 1 block, double jump 2.
"""
import json, math, os
from collections import deque
N,E,S,W=0,1,2,3
D=[(0,-1),(1,0),(0,1),(-1,0)]
CH=".#=imc^wlnesvNESV12345678r"
HX="0123456789abcdef"
VOID,GROUND,PATH,ICE,MUD,CRUMBLE,SPIKES,WATER,LAVA=range(9)
BELT,DASH,RAMP,RAIL=9,13,17,25
SOLID={'tree':60,'palm':60,'rock':13,'mushroom':13,'crystal':60,'lamp':60,'pine':60,'snowman':60,'statue':60,'pillar':60,'torch':60,'banner':60,'barrel':16,'itembox':14,'bolted':16}

class Room:
    def __init__(s,id,title,w,h,theme="",music=""):
        s.id,s.title,s.w,s.h,s.theme,s.music=id,title,w,h,theme,music
        s.t=[[VOID]*w for _ in range(h)]; s.z=[[0]*w for _ in range(h)]; s.o=[]; s.extra=set()
    def set(s,x,y,z,t=GROUND):
        assert 0<=x<s.w and 0<=y<s.h,(s.id,x,y); s.z[y][x]=z; s.t[y][x]=t
    def fill(s,x,y,w,h,z,t=GROUND):
        for j in range(y,y+h):
            for i in range(x,x+w): s.set(i,j,z,t)
        return s
    def tile(s,x,y,w,h,t):
        """change the surface only, keep heights"""
        for j in range(y,y+h):
            for i in range(x,x+w):
                assert s.t[j][i]!=VOID,(s.id,'tile on void',i,j); s.t[j][i]=t
    def ramp(s,x,y,d,width,z,n=1):
        """x,y = first low cell; climbs n blocks toward d; extends to +x or +y for its width"""
        dx,dy=D[d]
        for k in range(n):
            for half in(0,1):
                for q in range(width):
                    i=x+dx*(2*k+half)+(q if dx==0 else 0); j=y+dy*(2*k+half)+(q if dy==0 else 0)
                    s.set(i,j,z+k,RAMP+d*2+half)
    def rail(s,pts,z=None):
        """rail through corner points; keeps heights unless z given"""
        for (x0,y0),(x1,y1) in zip(pts,pts[1:]):
            n=max(abs(x1-x0),abs(y1-y0))
            for k in range(n+1):
                x=x0+(x1-x0)*k//n; y=y0+(y1-y0)*k//n
                s.set(x,y,z if z is not None else s.z[y][x],RAIL)
    def put(s,t,x,y,**p):
        s.o=[q for q in s.o if not((q['x'],q['y'])==(x,y) and q['t']=='coin')]      # coins make room for anything
        for q in s.o: assert (q['x'],q['y'])!=(x,y),(s.id,'two objects at',x,y,t,q['t'])
        assert 0<=x<s.w and 0<=y<s.h,(s.id,t,x,y)
        s.o.append(dict(t=t,x=x,y=y,**p)); return s
    def bonus(s,t,x,y,**p):
        """an extra that may need the new moves (air dash, a frozen enemy on a switch); never a relic, key or goal"""
        assert t not in('relic','key','goal','door'); s.extra.add((x,y)); return s.put(t,x,y,**p)
    def many(s,t,*pts,**p):
        for x,y in pts: s.put(t,x,y,**p)
    def coins(s,x0,y0,x1,y1,n,arc=0,z=0):
        used={(q['x'],q['y']) for q in s.o}
        for i in range(n):
            f=i/(n-1) if n>1 else 0; x=round(x0+(x1-x0)*f); y=round(y0+(y1-y0)*f)
            if (x,y) in used: continue
            used.add((x,y)); k=z+(round(arc*math.sin(f*math.pi)) if arc else 0)
            s.put('coin',x,y,**({'z':k} if k else {}))
    def ring(s,x,y,r=1):
        used={(q['x'],q['y']) for q in s.o}
        for i,j in((-r,0),(r,0),(0,-r),(0,r)):
            if (x+i,y+j) not in used and s.t[y+j][x+i]!=VOID: s.put('coin',x+i,y+j)
    def surf(s,x,y):
        if not(0<=x<s.w and 0<=y<s.h) or s.t[y][x]==VOID: return None
        t=s.t[y][x]; z=s.z[y][x]*16
        if t in(WATER,LAVA): return z-5
        if RAMP<=t<RAMP+8: return z+(12 if (t-RAMP)&1 else 4)
        return z
    def dict(s):
        d=dict(id=s.id,title=s.title,w=s.w,h=s.h)
        if s.theme: d['theme']=s.theme
        if s.music: d['music']=s.music
        d.update(heights=["".join(HX[v] for v in r) for r in s.z],tiles=["".join(CH[v] for v in r) for r in s.t],objects=s.o); return d

class Level:
    def __init__(s,id,title,theme,rooms,music=""):
        s.id,s.title,s.theme,s.rooms,s.music=id,title,theme,rooms,music
    def save(s,path):
        for r in s.rooms:          # nothing useful may hang over nothing by accident
            for o in r.o:
                if r.t[o['y']][o['x']]==VOID and o['t'] not in('coin','platform','lantern','buzzfly'): raise SystemExit(f"{s.id}/{r.id}: {o} floats over void")
        d=[('format',2),('id',s.id),('title',s.title),('author','RETURN OF HELIO'),('theme',s.theme),('music',s.music),('start_room',s.rooms[0].id)]
        out="{\n"+"".join(f'"{k}": {json.dumps(v)},\n' for k,v in d)+'"rooms": [\n'
        rs=[]
        for r in s.rooms:
            q=r.dict(); head="".join(f'"{k}": {json.dumps(v)}, ' for k,v in q.items() if not isinstance(v,list))
            rs.append("{"+head+",".join('\n"%s": [\n%s\n]'%(k,",\n".join(json.dumps(v,separators=(',',':')) for v in q[k])) for k in('heights','tiles','objects'))+"\n}")
        os.makedirs(os.path.dirname(path),exist_ok=True)
        open(path,"w",encoding="utf8",newline="\n").write(out+",\n".join(rs)+"\n]\n}\n")

# ------------------------------------------------------------------------------------------ checker
class Check:
    """Breadth-first search over (room, cell, form) with conservative jump limits."""
    def __init__(s,lv,tricks=False):
        s.tricks=tricks                     # also use the air dash and hold-down switches
        if tricks: s.LIM=dict(s.LIM,default=((0,9),(16,8),(34,5)),phocid=((0,9),(16,8),(36,5)))
        s.lv=lv; s.R={r.id:r for r in lv.rooms}; s.ch=set(); s.open=set(); s.broken=set(); s.objs={}
        for r in lv.rooms:
            for o in r.o: s.objs.setdefault((r.id,o['x'],o['y']),o)
        s.pairs={}
        for r in lv.rooms:
            for o in r.o:
                if o['t']=='door': s.pairs.setdefault(o['pair'],[]).append((r.id,o))
        for p,v in s.pairs.items(): assert len(v)==2,(lv.id,'door pair',p,len(v))
    def top(s,rid,x,y,form):
        r=s.R[rid]; z=r.surf(x,y)
        if z is None: return None
        o=s.objs.get((rid,x,y))
        if o:
            t=o['t']
            if t in SOLID: z+=SOLID[t]
            elif t=='gate' and o['ch'] not in s.ch: z+=64
            elif t in('cracked','bramble','iceblock') and (rid,x,y) not in s.broken: z+=16*o.get('tall',1)
            elif t=='crusher': pass
        return z
    def stand(s,rid,x,y,form):
        r=s.R[rid]
        if not(0<=x<r.w and 0<=y<r.h): return False
        t=r.t[y][x]
        if t in(VOID,LAVA) or (t==SPIKES and form!='metal') or (t==WATER and form=='metal'): return False
        o=s.objs.get((rid,x,y))
        if o and (o['t'] in('tree','palm','crystal','lamp','pine','snowman','statue','pillar','torch','banner','bramble') and (rid,x,y) not in s.broken or o['t']=='gate' and o['ch'] not in s.ch): return False
        return True
    def clear(s,rid,x0,y0,x1,y1,peak,form):
        n=int(max(abs(x1-x0),abs(y1-y0))*2)
        for i in range(1,n):
            x=x0+(x1-x0)*i/n; y=y0+(y1-y0)*i/n
            z=s.top(rid,round(x),round(y),form)
            if z is not None and z>peak: return False
        return True
    LIM={'default':((0,5),(16,4),(34,3)),'bush':((0,5),(16,4),(34,3)),'metal':((0,3),(16,3),(24,2)),'phocid':((0,5),(16,4),(36,3)),'serpent':((0,9),(16,8),(34,7),(50,5),(66,3))}
    def reach(s,rid,x,y,z,form,lim,peak):
        big=max(d for _,d in lim)
        for j in range(y-big,y+big+1):
            for i in range(x-big,x+big+1):
                if (i,j)==(x,y) or not s.stand(rid,i,j,form): continue
                q=s.top(rid,i,j,form); dh=q-z; dist=math.hypot(i-x,j-y)
                for h,dmax in lim:
                    if dh<=h:
                        if dist<=dmax+0.3 and s.clear(rid,x,y,i,j,z+peak,form): yield i,j
                        break
    def steps(s,st):
        rid,x,y,form,wet=st; r=s.R[rid]
        if isinstance(x,str):                                  # on platform y (object index)
            o=r.o[y]; lim=s.LIM[form]
            for px,py,pz in s.plat(o):
                for i,j in s.reach(rid,px,py,pz,form,lim,lim[-1][0]): yield (rid,i,j,form,0),'platform'
            yield from s.air_nodes(rid,None,None,None,form,o)
            return
        z=s.top(rid,x,y,form); t=r.t[y][x]; o=s.objs.get((rid,x,y)); lim=s.LIM[form]
        if t==WATER and form!='phocid':
            wet+=1
            if wet>6: return
        else: wet=0
        for dx,dy in D:                                        # walk
            i,j=x+dx,y+dy
            if s.stand(rid,i,j,form) and s.top(rid,i,j,form)-z<=9: yield (rid,i,j,form,wet if r.t[j][i]==WATER else 0),'walk'
        for i,j in s.reach(rid,x,y,z,form,lim,lim[-1][0]):
            yield (rid,i,j,form,wet if t==WATER and r.t[j][i]==WATER else 0),'jump'
        yield from s.air_nodes(rid,x,y,z,form,None)
        if o:
            k=o['t']
            if k=='form': yield (rid,x,y,{'time':'default'}.get(o['form'],o['form']),0),'form'
            if k=='door':
                a=s.pairs[o['pair']]; b=a[1] if a[0][1] is o else a[0]
                if not s.locked(o,b[1]) or o['pair'] in s.open:
                    f=D[b[1]['face']]; yield (b[0],b[1]['x']+f[0],b[1]['y']+f[1],form,0),'door'
            if k in('spring','mushroom'):
                p=o.get('power',1); aim=o.get('aim','up')
                if aim=='up':
                    up={1:50,2:76,3:108}[p] if k=='spring' else 46
                    for i,j in s.reach(rid,x,y,z,form,((0,6),(up-20,5),(up,4)),up): yield (rid,i,j,form,0),'spring'
                else:
                    d=D[['up-right','down-right','down-left','up-left'].index(aim)]; R={1:6,2:8,3:10}[p]
                    up={1:34,2:44,3:56}[p]
                    for i,j in s.reach(rid,x,y,z,form,((up,R+2),),up):
                        a=(i-x)*d[0]+(j-y)*d[1]; b=abs((i-x)*d[1]-(j-y)*d[0])
                        if a>0 and b<=2: yield (rid,i,j,form,0),'spring'
            if k=='fan':
                up=o.get('power',4)*16+6
                for i,j in s.reach(rid,x,y,z,form,((up,5),),up+16): yield (rid,i,j,form,0),'fan'
            if k=='cart':
                cx,cy,d=x,y,o['face']; air=0; last=(x,y)
                for _ in range(400):
                    nx,ny=cx+D[d][0],cy+D[d][1]
                    ok=0<=nx<r.w and 0<=ny<r.h and r.t[ny][nx]==RAIL
                    if not ok and air==0:
                        for q in(1,3):
                            e=(d+q)%4; ax,ay=cx+D[e][0],cy+D[e][1]
                            if 0<=ax<r.w and 0<=ay<r.h and r.t[ay][ax]==RAIL: d=e; nx,ny,ok=ax,ay,True; break
                    if ok: air=0; last=(nx,ny); yield (rid,nx,ny,form,0),'cart'
                    else:
                        air+=1
                        if air>4: break
                    cx,cy=nx,ny
    def locked(s,a,b): return a.get('locked') or b.get('locked')
    def plat(s,o):
        r=s.R[o['_r']]; z0=max(r.surf(o['x'],o['y']) or 0,0)+o.get('z',0)*16; n=o.get('size',2)
        m=max(abs(o.get('dx',0)),abs(o.get('dy',0)),abs(o.get('dz',0)),1)
        for i in range(m+1):
            for a in range(n):
                for b in range(n):
                    yield round(o['x']+o.get('dx',0)*i/m)+a,round(o['y']+o.get('dy',0)*i/m)+b,z0+o.get('dz',0)*16*i/m
    def air_nodes(s,rid,x,y,z,form,frm):
        """boarding platforms and homing along lanterns"""
        r=s.R[rid]; src=[(x,y,z)] if frm is None or frm['t']!='platform' else list(s.plat(frm)); lim=s.LIM[form]
        for i,o in enumerate(r.o):
            if o is frm: continue
            if o['t']=='platform':
                if o.get('mode')=='switch' and o.get('ch',1) not in s.ch: continue
                if any(any(pz-c<=h and math.hypot(px-a,py-b)<=dm for h,dm in lim) for a,b,c in src for px,py,pz in s.plat(o)): yield (rid,'P',i,form,0),'platform'
            elif o['t']=='lantern':
                lz=max(r.surf(o['x'],o['y']) or 0,0)+o.get('z',2)*16
                if any(math.hypot(o['x']-a,o['y']-b)<=4.3 and lz-c<=52 and lz-c>-60 for a,b,c in src): yield (rid,'L',i,form,0),'homing'
    def lantern_steps(s,st):
        rid,_,i,form,_=st; r=s.R[rid]; o=r.o[i]; lz=max(r.surf(o['x'],o['y']) or 0,0)+o.get('z',2)*16
        for a,b in s.reach(rid,o['x'],o['y'],lz,form,((0,5),(16,4),(40,3)),44): yield (rid,a,b,form,0),'jump'
        yield from s.air_nodes(rid,o['x'],o['y'],lz,form,o)
    def bfs(s,start):
        seen={start:None}; q=deque([start]); how={}
        while q:
            st=q.popleft()
            for nx,k in (s.lantern_steps(st) if st[1]=='L' else s.steps(st)):
                if nx not in seen: seen[nx]=(st,k); q.append(nx)
        return seen
    def run(s,verbose=True):
        for r in s.lv.rooms:
            for o in r.o: o['_r']=r.id
        st=None
        for r in s.lv.rooms:
            for o in r.o:
                if o['t']=='start': st=(r.id,o['x'],o['y'],'default',0)
        while True:
            seen=s.bfs(st); cells={}
            for a in seen:
                if isinstance(a[1],int): cells.setdefault((a[0],a[1],a[2]),set()).add(a[3])
            new=False; keys=0; want=[]
            for (rid,x,y),o in s.objs.items():
                near=[(f,abs(s.top(rid,x+i,y+j,'default')-s.R[rid].surf(x,y)) if s.R[rid].surf(x,y) is not None else 0) for i,j in((0,0),(1,0),(-1,0),(0,1),(0,-1)) for f in cells.get((rid,x+i,y+j),())]
                here=cells.get((rid,x,y),set()); fs={f for f,_ in near}
                if o['t']=='switch' and o['ch'] not in s.ch and (s.tricks and 'phocid' in here and any(e['t'] in('nibbler','hopper') for e in s.R[rid].o) if o.get('hold') else here): s.ch.add(o['ch']); new=True
                if o['t']=='key' and here: keys+=1
                if o['t'] in('cracked','bramble','iceblock') and (rid,x,y) not in s.broken and (('metal' if o['t']=='cracked' else 'bush') in fs): s.broken.add((rid,x,y)); new=True
                if o['t']=='door' and here and o['pair'] not in s.open:
                    a=s.pairs[o['pair']]
                    if s.locked(a[0][1],a[1][1]): want.append(o['pair'])
            for p in sorted(set(want)):
                if keys>len(s.open): s.open.add(p); new=True
            if not new: break
        s.seen=seen; s.cells=cells; bad=[]
        plats={(a[0],a[2]) for a in seen if a[1]=='P'}
        for (rid,x,y),o in s.objs.items():
            if (x,y) in s.R[rid].extra and not s.tricks: continue
            if o['t'] in('goal','key','relic','door','form','checkpoint','heart','oneup','switch','rockdust','dashdust','itembox','bolted'):
                ok=(rid,x,y) in cells or any((rid,x+i,y+j) in cells for i in(-1,0,1) for j in(-1,0,1)) and o['t'] in('itembox','oneup','relic','bolted')
                if not ok: bad.append(f"{rid}: {o['t']} at {x},{y}")
        if s.tricks:                                    # whoever reaches an extra can also get back without tricks
            s.LIM=Check.LIM; s.ch={o['ch'] for o in s.objs.values() if o['t']=='switch'}
            for r in s.lv.rooms:
                for x,y in r.extra:
                    for c in s.cells.get((r.id,x,y),()):
                        if (st[0],st[1],st[2]) not in {(a[0],a[1],a[2]) for a in s.bfs((r.id,x,y,c,0))}: bad.append(f"{r.id}: no way back from {x},{y} as {c}")
        for r in s.lv.rooms:
            for o in r.o: o.pop('_r',None)
        if verbose:
            n=sum(1 for r in s.lv.rooms for row in r.t for t in row if t not in(VOID,LAVA,SPIKES)); 
            print(f"{s.lv.id}: rooms {len(s.lv.rooms)}, coins {sum(o['t']=='coin' for r in s.lv.rooms for o in r.o)}, standable cells reached {len(cells)}/{n}", "OK" if not bad else "")
            for b in bad: print("   UNREACHABLE",b)
        return bad
    def path(s,rid,x,y):
        """steps from the start to a cell, for the autoplay test"""
        ends=[a for a in s.seen if a[0]==rid and a[1]==x and a[2]==y]
        best=None
        for e in ends:
            p=[]; a=e
            while s.seen[a]: b,k=s.seen[a]; p.append((a,k)); a=b
            if best is None or len(p)<len(best): best=p[::-1]
        return best
