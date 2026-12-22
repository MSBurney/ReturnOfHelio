"""NES APU (2A03) style renderer: 2 pulse + triangle + noise + DPCM-like drums, driven at 60 Hz,
with 11-bit timer pitch quantisation, 4-bit volumes and the console's non-linear mixer."""
import re, numpy as np
CPU=1789773.0; SR=44100; OS=2; FS=SR*OS; FR=60
NOTE={'c':0,'d':2,'e':4,'f':5,'g':7,'a':9,'b':11}
DUTY=[.125,.25,.5,.75]
NP=[4,8,16,32,64,96,128,160,202,254,380,508,762,1016,2034,4068]
ENV={ # per-frame multipliers (held on the last value)
 0:[1], 1:[1,1,.9,.8,.75,.7,.65,.6,.55,.5,.46,.43,.4,.37,.34,.32,.3], 2:[1,.9,.7,.5,.3,.15,0],
 3:[.4,.6,.8,.9,1,1,.95,.9,.85,.8], 4:[1,.95,.85,.8,.75,.7,.68,.66,.64,.62,.6], 5:[1,.6,.4,.3,.22,.16,.12,.08,.05,.03,0]}
def hz(m): return 440*2**((m-69)/12)
def q_pulse(f): return CPU/(16*(np.clip(np.round(CPU/(16*np.maximum(f,1))-1),7,2047)+1))
def q_tri(f): return CPU/(32*(np.clip(np.round(CPU/(32*np.maximum(f,1))-1),1,2047)+1))

def expand(s):
    while '[' in s:
        s=re.sub(r'\[([^\[\]]*)\](\d+)',lambda m:(m.group(1)+' ')*int(m.group(2)),s)
    return s
TOK=re.compile(r'([a-g][+-]?|r)(\d*)(\.*)|(o)(\d)|(l)(\d+)(\.?)|(v)(\d+)|(@)(\d)|(E)(\d)|(q)([0-9a-f]+)|(M)(\d)|([<>^|])(\d*)(\.*)|\s+')
def parse(s,name="",bar=192,check=True):
    """returns [(tick,len,midi|None,vol,duty,env,arp,vib)], total. 192 ticks per whole note."""
    s=expand(s); t=0; o,l,v,d,e,arp,vb=4,24,12,2,1,(0,),1; ev=[]; last=0; barn=1; pos=0
    def ln(n,dots,df):
        x=192//int(n) if n else df
        a=x
        for _ in dots: a//=2; x+=a
        return x
    while pos<len(s):
        m=TOK.match(s,pos)
        if not m: raise ValueError(f"{name}: bad token at '{s[pos:pos+12]}'")
        pos=m.end(); g=m.groups()
        if g[0]:
            L=ln(g[1],g[2],l)
            if g[0]=='r': ev.append((t,L,None,v,d,e,arp,vb))
            else:
                n=NOTE[g[0][0]]+(1 if g[0].endswith('+') else -1 if g[0].endswith('-') else 0)+12*(o+1)
                ev.append((t,L,n,v,d,e,arp,vb))
            t+=L
        elif g[3]: o=int(g[4])
        elif g[5]: l=ln(g[6],g[7],24)
        elif g[8]: v=int(g[9])
        elif g[10]: d=int(g[11])
        elif g[12]: e=int(g[13])
        elif g[14]: arp=tuple(int(c,16) for c in g[15])
        elif g[16]: vb=int(g[17])
        elif g[18]:
            if g[18]=='<': o-=1
            elif g[18]=='>': o+=1
            elif g[18]=='^':
                L=ln(g[19],g[20],l); a=ev[-1]; ev[-1]=(a[0],a[1]+L)+a[2:]; t+=L
            elif g[18]=='|':
                if check and (t-last)!=bar: raise ValueError(f"{name}: bar {barn} is {(t-last)/bar*4:.2f} beats")
                last=t; barn+=1
    return ev,t

def tonal(ev,total,fpt,tri=False,gate=1):
    n=int(round(total*fpt)); f=np.zeros(n); v=np.zeros(n); d=np.full(n,.5)
    for t,L,m,vol,du,e,arp,vb in ev:
        a,b=int(round(t*fpt)),int(round((t+L)*fpt)); 
        if m is None or b<=a: continue
        k=np.arange(b-a); en=ENV[e]; 
        if len(arp)>1: mm=m+np.array(arp)[k%len(arp)]
        else: mm=np.full(b-a,float(m))
        if vb and (b-a)>14: mm=mm+np.where(k>12,.18*np.sin(k*.75),0)
        f[a:b]=hz(mm); vv=vol*np.array([en[min(i,len(en)-1)] for i in k])
        if b-a>3: vv[-gate:]=0 if not tri else vv[-gate:]
        if tri and b-a>4: vv[-2:]=0
        v[a:b]=np.round(vv); d[a:b]=DUTY[du]
    return f,v,d
def up(a): return np.repeat(a,FS//FR)
def pulse(f,v,d):
    f=q_pulse(f); ph=np.cumsum(up(f)/FS)%1; return np.where(ph<up(d),up(v),0.)
def triangle(f,v):
    ph=np.cumsum(up(q_tri(f))/FS)%1; s=np.floor(ph*32); w=np.where(s<16,15-s,s-16); on=up(v)>0
    # the real channel holds its last level when halted; approximate with a gentle gate
    g=np.convolve(on.astype(float),np.ones(64)/64,'same'); return w*g+7.5*(1-g)
_L=None
def lfsr(short=False):
    n=93 if short else 32767; r=1; out=np.zeros(n)
    for i in range(n):
        out[i]=r&1; b=(r&1)^((r>>(6 if short else 1))&1); r=(r>>1)|(b<<14)
    return out
LONG,SHORT=lfsr(),lfsr(True)
def noise(per,v,short=False):
    rate=CPU/np.array(NP,float)[np.clip(per,0,15).astype(int)]; ph=np.cumsum(up(rate)/FS).astype(np.int64)
    s=SHORT if short else LONG; return s[ph%len(s)]*up(v)
def drums(s,name,fpt,total):
    """k kick, s snare, h hat, o open hat, t tom, c crash; '-' rest. one char per 16th."""
    s=expand(s).replace(' ','').replace('|',''); n=int(round(total*fpt)); per=np.zeros(n); v=np.zeros(n); dm=np.full(n*(FS//FR),0.)
    if len(s)*12!=total: raise ValueError(f"{name}: drums {len(s)} steps, need {total//12}")
    for i,c in enumerate(s):
        a=int(round(i*12*fpt))
        def nz(p,vs):
            for k,x in enumerate(vs):
                if a+k<n: per[a+k]=p; v[a+k]=x
        def dp(f0,f1,L,amp,nzv=0):
            N=int(L*FS); t=np.arange(N)/FS; f=f1+(f0-f1)*np.exp(-t*38); w=np.sin(2*np.pi*np.cumsum(f)/FS)*np.exp(-t*9/L*.45)
            if nzv: w=w*.6+nzv*(LONG[(np.arange(N)//5)%32767]*2-1)*np.exp(-t*22)
            w=np.round(w*amp/2)*2; e=min(a*(FS//FR)+N,len(dm)); st=a*(FS//FR); dm[st:e]=w[:e-st]
        if c=='k': dp(210,48,.16,46); nz(12,[7,3])
        elif c=='s': dp(260,150,.13,34,.8); nz(5,[12,9,7,5,4,3,2,1])
        elif c=='h': nz(2,[5,2,1])
        elif c=='o': nz(3,[6,5,4,4,3,3,2,2,1,1])
        elif c=='t': dp(260,90,.17,42)
        elif c=='c': nz(4,[12,11,10,9,8,8,7,7,6,6,5,5,4,4,3,3,2,2,2,1,1,1])
    return per,v,dm
def mix(p1,p2,t,n,d):
    p=p1+p2; a=np.where(p>0,95.88/(8128/np.maximum(p,1e-9)+100),0)
    z=t/8227+n/12241+(d+64)/22638; b=np.where(z>0,159.79/(1/np.maximum(z,1e-9)+100),0); return a+b
def finish(x,gain=1.0,loop=True):
    x=x[:len(x)//OS*OS].reshape(-1,OS).mean(1)
    a=.9965; from_dc=x-x.mean(); y=from_dc
    # one-pole high-pass (console output stage), run twice over the loop so the seam matches
    src=np.concatenate([y,y]) if loop else y; X=np.fft.rfft(src); w=np.fft.rfftfreq(len(src),1/SR); H=(1j*w/38)/(1+1j*w/38)/(1+1j*w/13000)
    y=np.fft.irfft(X*H,len(src)); y=y[len(x):] if loop else y
    return (y*gain).astype(np.float32)
def song(name,bpm,p1,p2,tri,dr,loop=True,gain=1.25):
    a,t1=parse(p1,name+"/p1"); b,t2=parse(p2,name+"/p2"); c,t3=parse(tri,name+"/tri")
    if not t1==t2==t3: raise ValueError(f"{name}: lengths {t1/192},{t2/192},{t3/192} bars")
    fpt=FR*60/bpm/48; per,v,dm=drums(dr,name,fpt,t1)
    A=pulse(*tonal(a,t1,fpt)); B=pulse(*tonal(b,t1,fpt)); f,vv,_=tonal(c,t1,fpt,True); C=triangle(f,vv); N=noise(per,v)
    return finish(mix(A,B,C,N,dm),gain,loop)
