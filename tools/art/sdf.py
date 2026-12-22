"""Tiny signed-distance-field renderer: models solid shapes and quantises the shading to
NES palette ramps, so every sprite is consistent from all eight facing directions.

Model space (pixels): r = character's right, f = forward, u = up."""
import numpy as np
from nes import *

LIGHT=np.array([-0.52,0.42,0.74]); LIGHT/=np.linalg.norm(LIGHT)

def _rot(p,ax,ang):
    if not ang: return p
    c,s=np.cos(np.radians(ang)),np.sin(np.radians(ang)); q=p.copy()
    a,b={0:(1,2),1:(0,2),2:(0,1)}[ax]
    q[...,a]=c*p[...,a]+s*p[...,b]; q[...,b]=-s*p[...,a]+c*p[...,b]; return q

class Prim:
    def __init__(s,fn,ramp,rot=(0,0,0),c=(0,0,0),tex=None,flat=False,group=0):
        s.fn,s.ramp,s.rot,s.c,s.tex,s.flat,s.group=fn,ramp,rot,np.array(c,float),tex,flat,group
    def local(s,p):
        q=p-s.c
        for ax in (0,1,2): q=_rot(q,ax,s.rot[ax])
        return q
    def d(s,p): return s.fn(s.local(p))

def ell(c,rad,ramp,rot=(0,0,0),**k):
    rad=np.array(rad if hasattr(rad,'__len__') else (rad,)*3,float)
    def fn(q):
        k0=np.linalg.norm(q/rad,axis=-1); k1=np.linalg.norm(q/(rad*rad),axis=-1)
        return np.where(k1>1e-6,k0*(k0-1)/np.maximum(k1,1e-6),-rad.min())
    return Prim(fn,ramp,rot,c,**k)
def box(c,half,ramp,rot=(0,0,0),rd=0.0,**k):
    half=np.array(half,float)-rd
    def fn(q):
        a=np.abs(q)-half
        return np.linalg.norm(np.maximum(a,0),axis=-1)+np.minimum(a.max(-1),0)-rd
    return Prim(fn,ramp,rot,c,**k)
def cyl(c,r,h,ramp,rot=(0,0,0),r2=None,**k):
    """Upright cylinder/cone, half height h, bottom radius r, top radius r2."""
    r2=r if r2 is None else r2
    def fn(q):
        rr=np.linalg.norm(q[...,:2],axis=-1); t=np.clip((q[...,2]+h)/(2*h),0,1)
        a=rr-(r+(r2-r)*t); b=np.abs(q[...,2])-h
        sl=2*h/np.hypot(2*h,r-r2)
        return np.minimum(np.maximum(a*sl,b),0)+np.hypot(np.maximum(a*sl,0),np.maximum(b,0))
    return Prim(fn,ramp,rot,c,**k)
def cap(a,b,r,ramp,r2=None,**k):
    a,b=np.array(a,float),np.array(b,float); ba=b-a; r2=r if r2 is None else r2
    def fn(q):
        h=np.clip((q*ba).sum(-1)/max((ba*ba).sum(),1e-6),0,1)
        return np.linalg.norm(q-h[...,None]*ba,axis=-1)-(r+(r2-r)*h)
    return Prim(fn,ramp,(0,0,0),a,**k)
def torus(c,R,r,ramp,rot=(0,0,0),**k):
    def fn(q): return np.hypot(np.linalg.norm(q[...,:2],axis=-1)-R,q[...,2])-r
    return Prim(fn,ramp,rot,c,**k)

def render(prims,size=(32,32),origin=(16,24),yaw=0.0,vs=1.0,line=True,inner=2.2,edge_col=BLACK,bands=(0.12,0.70),far=70):
    """yaw in 45-degree steps: 0 faces the camera, 2 faces screen right. origin = pixel of model (0,0,0)."""
    w,h=size; X,Y=np.meshgrid(np.arange(w)+.5-origin[0],np.arange(h)+.5-origin[1])
    th=yaw*np.pi/4; F=np.array([np.sin(th),np.cos(th)]); R=np.array([-np.cos(th),np.sin(th)])
    # screen: sx=gx, sy=.5*gy - vs*u ; view ray keeps sx,sy constant
    dv=np.array([0,-2*vs,-1.0]); dv/=np.linalg.norm(dv)
    # start point far toward the viewer
    base=np.stack([X,np.zeros_like(X),-Y/vs],-1)
    P=base-dv*far; t=np.zeros_like(X); hit=np.zeros(X.shape,bool); alive=np.ones(X.shape,bool)
    def tomodel(g):
        return np.stack([g[...,0]*R[0]+g[...,1]*R[1],g[...,0]*F[0]+g[...,1]*F[1],g[...,2]],-1)
    def scene(g):
        m=tomodel(g); ds=np.stack([p.d(m) for p in prims],0); return ds
    for _ in range(90):
        g=P+dv*t[...,None]; d=scene(g).min(0)
        nh=alive&(d<0.05); hit|=nh; alive&=~nh; t=np.where(alive,t+np.maximum(d*0.85,0.04),t); alive&=t<2*far
        if not alive.any(): break
    img=blank(w,h)
    if not hit.any(): return img
    g=P+dv*t[...,None]; ds=scene(g); mid=ds.argmin(0)
    e=0.35; n=np.zeros_like(g)
    for a in range(3):
        o=np.zeros(3); o[a]=e; n[...,a]=scene(g+o).min(0)-scene(g-o).min(0)
    n/=np.maximum(np.linalg.norm(n,axis=-1,keepdims=True),1e-6)
    ndl=(n*LIGHT).sum(-1); m=tomodel(g)
    for i,p in enumerate(prims):
        sel=hit&(mid==i)
        if not sel.any(): continue
        r=p.ramp if hasattr(p.ramp,'__len__') else (p.ramp,)*3
        lv=np.where(ndl<bands[0],0,np.where(ndl<bands[1],1,2))
        if p.flat: lv=np.ones_like(lv)
        if len(r)==4: lv=np.where(ndl>0.965,3,lv)
        cols=np.array([rgba(c) for c in r],np.uint8); out=cols[np.minimum(lv,len(r)-1)]
        if p.tex is not None:
            ov=p.tex(p.local(m),n,lv)      # returns palette index array, -1 = keep
            for c in np.unique(ov[sel]):
                if c>=0: out[(ov==c)]=rgba(int(c))
        img[sel]=out[sel]
    if inner:   # black creases where one body overlaps another
        depth=np.where(hit,t,1e3); cre=np.zeros(hit.shape,bool)
        for ax in (0,1):
            for s in (1,-1):
                q=np.roll(depth,s,ax); hq=np.roll(hit,s,ax); cre|=hit&hq&((depth-q)>inner)
        img[cre]=edge_col
    return outline(img,edge_col) if line else img
