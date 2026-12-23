"""Generates assets/gfx/sprites.png + sprites.json (name -> [x,y,w,h,ox,oy], offsets from the part origin).
Characters are separate body parts (head, body, hands, feet, wings...) that the game strings together."""
import sys, json
from sdf import *

OUT=sys.argv[1] if len(sys.argv)>1 else "assets/gfx"
SPR={}
def add(name,im,origin):
    a=im[...,3]>0
    if not a.any(): print("EMPTY",name); return
    ys,xs=np.where(a); y0,y1,x0,x1=ys.min(),ys.max()+1,xs.min(),xs.max()+1
    SPR[name]=(im[y0:y1,x0:x1],int(x0-origin[0]),int(y0-origin[1]))
def turn(name,prims,size=(40,40),origin=(20,24),vs=.9,**k):
    for d in range(8): add(f"{name}_{d}",render(prims,size,origin,yaw=d,vs=vs,**k),origin)
def one(name,prims,size=(48,64),origin=(24,44),vs=1.0,yaw=0,**k): add(name,render(prims,size,origin,yaw=yaw,vs=vs,**k),origin)
W=[0x10,0x30,0x30]; K=[0x0F,0x0F,0x0F]; GOLD=[0x18,0x28,0x38,0x30]; RED=[0x07,0x16,0x26,0x36]; STEEL=[0x2D,0x00,0x10,0x30]
WOOD=[0x08,0x18,0x28]; GREY=[0x2D,0x00,0x10]

def eyes(r,f,u,ew=1.9,eh=2.6,iris=K,sep=None,look=0.9,closed=False,lid=None):
    out=[]
    for s in(-1,1):
        x=(sep or r)*s
        if closed: out.append(cap((x-1.4,f+.9,u),(x+1.4,f+.9,u),.65,K)); continue
        out.append(ell((x,f,u),(ew,1.3,eh),W))
        out.append(ell((x*.86,f+look,u-.3),(.95,.8,1.5),iris))
        if lid: out.append(box((x,f+.6,u+eh*.85),(ew,1.2,.8),lid,rot=(0,-14*s,0)))
    return out

# ================================================================== HELIO  (balloon dragon)
FORMS={
 "default":dict(main=[0x02,0x12,0x21,0x31],belly=[0x27,0x37,0x30],trim=GOLD,hand=[0x10,0x30,0x30],foot=[0x07,0x16,0x26],wing=[0x12,0x21,0x31]),
 "serpent":dict(main=[0x0A,0x1A,0x2A,0x39],belly=[0x28,0x38,0x30],trim=[0x15,0x25,0x35],hand=[0x10,0x30,0x30],foot=[0x08,0x18,0x28],wing=[0x1A,0x29,0x39]),
 "bush":dict(main=[0x07,0x16,0x27,0x38],belly=[0x28,0x38,0x30],trim=[0x16,0x28,0x38],hand=[0x17,0x28,0x38],foot=[0x0F,0x07,0x17],wing=[0x16,0x27,0x28]),
 "phocid":dict(main=[0x21,0x31,0x30,0x30],belly=[0x32,0x30,0x30],trim=[0x11,0x21,0x3C],hand=[0x11,0x21,0x31],foot=[0x11,0x21,0x31],wing=[0x21,0x3C,0x30]),
 "metal":dict(main=[0x2D,0x00,0x10,0x30],belly=[0x00,0x10,0x30],trim=[0x05,0x15,0x25],hand=[0x2D,0x10,0x30],foot=[0x0F,0x2D,0x00],wing=[0x2D,0x10,0x30]),
}
def helio():
    for fn,c in FORMS.items():
        m,b,t=c["main"],c["belly"],c["trim"]
        def head(blink):
            p=[ell((0,0,0),(6.6,6.2,6.0),m), ell((0,4.6,-2.4),(3.6,3.2,2.3),m if fn!="metal" else b), ell((0,5.4,-3.1),(3.0,2.9,1.5),b)]
            p+=[ell((s*1.3,7.6,-1.4),(.6,.6,.6),K) for s in(-1,1)]
            p+=eyes(2.6,4.6,1.4,2.1,2.9,closed=blink)
            if fn=="metal":
                p+=[cyl((0,0,3.4),6.9,2.4,STEEL,r2=6.2), ell((0,0,5.6),(6.4,6.2,3.6),STEEL), cap((0,-1,8),(0,-5,10),1.6,[0x05,0x15,0x25],r2=2.4),cap((0,-5,10),(0,-9,7),2.4,[0x05,0x15,0x25],r2=.8)]
            elif fn=="bush":
                p+=[cap((0,1,5),(0,-1,11),2.8,[0x16,0x27,0x38],r2=.6),cap((3,0,4),(4.6,-2,8.6),2,[0x16,0x27,0x28],r2=.5),cap((-3,0,4),(-4.6,-2,8.6),2,[0x16,0x27,0x28],r2=.5)]
            elif fn=="phocid":
                p+=[ell((0,-1,5.8),(3.4,3.4,2.6),[0x32,0x30,0x30]),cap((3.6,5,-2.4),(7.4,5.5,-1.6),.45,K),cap((-3.6,5,-2.4),(-7.4,5.5,-1.6),.45,K)]
            elif fn=="serpent":
                p+=[cap((0,2-3*k,6.4-k*.9),(0,.5-3*k,9.4-k*1.3),1.8,t,r2=.6) for k in range(3)]
                p+=[cap((s*3.4,-1,4.4),(s*6,-4,8),1.5,GOLD,r2=.5) for s in(-1,1)]
            else:
                p+=[cap((s*3.2,-.6,4.4),(s*4.8,-3,8.8),1.7,t,r2=.6) for s in(-1,1)]
                p+=[ell((0,-1.5,6.2),(1.4,3.2,1.6),t)]
            return p
        turn(f"helio_{fn}_head",head(False)); turn(f"helio_{fn}_blink",head(True))
        turn(f"helio_{fn}_body",[ell((0,0,0),(4.4,3.9,4.6),m),ell((0,1.7,-.3),(3.1,2.6,3.6),b)])
        turn(f"helio_{fn}_foot",[ell((0,1.2,0),(2.4,3.7,2.0),c["foot"]),ell((0,2.6,-.9),(2.6,2.6,1.1),W if fn!="metal" else STEEL)])
        add(f"helio_{fn}_hand",render([ell((0,0,0),(2.7,2.7,2.6),c["hand"])],(16,16),(8,8),vs=.9),(8,8))
        add(f"helio_{fn}_fist",render([ell((0,0,0),(4.6,4.6,4.4),c["hand"])],(20,20),(10,10),vs=.9),(10,10))
        add(f"helio_{fn}_tail0",render([ell((0,0,0),2.5,m)],(16,16),(8,8),vs=.9),(8,8))
        add(f"helio_{fn}_tail1",render([ell((0,0,0),1.9,m)],(16,16),(8,8),vs=.9),(8,8))
        add(f"helio_{fn}_tail2",render([ell((0,0,0),(1.9,1.9,2.3),t)],(16,16),(8,8),vs=.9),(8,8))
        big=1.45 if fn=="serpent" else 1.0
        for flap,a in((0,28),(1,-22)):
            for sd,s in(("l",-1),("r",1)):
                turn(f"helio_{fn}_wing{sd}{flap}",[ell((s*3.4*big,-.6,0),(3.8*big,1.1,2.5*big),c["wing"],rot=(0,s*a,0)),ell((s*5.6*big,-1.0,1.2*(1 if flap==0 else -1)),(2.2*big,.9,1.5*big),c["wing"],rot=(0,s*a,0))])

# ================================================================== ANIGI  (player two)
def anigi():
    skin=[0x17,0x27,0x37]; hair=[0x0F,0x07,0x17]
    AF={"default":([0x04,0x14,0x24,0x34],GOLD),"serpent":([0x0A,0x1A,0x2A,0x39],GOLD),"bush":([0x07,0x16,0x27,0x38],[0x16,0x28,0x38]),
        "phocid":([0x21,0x31,0x30,0x30],[0x11,0x21,0x3C]),"metal":(STEEL,[0x05,0x15,0x25])}
    for fn,(m,t) in AF.items():
        def head(blink):
            p=[ell((0,0,-.4),(5.4,5.2,5.2),skin),ell((0,-1.7,1.4),(6.2,5.4,5.4),hair),ell((0,2.2,4.1),(5.0,3.2,2.2),hair)]
            p+=eyes(2.3,4.3,.1,1.6,2.4,closed=blink)
            p+=[torus((0,-.6,3.0),5.8,.95,t,rot=(14,0,0)),ell((0,4.9,4.6),(1.5,1.2,1.7),[0x11,0x21,0x3C])]
            if fn=="metal": p+=[ell((0,-.6,4.4),(6.4,6.2,4.0),STEEL)]
            if fn=="bush": p+=[cap((0,0,6),(0,-2,11),2.6,[0x16,0x27,0x38],r2=.6)]
            return p
        turn(f"anigi_{fn}_head",head(False)); turn(f"anigi_{fn}_blink",head(True))
        turn(f"anigi_{fn}_body",[cyl((0,0,-1),5.0,3.6,m,r2=2.6),ell((0,0,2.4),(3.1,2.7,2.4),m),torus((0,0,.6),3.2,.7,t)])
        turn(f"anigi_{fn}_foot",[ell((0,1.0,0),(2.1,3.2,1.9),[0x0F,0x08,0x18])])
        add(f"anigi_{fn}_hand",render([ell((0,0,0),(2.3,2.3,2.3),skin)],(16,16),(8,8),vs=.9),(8,8))
        add(f"anigi_{fn}_fist",render([ell((0,0,0),(4.2,4.2,4.1),skin)],(20,20),(10,10),vs=.9),(10,10))
        for k,r in enumerate((2.7,2.3,1.8)): add(f"anigi_{fn}_tail{k}",render([ell((0,0,0),r,hair if k<2 else t)],(16,16),(8,8),vs=.9),(8,8))

# ================================================================== VIXEN  (secret character)
INK=[0x0F,0x0F,0x2D]
# hair, outfit, belt, buckle and buttons
VIXEN={"default":([0x05,0x16,0x16,0x26],INK,[0x05,0x16,0x26],GOLD),
 "serpent":([0x0A,0x1A,0x2A,0x39],[0x0F,0x0B,0x0A],[0x15,0x25,0x35],GOLD),
 "bush":([0x16,0x27,0x28,0x38],[0x0F,0x07,0x07],[0x17,0x28,0x38],GOLD),
 "phocid":([0x11,0x21,0x31,0x30],[0x0F,0x01,0x12],[0x21,0x3C,0x30],[0x10,0x30,0x30]),
 "metal":(STEEL,[0x0F,0x2D,0x00],[0x05,0x15,0x25],[0x10,0x30,0x30])}
def vixen(only=None):
    fur=[0x3D,0x30,0x30]; lid=[0x2D,0x2D,0x00]
    for fn,(hair,suit,belt,gold) in VIXEN.items():
        if only and fn!=only: continue
        dark=hair[0]
        def curl(q,n,lv):      # the swirl drawn into the big fringe
            x,z=q[...,0]+.2,q[...,2]+.6; r=np.hypot(x,z); a=np.arctan2(z,x)
            return np.where((np.abs(r-(1.1+(a+np.pi)*.42))<.42)&(q[...,1]>0)&(r<3.6),dark,-1)
        def head(blink,m):     # m mirrors the hairstyle, see below
            p=[ell((0,.6,-.6),(5.8,5.0,5.2),fur),ell((0,4.8,-2.7),(2.9,2.9,2.0),fur),ell((0,7.6,-1.9),(1.0,.8,.8),K)]
            p+=[cap((m*-1.9,6.5,-3.7),(m*-.2,7.2,-4.1),.45,K)]                                # smile
            if blink: p+=[cap((m*-4.2,4.6,-.6),(m*-1.5,5.6,-.6),.7,K)]
            else:
                p+=[ell((m*-3.0,4.6,-.2),(2.4,1.4,2.9),W),ell((m*-2.9,5.6,-.5),(1.35,.9,2.2),K)]
                p+=[ell((m*-3.1,4.7,2.6),(2.3,1.5,.7),lid)]                                 # eyeshadow
            p+=[cap((m*-5.0,4.4,1.6),(m*-6.8,3.8,3.0),.55,K,r2=.35)]                             # lash
            p+=[ell((0,-2.0,1.4),(6.8,5.6,6.0),hair),ell((m*-3.6,1.2,4.9),(3.4,3.4,2.1),hair,rot=(0,m*-24,0))]
            p+=[ell((m*3.7,2.8,1.9),(4.1,3.7,4.5),hair,tex=curl)]                            # fringe over one eye
            p+=[ell((m*-6.6,-1.0,-2.5),(2.5,3.3,2.9),hair),ell((m*6.3,-.2,-3.0),(2.6,3.4,2.6),hair),ell((0,-4.2,-2.6),(5.2,2.9,3.4),hair)]
            for s in(-1,1):                                                                # ears
                p+=[cap((s*4.2,-.8,5.2),(s*6.4,-1.4,11.2),3.1,fur if fn!="metal" else [0x10,0x30,0x30],r2=.5),cap((s*4.8,1.7,7.2),(s*5.7,.3,9.4),.7,[belt[1]],r2=.3)]
            if fn=="bush": p+=[cap((0,-1,6),(0,-3,11.5),2.4,[0x16,0x28,0x38],r2=.5)]
            if fn=="serpent": p+=[cap((0,-1-3*k,7-k*1.2),(0,-2.6-3*k,9.6-k*1.6),1.5,belt,r2=.5) for k in range(2)]
            if fn=="phocid": p+=[ell((0,-.6,7.0),(2.6,2.6,1.8),[0x3C,0x30,0x30])]
            return p
        for d in range(8):      # like the concept art, the fringe swaps sides so that her open eye always faces the camera
            m=-1 if d in(1,2,3) else 1
            for nm,b in(("head",False),("blink",True)): add(f"vixen_{fn}_{nm}_{d}",render(head(b,m),(44,48),(22,28),yaw=d,vs=.9),(22,28))
        body=[ell((0,0,2.0),(3.6,3.0,3.2),suit),ell((0,-.1,-2.6),(4.2,3.5,2.8),suit),cyl((0,0,-.7),3.7,1.0,belt),
              box((0,3.7,-.7),(.9,.5,.8),gold),ell((0,2.3,4.2),(1.2,1.2,1.5),fur)]
        body+=[ell((s*1.8,2.5,2.0),(.5,.6,.5),[gold[1]]) for s in(-1,1)]
        turn(f"vixen_{fn}_body",body)
        turn(f"vixen_{fn}_foot",[ell((0,1.6,-.6),(2.2,3.4,1.5),INK),ell((0,2.9,.5),(1.0,1.0,.5),[0x10,0x30,0x30]),cyl((0,-.4,2.4),3.1,1.9,suit,r2=2.1)])
        turn(f"vixen_{fn}_hand",[ell((0,.6,-.4),(2.2,2.2,2.2),fur),cyl((0,-1.0,1.8),3.0,1.3,suit,r2=1.8,rot=(-28,0,0))],(20,20),(10,11))
        turn(f"vixen_{fn}_fist",[ell((0,1.2,-.4),(4.1,4.1,4.0),fur),cyl((0,-2.4,2.6),4.2,1.8,suit,r2=2.8,rot=(-28,0,0))],(28,28),(14,15))
        for k,a in enumerate((-1,0,1)):                                                    # one brush, three stages of the swish
            turn(f"vixen_{fn}_tail{k}",[cap((0,0,0),(a*1.4,-4.4,.6),1.7,fur,r2=3.2),ell((a*2.9,-7.6,3.6),(3.9,4.2,4.8),fur),cap((a*3.7,-8.8,6.6),(a*4.6,-7.6,12.4),3.3,fur,r2=.5)],(48,48),(24,30))

# ================================================================== ENEMIES
def enemies():
    # Nibbler: all jaw, two feet
    pu=[0x04,0x14,0x24,0x34]
    for nm,o in(("",0),("_open",1)):
        p=[ell((0,0,1.5+o),(7.4,6.8,5.6),pu),ell((0,.8,-2.6-o),(6.6,6.6,3.0),[0x13,0x23,0x33])]
        p+=[cyl((x,6.2-abs(x)*.28,-.6+o*.2),1.0,1.5,W,r2=.2,rot=(180,0,0)) for x in(-4,-1.4,1.4,4)]
        p+=eyes(3.0,4.6,4.4+o,2.2,2.6,iris=[0x05,0x05,0x05],lid=pu)
        p+=[cap((0,-2,6),(0,-5,10),1.5,GOLD,r2=.5)]
        if o: p+=[box((0,4.5,-.4),(4.6,3,1.4),K)]
        turn(f"nibbler{nm}",p,(44,44),(22,26))
    turn("nibbler_foot",[ell((0,1,0),(2.5,3.4,1.9),GOLD)])
    # Hopper frog
    gr=[0x0A,0x1A,0x2A,0x39]
    for nm,st in(("",0),("_leap",1)):
        p=[ell((0,0,0),(7.2,6.6 if not st else 7.6,5.0 if not st else 4.6),gr),ell((0,2.6,-1.8),(5.8,5.0,3.0),[0x28,0x38,0x30])]
        for s in(-1,1): p+=[ell((s*3.8,2.2,5.0),(2.8,2.6,2.8),gr),ell((s*3.8,4.2,5.2),(1.8,1.2,2.0),W),ell((s*3.7,5.2,5.1),(.9,.7,1.4),K)]
        p+=[cap((-3.6,6.3,-.4),(3.6,6.3,-.4),.55,K)]
        turn(f"hopper{nm}",p,(44,44),(22,26))
    turn("hopper_leg",[ell((0,0,0),(2.7,4.2,2.5),gr)]); turn("hopper_foot",[ell((0,1.5,0),(3.0,4.2,1.3),[0x18,0x28,0x38])])
    # Buzzfly
    st=lambda q,n,lv: np.where((np.floor(q[...,1]/2.1).astype(int)%2)==0,0x0F,-1)
    turn("buzzfly",[ell((0,3,1),(4.2,4,4),GOLD),ell((0,-3.4,-.6),(4.4,5.6,4.2),GOLD,tex=st),cyl((0,-9.6,-1.4),1.2,1.8,W,r2=.1,rot=(-100,0,0))]+eyes(2.7,5.6,1.8,2.1,2.6,iris=[0x05,0x05,0x05]),(44,44),(22,26))
    for k,a in((0,35),(1,-15)):
        for sd,s in(("l",-1),("r",1)): turn(f"buzz_wing{sd}{k}",[ell((s*4.8,-1,0),(5.0,2.8,.9),[0x21,0x31,0x30],rot=(0,s*a,0))])
    # Spitter plant
    for nm,o in(("",0),("_puff",1)):
        r=5.8+o*1.5
        turn(f"spitter{nm}",[ell((0,0,0),(r,r,r*.95),[0x05,0x15,0x25,0x35]),cyl((0,r*.9,0),2.6+o*.6,2.6,[0x16,0x27,0x38],rot=(-80,0,0),r2=3.4),cyl((0,r*.9+2.4,.5),2.0,.7,K,rot=(-80,0,0))]
             +[ell((s*3.2,2.4+o,r*.72),(1.7,1.6,1.9),W) for s in(-1,1)]+[ell((s*3.0,3.7+o,r*.76),(.8,.7,1.1),K) for s in(-1,1)]
             +[ell((a*4.2,-3.4,3.5),(1.3,1.3,1.3),W) for a in(-1,0,1)],(48,48),(24,28))
    one("spitter_base",[cyl((0,0,2),6.2,2,WOOD,r2=7.2),cyl((0,0,4.4),7.4,.9,GOLD)]+[ell((np.cos(a)*7,np.sin(a)*7,5.5),(3.6,3.6,1.1),[0x0A,0x1A,0x2A]) for a in np.arange(0,6.28,1.05)])
    add("spitter_stem",render([ell((0,0,0),2.2,[0x0A,0x1A,0x2A])],(16,16),(8,8)),(8,8))
    # Spikeback
    for nm,o in(("",0),("_out",1)):
        p=[ell((0,-1,1),(7.4,7.6,6.2),[0x07,0x17,0x27,0x37]),torus((0,-1,-1.4),6.8,1.4,GOLD)]
        dirs=[(0,0,1),(.7,0,.6),(-.7,0,.6),(0,-.75,.6),(0,.6,.75),(.5,-.6,.35),(-.5,-.6,.35)]
        if o:
            for v in dirs:
                v=np.array(v)/np.linalg.norm(v); a=np.array([0,-1,1])+v*np.array([6.6,6.8,5.4]); p.append(cap(a,a+v*5.2,1.7,W,r2=.25))
        else:
            for v in dirs:
                v=np.array(v)/np.linalg.norm(v); a=np.array([0,-1,1])+v*np.array([6.8,7.0,5.7]); p.append(ell(a,1.5,[0x0F,0x08,0x18]))
        turn(f"spikeback{nm}",p,(48,48),(24,28))
    turn("spikeback_head",[ell((0,0,0),(3.8,3.9,3.5),[0x0A,0x1A,0x2A])]+eyes(1.9,2.7,1.0,1.4,1.8))
    turn("spikeback_foot",[ell((0,.6,0),(2.3,2.8,1.7),[0x0A,0x1A,0x2A])])
    # Shield knight
    turn("knight_head",[ell((0,0,0),(5.0,5.0,5.4),STEEL),box((0,4.2,.4),(3.6,1.4,.9),K),cap((0,-1,5),(0,-4,9),1.6,RED[:3],r2=2.2),cap((0,-4,9),(0,-8,6),2.2,RED[:3],r2=.7),ell((-1.7,5.2,.4),(.8,.6,.8),[0x16]*3),ell((1.7,5.2,.4),(.8,.6,.8),[0x16]*3)],(44,44),(22,26))
    turn("knight_body",[cyl((0,0,0),4.4,3.6,[0x2D,0x00,0x10],r2=5.2),box((0,4.4,0),(1.6,.8,3),RED[:3])])
    turn("knight_foot",[ell((0,1,0),(2.4,3.3,1.9),[0x0F,0x2D,0x00])])
    turn("knight_shield",[box((0,0,0),(5.2,1.1,6.0),[0x07,0x16,0x26],rd=1),box((0,.9,0),(1.1,.8,5.2),GOLD[:3]),box((0,.9,1),(4.4,.8,1.1),GOLD[:3])],(44,44),(22,26))
    add("knight_hand",render([ell((0,0,0),2.5,STEEL)],(16,16),(8,8)),(8,8))
    turn("knight_mace",[cap((0,0,-2),(0,0,4),.9,WOOD),ell((0,0,6.5),3.0,GREY)]+[cap((np.cos(a)*2.5,np.sin(a)*2.5,6.5),(np.cos(a)*4.4,np.sin(a)*4.4,6.5),.9,W,r2=.2) for a in np.arange(0,6.2,1.57)])
    # King Ribbit (boss)
    kg=[0x0B,0x1A,0x2A,0x39]
    for nm,o in(("",0),("_open",1)):
        p=[ell((0,0,0),(18,16,13),kg),ell((0,5,-5),(15,13,8),[0x18,0x28,0x38])]
        for s in(-1,1): p+=[ell((s*9,4,12),(6.4,6,6.4),kg),ell((s*9,8.4,12.6),(4.6,3,5.0),W),ell((s*8.6,11,12.2),(2.1,1.4,3.2),K),box((s*9,8.6,17),(5,3,1.5),kg,rot=(0,-18*s,0))]
        p+=[cyl((0,-3,15.5),6.6,3,GOLD)]+[cap((np.cos(a)*6,np.sin(a)*6-3,18),(np.cos(a)*6.8,np.sin(a)*6.8-3,22),1.6,GOLD,r2=.4) for a in np.arange(.5,6.7,1.257)]+[ell((0,4,15.6),(1.6,1.2,1.8),RED)]
        if o: p+=[ell((0,14,-2),(9,4.2,5.4),K),ell((0,16.2,-5),(5.6,3,2),[0x15,0x25,0x35])]
        else: p+=[cap((-9,13.6,-1),(0,15.8,-2.6),.9,K),cap((0,15.8,-2.6),(9,13.6,-1),.9,K)]
        p+=[ell((x,y,u),2.0,[0x0A,0x0A,0x1A]) for x,y,u in((-14,-5,6),(13,-7,5),(5,-14,6),(-6,-13,7))]
        turn(f"ribbit{nm}",p,(72,72),(36,42),inner=3)
    turn("ribbit_foot",[ell((0,3,0),(6.5,8.6,3),kg)]+[ell((s*4.6,10,-.6),(2.4,3,1.9),GOLD[:3]) for s in(-1,0,1)],(48,48),(24,28))
    turn("ribbit_hand",[ell((0,0,0),(5,5,4.4),kg)]+[ell((s*3.6,4,-.6),(1.8,2.6,1.7),GOLD[:3]) for s in(-1,0,1)],(40,40),(20,22))
    add("tongue",render([ell((0,0,0),2.6,[0x15,0x25,0x35])],(16,16),(8,8)),(8,8)); add("tongue_tip",render([ell((0,0,0),(5,5,4),[0x15,0x25,0x35])],(24,24),(12,12)),(12,12))

# ================================================================== PROPS
def props():
    for k,a in enumerate((90,60,30,0,150,120)):   # spinning Sun Coin
        one(f"coin_{k}",[cyl((0,0,0),4.8,1.0,GOLD,rot=(90,0,0)),cyl((0,0,0),2.8,1.35,[0x08,0x17,0x27],rot=(90,0,0)),box((0,0,0),(.7,1.6,1.8),[0x28,0x38,0x30])],(24,24),(12,14),yaw=(a-90)/45)
    for k in range(6):
        one(f"key_{k}",[torus((0,0,5.5),2.9,1.25,GOLD,rot=(90,0,0)),cap((0,0,2.6),(0,0,-5.6),1.15,GOLD),box((2.1,0,-4.8),(1.7,1.0,.9),GOLD),box((1.8,0,-2),(1.4,1.0,.9),GOLD)],(28,32),(14,18),yaw=k*4/6-2/6)
        one(f"relic_{k}",[ell((0,0,0),(5.2,5.2,5.8),[0x07,0x17,0x28,0x30]),ell((0,3.7,0),(3.0,2.2,3.4),[0x05,0x15,0x25,0x30]),torus((0,0,0),5.6,1.1,GOLD)]+[cap((0,0,s*5.2),(0,0,s*8),1.7,GOLD,r2=.4) for s in(-1,1)],(32,32),(16,18),yaw=k*8/6)
    H=[ell((-2.2,0,1.6),(3.0,2.4,3.0),RED),ell((2.2,0,1.6),(3.0,2.4,3.0),RED),cyl((0,0,-1.8),.8,3.0,RED,r2=4.5)]
    one("heart",H,(24,24),(12,14)); one("heart_big",[ell((-3.6,0,2.4),(4.8,3.6,4.8),RED),ell((3.6,0,2.4),(4.8,3.6,4.8),RED),cyl((0,0,-3),1.0,4.8,RED,r2=7.4)],(32,32),(16,18))
    one("oneup",[ell((0,0,0),(5.6,5.4,5.4),FORMS["default"]["main"]),ell((0,4,-2.2),(3.4,3,2),FORMS["default"]["belly"])]+[cap((s*2.8,-.6,3.8),(s*4.2,-2,8),1.5,GOLD,r2=.5) for s in(-1,1)]+eyes(2.3,4.2,1.2,1.8,2.5),(32,32),(16,20))
    # form orbs / utility pickups on their pedestal
    for n,c in(("serpent",[0x0A,0x1A,0x2A,0x39]),("bush",[0x07,0x16,0x27,0x38]),("phocid",[0x11,0x21,0x31,0x30]),("metal",STEEL),("time",[0x04,0x14,0x24,0x30]),("rock",[0x18,0x28,0x38,0x30]),("dashdust",[0x05,0x15,0x25,0x35])):
        im=render([ell((0,0,0),(7,7,7.4),c)],(28,28),(14,15))
        G={"serpent":["..ww..",".w..w.",".w....","..ww..","....w.",".w..w.","..ww.."],"bush":["..w...","..ww..",".www..",".wwww.","ww.www","ww..ww",".wwww."],"phocid":["w..w..w",".w.w.w.","..www..","wwwwwww","..www..",".w.w.w.","w..w..w"],
           "metal":[".wwwww.","wwwwwww","wwwwwww","w.....w","ww.w.ww","ww.w.ww",".w.w.w."],"time":[".wwwww.","..www..","...w...","...w...","..w.w..",".wwwww."],"rock":["...w...","..www..",".wwwww.","wwwwwww",".wwwww."],"dashdust":["w..w...",".w..w..","..w..w.","...w..w","..w..w.",".w..w..","w..w..."]}[n]
        g=from_rows(G,{'w':0x30 if n not in("metal","rock","phocid") else 0x0F}); blit(im,g,14-g.shape[1]//2,15-g.shape[0]//2); add(f"orb_{n}",im,(14,15))
    one("pedestal",[cyl((0,0,1),7,1,GREY,r2=6),cyl((0,0,4),4,2.6,GREY),cyl((0,0,7),6,1,GOLD,r2=7)])
    # springs
    for nm,h in(("",0),("_out",9)):
        for col,rmp in(("red",RED),("yellow",GOLD),("blue",[0x02,0x12,0x21,0x31])):
            one(f"spring_{col}{nm}",[cyl((0,0,1.3),8,1.3,GREY)]+[torus((0,0,3+i*(1.8+h/3)),4.4,.9,STEEL) for i in range(3)]+[cyl((0,0,8+h),9,1.5,rmp,r2=8.4),cyl((0,0,9.7+h),4,.5,W)])
    # checkpoint lantern
    for nm,c,gl in(("off",[0x2D,0x00,0x10],K),("on",[0x16,0x28,0x38,0x30],K)):
        one(f"checkpoint_{nm}",[cyl((0,0,1.5),6,1.5,GREY,r2=5),cyl((0,0,12),1.5,10,WOOD),box((0,0,23),(5,5,1),GOLD),box((0,0,33),(5,5,1),GOLD),ell((0,0,28),(3.8,3.8,4.2),c)]+[cyl((x,y,28),.6,4.4,GOLD) for x in(-4,4) for y in(-4,4)]+[cyl((0,0,36),4.5,2.4,RED if nm=="on" else GREY,r2=.6)])
    # doors: stone arch facing S (toward screen lower-left = +y) and E (+x). yaw: +y is ground (-1,1) => yaw 7, +x is (1,1) => yaw 1
    for fc,yw in(("s",7),("e",1)):
        def arch(col): return [box((-9.5,0,13),(3,4.5,13),col,tex=lambda q,n,lv:np.where((np.floor((q[...,2]+13)/6.5).astype(int)*6.5+.9>(q[...,2]+13)),0x0F,-1)),box((9.5,0,13),(3,4.5,13),col,tex=lambda q,n,lv:np.where((np.floor((q[...,2]+13)/6.5).astype(int)*6.5+.9>(q[...,2]+13)),0x0F,-1)),
                 box((0,0,28.5),(12.5,4.5,3.2),col),ell((0,3.4,28.5),(2.6,2.4,2.6),GOLD)]
        dark=[box((0,-1.5,13),(7,1.5,13),K)]
        one(f"door_{fc}",arch(STEEL)+dark,(64,64),(32,46),yaw=yw)
        plank=lambda q,n,lv: np.where((np.floor(q[...,0]/3.4).astype(int)*3.4+.7>q[...,0]),0x0F,-1)
        one(f"door_locked_{fc}",arch(STEEL)+[box((0,0,13),(7,1.5,13),[0x08,0x18,0x28],tex=plank),box((0,1.7,6),(7,.6,1.2),GREY),box((0,1.7,20),(7,.6,1.2),GREY),box((0,2.2,13),(3,1.4,3.6),GOLD),ell((0,3.6,13.6),(1.1,.9,1.1),K),box((0,3.6,12),(.6,.6,1.4),K)],(64,64),(32,46),yaw=yw)
        one(f"door_secret_{fc}",arch([0x03,0x13,0x23,0x33])+dark,(64,64),(32,46),yaw=yw)
        bars=[box((x,0,16),(1.1,1.1,16),STEEL) for x in(-12,-6,0,6,12)]+[box((0,0,u),(15.5,1.2,1.3),STEEL) for u in(6,18,30)]
        one(f"gate_{fc}",bars,(64,64),(32,46),yaw=yw)
        one(f"gate_frame_{fc}",[box((s*15,0,18),(1.6,2.2,18),[0x07,0x17,0x27]) for s in(-1,1)],(64,72),(32,54),yaw=yw)
    # goal ring
    for k in range(4):
        for nm,c1,c2 in(("",GOLD,[0x12,0x21,0x31]),("_secret",[0x04,0x14,0x24,0x34],[0x16,0x27,0x38])):
            a0=k*np.pi/8
            one(f"goal{nm}_{k}",[torus((0,0,20),13,2.6,c1,rot=(90,0,0)),cyl((0,0,20),11,.5,c2,rot=(90,0,0),tex=lambda q,n,lv,a0=a0,c2=c2:np.where(np.sin(np.arctan2(q[...,0],q[...,1])*3+np.hypot(q[...,0],q[...,1])*.7-a0*4)>0.25,c2[2],c2[0])),cyl((0,0,2),7,2,GREY,r2=5)]+[ell((np.cos(a0+j*np.pi/2)*13,0,20+np.sin(a0+j*np.pi/2)*13),2.9,RED if nm=="" else [0x11,0x21,0x3C]) for j in range(4)],(64,72),(32,54))
    # solid blocks: 1 cell = 32 ground px along the diagonal => 22.6 x 22.6 rotated 45 deg
    S=16/np.sqrt(2)*1.0
    def cube(name,h,ramp,tex=None,extra=[],size=(48,64),org=(24,44)): one(name,[box((0,0,h/2),(S-.6,S-.6,h/2),ramp,tex=tex)]+extra,size,org,yaw=1,bands=(-.2,.6),inner=0)
    crack=lambda q,n,lv: np.where((np.abs(np.sin(q[...,0]*.55+q[...,2]*.4)+np.sin(q[...,1]*.6-q[...,2]*.3))<.13),0x0F,-1)
    cube("block_cracked",15,[0x08,0x17,0x27],crack)
    cube("block_ice",15,[0x11,0x21,0x31],lambda q,n,lv: np.where(np.abs(((q[...,0]+q[...,1]+q[...,2])%9)-2)<1,0x30,-1))
    cube("block_item",13,[0x17,0x28,0x38],lambda q,n,lv: np.where((np.abs(np.abs(q[...,0])-7.5)<.9)&(np.abs(np.abs(q[...,2])-4)<.9),0x07,-1),[box((0,S-.4,7.5),(1.2,.8,1.2),K),box((0,S-.4,10),(2.4,.8,.8),K),box((2,S-.4,9),(.8,.8,1.6),K),box((0,S-.4,4),(1,.8,.8),K),box((S-.4,0,7.5),(.8,1.2,1.2),K),box((S-.4,0,10),(.8,2.4,.8),K),box((S-.4,0,4),(.8,1,.8),K)])
    cube("block_used",13,[0x08,0x08,0x18])
    one("bramble",[cap((np.cos(a)*7,np.sin(a)*7,1),(np.cos(a+2)*6,np.sin(a+2)*6,12+3*np.sin(a*3)),1.6,[0x0B,0x0A,0x1A]) for a in np.arange(0,6.2,.8)]+[cap((np.cos(a)*7,np.sin(a)*7,5+4*np.sin(a*2)),(np.cos(a)*11,np.sin(a)*11,6+5*np.sin(a*2)),1.0,[0x15,0x25,0x35],r2=.2) for a in np.arange(.3,6.4,.78)])
    # moving platforms (2x2 cells=64px wide, and 1x1)
    for n,rmp,tx in(("wood",WOOD,lambda q,n,lv:np.where((q[...,1]%5.65)<.9,0x0F,-1)),("stone",STEEL,lambda q,n,lv:np.where(((q[...,0]%11.3)<.9)|((q[...,1]%11.3)<.9),0x2D,-1)),("ice",[0x11,0x21,0x31],lambda q,n,lv:np.where((np.abs((q[...,0]+q[...,1])%14-3)<1),0x30,-1))):
        for sz,k in((1,1),(2,2)):
            one(f"plat_{n}_{sz}",[box((0,0,-3),(S*k-.7,S*k-.7,3),rmp,tex=tx,rd=.6),box((0,0,-7),(S*k*.6,S*k*.6,1.4),GREY)],(96,80),(48,40),yaw=1,bands=(-.2,.6),inner=0)
    # minecart along x (yaw 1) and y (yaw 7)
    for fc,yw in(("x",1),("y",7)):
        cart=[box((0,0,8),(6.4,9.4,5),[0x07,0x17,0x27],rd=1,tex=lambda q,n,lv:np.where((np.abs(np.abs(q[...,1])-5)<.7),0x0F,-1)),box((0,0,12.6),(7.2,10.2,1.0),STEEL),box((0,0,13.3),(5.2,8.2,1.0),K)]
        wh=[cyl((s*6,f,2.6),2.8,1.0,GREY,rot=(0,90,0)) for s in(-1,1) for f in(-5.4,5.4)]
        one(f"cart_{fc}",cart+wh,(64,48),(32,30),yaw=yw)
    # switch, button
    for nm,h in(("up",5),("down",2)):
        one(f"button_{nm}",[cyl((0,0,1.2),9,1.2,GREY),cyl((0,0,h),6.5,h*.5+.5,RED if nm=="up" else [0x0A,0x1A,0x2A])])
    # hazards
    for k in range(4):
        one(f"boulder_{k}",[ell((0,0,0),(10,10,9.6),[0x08,0x17,0x27,0x37],tex=lambda q,n,lv,k=k: np.where(np.abs(np.sin(q[...,2]*.5+k*1.57+np.sin(q[...,0]*.6))+np.sin(q[...,0]*.55))<.16,0x07,-1))],(48,48),(24,26))
    for k in range(2):
        one(f"flame_{k}",[cap((0,0,2),((-1)**k*1.5,0,13+2*k),5,[0x16,0x27,0x38],r2=1.0),cap((0,2.5,1),(0,2.5,8-k),3,[0x28,0x38,0x30],r2=.8)],(32,40),(16,28),line=False)
        add(f"fireball_{k}",render([ell((0,0,0),(4,4,3.8),[0x16,0x27,0x38,0x30]),cap((0,0,2),((-1)**k*2,0,6.5),2.2,[0x16,0x27,0x28],r2=.4)],(24,24),(12,14)),(12,14))
        add(f"iceball_{k}",render([ell((0,0,0),(4.2,4.2,4),[0x11,0x21,0x30,0x30])]+[cap((0,0,0),(np.cos(a+k*.5)*6,0,np.sin(a+k*.5)*6),1.2,[0x21,0x31,0x30],r2=.4) for a in np.arange(0,6.2,1.05)],(24,24),(12,12)),(12,12))
    one("jet",[cyl((0,0,1),6,1,GREY),cyl((0,0,2.4),3.6,.8,K)])
    add("spit",render([ell((0,0,0),(3.8,3.8,3.8),[0x05,0x15,0x25,0x30])],(20,20),(10,10)),(10,10))
    one("crusher",[box((0,0,11),(S-1.5,S-1.5,8),STEEL,tex=lambda q,n,lv:np.where((np.abs(np.abs(q[...,0])-6)<.8)&(np.abs(q[...,2])<5)|(np.abs(np.abs(q[...,1])-6)<.8)&(np.abs(q[...,2])<5),0x0F,-1),rd=.8)]+[cyl((x,y,1.6),.3,1.8,W,r2=2.6) for x in(-6,0,6) for y in(-6,0,6)]+[ell((s*3.4,S-.6,13),(2.2,1.2,1.7),[0x16,0x28,0x38]) for s in(-1,1)]+[ell((S-.6,s*3.4,13),(1.2,2.2,1.7),[0x16,0x28,0x38]) for s in(-1,1)],(48,64),(24,44),yaw=1,bands=(-.2,.6))
    one("tspike_up",[box((0,0,.5),(S-1,S-1,.6),GREY,inner=0) if False else box((0,0,.5),(S-1,S-1,.6),GREY)]+[cyl((x,y,6),2.4,5,W,r2=.2) for x in(-5,5) for y in(-5,5)],yaw=1)
    one("tspike_down",[box((0,0,.5),(S-1,S-1,.6),GREY)]+[cyl((x,y,1.2),1.8,.5,K) for x in(-5,5) for y in(-5,5)],yaw=1)
    # homing lantern / balloon
    one("lantern_0",[ell((0,0,0),(6.8,6.8,7.4),[0x15,0x25,0x35,0x30],tex=lambda q,n,lv:np.where((np.abs(np.arctan2(q[...,0],q[...,1])*2.4%1.5)<.22),0x05,-1)),cyl((0,0,7),3,.9,GOLD),cyl((0,0,-7),3,.9,GOLD),cap((0,0,-8),(0,0,-12),.7,GOLD)],(32,40),(16,20))
    one("fan",[cyl((0,0,1.6),9.4,1.6,GREY),torus((0,0,3.2),8.4,1.0,STEEL)]+[ell((np.cos(a)*4.4,np.sin(a)*4.4,3),(3.6,1.8,.7),[0x11,0x21,0x31],rot=(0,0,-np.degrees(a))) for a in(0,2.09,4.19)])
    one("sign",[cyl((0,0,6),1.3,6,WOOD),box((0,0,14),(9,1.3,5),WOOD,tex=lambda q,n,lv:np.where((np.abs(q[...,2]-1.8)<.6)&(np.abs(q[...,0])<6)|(np.abs(q[...,2]+1.6)<.6)&(np.abs(q[...,0])<4.4),0x0F,-1))])
    # scenery
    one("deco_tree",[cyl((0,0,8),3,8,WOOD,r2=2.2),ell((0,0,24),(12,12,9.5),[0x0B,0x0A,0x1A,0x2A]),ell((-6,4,19),(7,7,6),[0x0B,0x0A,0x1A]),ell((7,3,20),(7,7,6),[0x0B,0x0A,0x1A]),ell((0,-2,31),(8,8,7),[0x0A,0x1A,0x2A,0x29])]+[ell((x,y,z),1.7,RED) for x,y,z in((-5,9,21),(5,9,25),(0,11.4,20),(9,7,21))],(56,72),(28,54))
    one("deco_palm",[cap((0,0,0),(2,0,12),2.2,WOOD,r2=1.9),cap((2,0,12),(1,0,24),1.9,WOOD,r2=1.6)]+[cap((1,0,25),(1+np.cos(a)*13,np.sin(a)*13,20),2.4,[0x0A,0x1A,0x2A],r2=.8) for a in np.arange(.3,6.5,.9)]+[ell((3,3,22.5),2.2,WOOD)],(64,72),(32,54))
    one("deco_bush",[ell((-5,0,4),(6,6,5),[0x0B,0x0A,0x1A,0x2A]),ell((5,1,4),(6.4,6,5.4),[0x0B,0x0A,0x1A,0x2A]),ell((0,-1,7),(6,6,5.4),[0x0A,0x1A,0x2A,0x29])]+[ell((x,y,z),1.3,[0x25,0x35,0x30]) for x,y,z in((-4,6,5),(4,7,6),(0,5,9))])
    one("deco_crystal",[cap((0,0,2),(1,0,20),4,[0x02,0x12,0x21,0x30],r2=1.2),cap((-5,2,1),(-8,3,12),3,[0x04,0x14,0x24,0x30],r2=.9),cap((5,2,1),(8,2,10),2.8,[0x1C,0x2C,0x3C,0x30],r2=.8)])
    one("deco_barrel",[cyl((0,0,4),5.4,4,WOOD,r2=6.8),cyl((0,0,12),6.8,4,WOOD,r2=5.4),torus((0,0,3),5.9,.8,STEEL),torus((0,0,13),5.9,.8,STEEL)])
    one("deco_lamp",[cyl((0,0,1),4,1,GREY),cyl((0,0,14),1.2,13,GREY),ell((0,0,30),(4,4,4.4),[0x27,0x38,0x30]),cyl((0,0,34.5),4.4,1,GREY,r2=2)])
    one("deco_pine",[cyl((0,0,4),2.2,4,WOOD)]+[cyl((0,0,10+i*7),10-i*2.6,5,[0x0C,0x0A,0x1A],r2=1.5,tex=lambda q,n,lv:np.where((q[...,2]>1.2),0x30,-1)) for i in range(3)],(56,72),(28,54))
    one("deco_snowman",[ell((0,0,5),(7,7,6),[0x21,0x31,0x30]),ell((0,0,14),(5.2,5.2,5),[0x21,0x31,0x30]),cyl((0,0,20),4.6,.8,K),cyl((0,0,23),3,2.8,[0x05,0x15,0x25]),cap((0,5,14),(0,9,13.4),1,[0x17,0x27,0x37],r2=.3)]+[ell((s*1.9,4.6,15.4),.9,K) for s in(-1,1)])
    one("deco_statue",[box((0,0,3),(7,7,3),GREY),cyl((0,0,12),4.6,6,STEEL,r2=3.4),ell((0,0,22),(5.4,5.2,5),STEEL),cap((-3,0,25),(-5,-2,30),1.5,STEEL,r2=.5),cap((3,0,25),(5,-2,30),1.5,STEEL,r2=.5),ell((-2,4.6,23),(1.2,.8,1.5),K),ell((2,4.6,23),(1.2,.8,1.5),K)])
    one("deco_torch",[cyl((0,0,8),1.5,8,WOOD),cyl((0,0,17),2,1.6,STEEL,r2=4)])
    one("deco_banner",[cyl((0,0,18),1.1,18,STEEL),box((0,.6,28),(7,.7,1),GOLD),box((0,.9,19),(5.6,.7,8),RED,tex=lambda q,n,lv:np.where(np.hypot(q[...,0],q[...,2])<2.6,0x28,-1))],(48,72),(24,54))
    one("deco_mushroom",[cyl((0,0,4),2.6,4,[0x27,0x37,0x30]),ell((0,0,9),(8.4,8.4,5),[0x05,0x15,0x25,0x35],tex=lambda q,n,lv:np.where((np.hypot((q[...,0]+20)%7-3.5,(q[...,1]+20)%7-3.5)<1.5),0x30,-1))])
    one("deco_rock",[ell((-2,0,4),(8,7,6),STEEL if False else [0x08,0x17,0x27]),ell((6,3,2.5),(5,5,4),[0x08,0x17,0x27])])
    one("deco_pillar",[box((0,0,2),(7.5,7.5,2),STEEL),cyl((0,0,20),5,16,STEEL,tex=lambda q,n,lv:np.where((np.arctan2(q[...,0],q[...,1])*3.2%1)<.22,0x2D,-1)),box((0,0,37.5),(7,7,2),GOLD)],(48,80),(24,62))

def fx():
    for k,r in enumerate((3,5,6.5,7.5)):
        im=blank(20,20); y,x=np.mgrid[0:20,0:20]; d=np.hypot(x-9.5,y-9.5)
        im[(d<r)&(d>r-2.2-(k<1)*3)]=rgba([0x30,0x38,0x27,0x17][k]); 
        if k>1: im[((x+y)%2==0)]=0
        add(f"burst_{k}",im,(10,10))
    for k,r in enumerate((3.2,2.6,1.9,1.1)):
        im=blank(10,10); y,x=np.mgrid[0:10,0:10]; d=np.hypot(x-4.5,y-4.5); im[d<r]=rgba(0x30); im[(d<r)&(x+y>9.8)]=rgba(0x10); add(f"puff_{k}",im,(5,5))
    st=["...w...","...w...","..www..","wwwwwww","..www..","...w...","...w..."]
    add("spark_0",from_rows(st,{'w':0x30}),(3,3)); add("spark_1",from_rows(["..w..","..w..","wwwww","..w..","..w.."],{'w':0x38}),(2,2)); add("spark_2",from_rows([".w.","www",".w."],{'w':0x28}),(1,1))
    for k,c in enumerate((0x27,0x16,0x30,0x2A,0x21)): add(f"chip_{k}",from_rows([".cc.","cccc","cccc",".cc."],{'c':c}),(2,2))
    im=blank(24,24)   # reticle corner frame
    for k in range(6):
        for (x,y) in((k,0),(0,k),(23-k,0),(23,k),(k,23),(0,23-k),(23-k,23),(23,23-k)): im[y,x]=rgba(0x16)
        for (x,y) in((k+1,1),(1,k+1),(22-k,1),(22,k+1),(k+1,22),(1,22-k),(22-k,22),(22,22-k)): im[y,x]=rgba(0x38)
    add("reticle",im,(12,12))
    for w,h,n in((14,7,"shadow_m"),(10,5,"shadow_s"),(20,10,"shadow_l"),(38,19,"shadow_xl")):
        y,x=np.mgrid[0:h,0:w]; m=((x+.5-w/2)/(w/2))**2+((y+.5-h/2)/(h/2))**2<=1; im=blank(w,h); im[m]=BLACK; add(n,im,(w//2,h//2))
    def ring(c,w=20,h=10,dot=False):          # landing marks: a bright ring with a dark edge
        y,x=np.mgrid[0:h+2,0:w+2]; u=(x+.5-w/2-1)/(w/2); v=(y+.5-h/2-1)/(h/2); r=u*u+v*v; m=(r<=1)&(r>.5)
        if dot: m|=r<.06
        im=blank(w+2,h+2); im[m]=rgba(c); return outline(im)
    for n,c in(("mark_1",0x28),("mark_2",0x2A),("mark_bad",0x16)): add(n,ring(c),(11,6))
    add("mark_land",ring(0x38,16,8,True),(9,5))
    add("star_3",from_rows(["....y....","....y....","...yyy...","yyyywyyyy",".yywwwyy.","..yywyy..","..yyyyy..",".yyy.yyy.",".y.....y."],{'y':0x28,'w':0x38}),(4,5))
    bb=from_rows([".wwwwwwwww.","wwwwwwwwwww","wwwwoowwwww","wwwwoowwwww","wwwwoowwwww","wwwwwwwwwww","wwwwoowwwww",".wwwwwwwww.","...ww......","..w........"],{'w':0x30,'o':0x16}); add("alert",outline(np.pad(bb,((1,1),(1,1),(0,0)))),(7,12))
    q=from_rows([".wwww.","ww..ww","....ww","...ww.","..ww..","......","..ww.."],{'w':0x28}); add("confused",outline(np.pad(q,((1,1),(1,1),(0,0)))),(4,9))
    add("dizzy",from_rows([".y.","yyy",".y."],{'y':0x28}),(1,1))
    add("bubble",from_rows([".www.","w...w","w.w.w","w...w",".www."],{'w':0x31}),(2,2))
    add("ring",from_rows(["..wwwww..",".w.....w.","w.......w",".w.....w.","..wwwww.."],{'w':0x31}),(4,2))

# ================================================================== ANGELS AND DEMONS  (units of the tactical battles)
def folk():
    """Built like the heroes: head, blink, body, foot, hand, and optionally wings, a tail and gear. See HeroPose."""
    skin=[0x17,0x27,0x37]; pale=[0x27,0x37,0x30]; feather=[0x32,0x30,0x30]; halo=[0x28,0x38,0x30]
    def person(who,head,body,foot,hand,wing=None,big=1.0,tail=None,gear=None,shield=None):
        p=f"{who}_default_"
        turn(p+"head",head(False)); turn(p+"blink",head(True)); turn(p+"body",body)
        turn(p+"foot",[ell((0,1.0,0),(2.3,3.3,1.9),foot)])
        add(p+"hand",render([ell((0,0,0),(2.5,2.5,2.5),hand)],(16,16),(8,8),vs=.9),(8,8))
        if wing:
            for flap,a in((0,30),(1,-18)):
                for sd,s in(("l",-1),("r",1)):
                    turn(p+f"wing{sd}{flap}",[ell((s*3.8*big,-.8,.6),(4.2*big,1.2,2.7*big),wing,rot=(0,s*a,0)),ell((s*7.0*big,-1.2,1.6*(1 if flap==0 else -1)),(3.2*big,1.0,1.9*big),wing,rot=(0,s*a,0)),
                                              ell((s*4.6*big,-1.2,-1.8*big),(2.6*big,.9,1.6*big),wing,rot=(0,s*a*.6,0))])
        if tail:
            for k,(r,c) in enumerate(((2.0,tail[0]),(1.6,tail[0]))): add(p+f"tail{k}",render([ell((0,0,0),r,c)],(16,16),(8,8),vs=.9),(8,8))
            add(p+"tail2",render([cyl((0,0,0),2.8,2.4,tail[1],r2=.3)],(16,16),(8,8),vs=.9),(8,8))
        if gear: turn(p+"gear",gear,(56,56),(28,32))
        if shield: turn(p+"shield",shield)
    ring=lambda z,r=4.6: torus((0,-1,z),r,.8,halo)
    # Guardian Angel: open steel helmet, round shield, spear
    person("guardian",
        lambda b:[ell((0,0,-.4),(5.4,5.2,5.2),pale),ell((0,-1.2,1.8),(6.2,5.7,5.0),STEEL),box((0,4.2,3.4),(4.6,1.2,1.0),GOLD),cap((0,-1,6),(0,-4,7.4),1.4,[0x11,0x21,0x31],r2=1.0),ring(10.6)]+eyes(2.3,4.3,-.2,1.6,2.3,iris=[0x02]*3,closed=b),
        [cyl((0,0,-1),4.6,3.6,[0x32,0x30,0x30],r2=3.0),ell((0,0,2.4),(3.6,3.0,2.5),STEEL),torus((0,0,-.4),3.8,.7,[0x02,0x12,0x21])],[0x2D,0x10,0x30],pale,wing=feather,
        gear=[cyl((0,0,2),.7,11,WOOD),cyl((0,0,15.5),1.9,3.2,STEEL,r2=.2),cyl((0,0,12),1.6,.8,GOLD)],
        shield=[cyl((0,1.4,0),4.8,1.0,[0x02,0x12,0x21,0x31],rot=(-90,0,0)),cyl((0,2.4,0),2.0,.6,GOLD,rot=(-90,0,0))])
    # Archangel: gold crown and armour, violet cape, great wings, sword
    person("archangel",
        lambda b:[ell((0,0,-.4),(5.4,5.2,5.2),skin),ell((0,-1.7,1.0),(6.4,5.4,5.8),[0x18,0x28,0x38]),ell((0,-3.2,-3.2),(5.4,3.0,4.0),[0x18,0x28,0x38]),torus((0,-.4,3.6),5.4,1.1,GOLD,rot=(10,0,0)),
                  cap((0,4.6,4.4),(0,4.8,8.4),1.3,GOLD,r2=.4),cap((3.6,3.2,4.4),(4.4,3.4,7.4),1.1,GOLD,r2=.4),cap((-3.6,3.2,4.4),(-4.4,3.4,7.4),1.1,GOLD,r2=.4),ell((0,5.4,3.8),(1.2,.9,1.3),RED[:3]),ring(12.0,5.6)]+eyes(2.3,4.4,-.2,1.6,2.3,iris=[0x04]*3,closed=b),
        [cyl((0,0,-1),5.0,3.8,[0x04,0x13,0x23],r2=3.0),ell((0,.4,2.2),(4.2,3.4,2.8),GOLD),box((0,-3.0,-1),(4.0,.8,5.0),[0x04,0x14,0x24]),ell((0,3.4,2.4),(1.2,.8,1.2),RED[:3])],GOLD[:3],GOLD[:3],wing=feather,big=1.5,
        gear=[cyl((0,0,9),1.5,7.5,[0x21,0x31,0x30],r2=.4),box((0,0,1.8),(3.8,1.0,.9),GOLD),cyl((0,0,-1),.9,2.0,[0x04,0x14,0x24])])
    # Cherub: mostly a curly head, carries a heart on a stick
    curls=[ell((np.cos(a)*4.8,np.sin(a)*3.9-1.4,z),(2.6,2.6,2.5),[0x17,0x28,0x38]) for z,n,o in((3.6,7,0),(.4,7,.4)) for a in np.arange(o,6.2+o,6.283/n) if not(np.sin(a)>.55 and z<2)]
    person("cherub",
        lambda b:[ell((0,0,-.4),(5.9,5.6,5.6),skin),ell((0,-1,4.6),(4.6,4.2,2.6),[0x17,0x28,0x38])]+curls+[ell((s*3.7,4.0,-2.6),(1.2,.7,.9),[0x25,0x35,0x35]) for s in(-1,1)]+[ring(11.0,4.2)]+eyes(2.4,4.8,-.4,1.7,2.4,iris=[0x02]*3,closed=b),
        [ell((0,0,0),(3.6,3.3,3.6),skin),torus((0,0,-1.4),3.0,1.5,[0x32,0x30,0x30])],skin,skin,wing=feather,big=.85,
        gear=[cyl((0,0,2),.6,6.0,GOLD),ell((-1.7,0,10.4),(2.2,1.4,2.2),[0x15,0x25,0x35]),ell((1.7,0,10.4),(2.2,1.4,2.2),[0x15,0x25,0x35]),cyl((0,0,8.0),.5,2.2,[0x15,0x25,0x35],r2=3.2)])
    # Wrath Demon: red, horned, always furious, spiked club
    red=[0x07,0x05,0x16,0x26]
    person("wrath",
        lambda b:[ell((0,0,0),(6.4,6.0,5.6),red),ell((0,3.6,-2.6),(4.6,3.2,2.4),red)]+[cap((s*3.6,-.4,4.0),(s*7.0,.2,7.4),2.0,[0x2D,0x10,0x30],r2=1.2) for s in(-1,1)]+[cap((s*7.0,.2,7.4),(s*6.2,.6,11.0),1.2,[0x2D,0x10,0x30],r2=.2) for s in(-1,1)]
                 +eyes(2.6,4.8,.4,1.8,2.0,iris=[0x0F]*3,closed=b)+[box((s*2.9,5.4,2.7),(2.5,1.0,.9),[0x0F,0x07,0x07],rot=(0,s*24,0)) for s in(-1,1)]+[cyl((s*2.4,6.0,-3.0),.8,1.3,W,r2=.1) for s in(-1,1)]
                 +[cap((0,-1,4),(0,-3,9.6),2.4,[0x16,0x27,0x38],r2=.4),cap((1.6,-2,4),(2.8,-4.4,8),1.8,[0x16,0x27,0x28],r2=.3),cap((-1.6,-2,4),(-2.8,-4.4,8),1.8,[0x16,0x27,0x28],r2=.3)],
        [ell((0,0,0),(5.0,4.2,4.6),red),ell((0,1.9,-.4),(3.3,2.7,3.4),[0x16,0x26,0x36]),torus((0,0,-2.4),4.0,1.2,[0x0F,0x08,0x18])],[0x0F,0x07,0x05],red,tail=(red,[0x0F,0x07,0x05]),
        gear=[cap((0,0,-2),(0,0,5),1.0,WOOD,r2=1.6),ell((0,0,9),(3.6,3.6,5.0),[0x07,0x08,0x18])]+[cap((np.cos(a)*2.8,np.sin(a)*2.8,z),(np.cos(a)*5.4,np.sin(a)*5.4,z+.8),1.0,W,r2=.2) for z,o in((7.2,0),(10.8,.8)) for a in np.arange(o,6.2+o,1.57)])
    # Sloth Demon: heavy lids, nightcap, carries its pillow
    lav=[0x01,0x13,0x22,0x32]
    person("sloth",
        lambda b:[ell((0,0,-.4),(6.8,6.2,5.6),lav),ell((0,4.4,-2.6),(3.8,2.6,2.0),[0x23,0x33,0x30]),cap((-1.4,6.7,-3.2),(1.4,6.7,-3.2),.5,K)]+[cap((s*5.2,0,2.6),(s*8.2,-.4,3.6),1.7,[0x2D,0x10,0x30],r2=.4) for s in(-1,1)]
                 +[cyl((0,-.6,5.0),5.6,1.2,W),cap((0,-1,6),(2.6,-3,11),4.4,[0x02,0x12,0x21],r2=2.2),cap((2.6,-3,11),(7.4,-3,8.6),2.2,[0x02,0x12,0x21],r2=1.2),ell((8.4,-3,7.2),1.9,W)]
                 +(eyes(2.6,4.9,.4,closed=True) if b else eyes(2.6,4.9,-.2,1.9,1.9)+[ell((s*2.6,5.1,1.3),(2.5,1.7,1.6),lav) for s in(-1,1)]),
        [ell((0,0,-.4),(5.8,5.0,4.8),lav),ell((0,2.3,-.6),(3.9,3.0,3.5),[0x23,0x33,0x30])],[0x0F,0x01,0x13],lav,tail=(lav,[0x0F,0x01,0x13]),
        gear=[box((0,2,2),(5.6,1.8,3.8),[0x31,0x30,0x30],rd=1.6)]+[ell((x,2,z),(1.2,1.2,1.2),[0x21,0x31,0x30]) for x in(-5.4,5.4) for z in(-1.6,5.6)])

# ================================================================== STORY  (Lien, her captors, and small helpers)
def story():
    for k,r in enumerate((4.2,4.7,5.1,4.7)):          # Lien in the levels: a ball of light with her two fins
        im=render([ell((0,0,0),(r,r,r),[0x21,0x31,0x30]),ell((-1.0,3,1.4),(r*.55,1.4,r*.5),W),cap((-r*.7,0,2.2),(-r-2.6,0,5.4-k*.6),1.6,[0x11,0x21,0x3C],r2=.3),cap((r*.7,0,2.2),(r+2.6,0,5.4-k*.6),1.6,[0x11,0x21,0x3C],r2=.3)],(28,28),(14,14))
        add(f"lien_{k}",im,(14,14))
    wat=[0x02,0x11,0x21,0x31]
    def lien(b):                                      # her serpent face, for the dialogue boxes
        return [ell((0,0,0),(6.4,6.2,5.8),wat),ell((0,5.2,-2.4),(3.8,3.4,2.3),wat),ell((0,5.8,-3.2),(3.2,3.0,1.4),[0x31,0x30,0x30])]+[ell((s*1.3,8.2,-1.6),(.6,.6,.6),K) for s in(-1,1)]+eyes(2.7,4.7,1.2,2.2,3.1,iris=[0x04]*3,closed=b)\
            +[cap((s*5.0,-.6,1.6),(s*9.4,-2.4,5.4),2.4,[0x1C,0x2C,0x3C],r2=.5) for s in(-1,1)]+[cap((s*2.6,-1,4.8),(s*3.8,-3.4,9.8),1.5,W,r2=.4) for s in(-1,1)]+[ell((0,-1.6,6.0),(1.6,4.4,2.8),[0x1C,0x2C,0x3C]),ell((0,4.6,4.4),(1.3,1.0,1.5),GOLD[:3])]
    turn("lien_head",lien(False)); turn("lien_blink",lien(True))
    ash=[0x0A,0x1A,0x29]; blu=[0x01,0x12,0x22]
    gaunt=lambda b:[ell((0,0,0),(4.4,4.6,6.6),ash),cap((0,4,-.6),(0,8.6,-2.2),1.4,ash,r2=.8),cyl((0,-1.0,6.6),6.4,.7,[0x0F,0x2D,0x00]),cyl((0,-1.2,10.2),3.9,3.4,[0x0F,0x2D,0x00],r2=3.5),torus((0,-1.2,7.8),4.0,.8,RED[:3])]+[cap((s*3.8,-.6,1.6),(s*8.6,-1.4,3.4),1.5,ash,r2=.3) for s in(-1,1)]+eyes(2.0,4.0,1.6,1.8,2.2,iris=[0x16]*3,closed=b)
    grap=lambda b:[ell((0,0,-.6),(7.6,6.8,6.0),blu),ell((0,4.2,-3.0),(5.6,3.4,2.8),[0x12,0x22,0x32])]+[cyl((s*3.0,7.0,-1.6),1.0,1.6,W,r2=.2) for s in(-1,1)]+[cap((s*4.4,0,4),(s*7.4,.4,8.4),1.9,[0x2D,0x10,0x30],r2=.4) for s in(-1,1)]+[ell((0,-1,4.4),(6.4,5.6,2.6),[0x07,0x16,0x26]),cap((0,-4,4),(3,-8,1),1.6,[0x07,0x16,0x26],r2=.6)]+eyes(3.0,5.2,1.0,1.8,2.0,iris=[0x16]*3,closed=b)
    for n,f in(("gaunt",gaunt),("grapple",grap)): turn(n+"_head",f(False)); turn(n+"_blink",f(True))
    bars=[cyl((np.cos(a)*9,np.sin(a)*9,13),.6,11,STEEL) for a in np.arange(.2,6.4,1.257)]
    one("cage",[cyl((0,0,1.4),10.4,1.4,GREY),cyl((0,0,25),10.4,1.4,GREY,r2=8),torus((0,0,29),2.4,.8,GOLD,rot=(90,0,0))]+bars,(48,64),(24,48),inner=0)
    one("cage_open",[cyl((0,0,1.4),10.4,1.4,GREY)]+[cyl((np.cos(a)*9,np.sin(a)*9,4.5),.9,2.5,STEEL) for a in np.arange(.2,6.4,.785)],(48,64),(24,48))
    # a frozen enemy sits inside one of these: mostly outline and glints, so that it can be seen
    for nm,h in(("ice_shell",16),("ice_shell_tall",23)):
        w=8.6; im=render([box((0,0,h/2),(w,w,h/2),[0x21,0x31,0x31],tex=lambda q,n,lv:np.where(np.abs(((q[...,0]+q[...,1]+q[...,2]+40)%11)-2)<.9,0x30,-1))],(48,64),(24,48),yaw=1,vs=1.0,bands=(-.2,.6),inner=0)
        lum=im[...,:3].sum(-1); y,x=np.mgrid[0:64,0:48]; glass=(lum>60)&(lum<745); im[glass&((x+2*y)%4!=0)]=0
        add(nm,im,(24,48))
    for k,c in enumerate((0x30,0x28,0x16,0x38)):      # co-op band: slack, tight, stretched, wound up
        add(f"band_{k}",outline(np.pad(from_rows(["ccc","ccc","ccc"],{'c':c}),((1,1),(1,1),(0,0)))),(2,2)); add(f"band_s{k}",outline(np.pad(from_rows(["cc","cc"],{'c':c}),((1,1),(1,1),(0,0)))),(2,2))
    y,x=np.mgrid[0:16,0:32]; d=np.abs(x-15.5)/16+np.abs(y-7.5)/8
    for n,c in(("cell_mark",0x31),("cell_bad",0x16)):
        im=blank(32,16); im[(d<=.97)&(d>.80)]=rgba(c)
        if n=="cell_bad": im[(d<=.55)&((x//2+y)%3==0)]=rgba(c)
        add(n,im,(16,8))
    add("zzz",outline(np.pad(from_rows(["www...","..w...",".w....","www.ww","....w.","...ww."],{'w':0x31}),((1,1),(1,1),(0,0)))),(4,8))

# ================================================================== DRAGONS  (Anigi's army in the tactical battles)
def dragons():
    """Four kinds, modelled on the species in references/AoH Sprites/Enemy/Dragons: fire on Seraph, ice on Wyvern,
    stone on Hydrone, wind on Yacuwawa. Put together by DragonPose."""
    horn=[0x2D,0x10,0x30]
    def bead(n,r,ramp): add(n,render([ell((0,0,0),r,ramp)],(20,20),(10,10),vs=.9),(10,10))
    def heads(p,head): turn(p+"head",head(False),(48,48),(24,28)); turn(p+"blink",head(True),(48,48),(24,28))
    def slit(r,f,u,c,closed): return eyes(r,f,u,1.7,2.2,iris=c,closed=closed)
    # Fire: cream scales, crimson feathered wings, a burning tail
    cream=[0x17,0x36,0x37,0x30]; wine=[0x07,0x05,0x06]; p="drake_fire_"
    heads(p,lambda b:[ell((0,0,0),(4.8,5.4,4.6),cream),cap((0,3,-1.2),(0,8.6,-2.6),3.0,cream,r2=2.0),ell((0,8.4,-3.8),(2.0,2.6,.9),[0x07,0x16,0x26])]+[ell((s*1.1,10.4,-1.9),(.5,.5,.5),K) for s in(-1,1)]
        +[cap((s*2.8,-1.4,3.2),(s*4.6,-6.4,8.0),1.7,wine,r2=.4) for s in(-1,1)]+[cap((s*4.0,-1.0,.4),(s*7.6,-4.6,2.6),1.6,cream,r2=.4) for s in(-1,1)]+[cap((0,-1-2.6*k,4.4-k*1.4),(0,-3.4-2.6*k,7.2-k*1.8),1.5,[0x16,0x27,0x28],r2=.4) for k in range(2)]+slit(2.5,3.9,1.5,[0x16]*3,b))
    turn(p+"body",[ell((0,0,0),(5.2,5.0,5.8),cream),ell((0,2.6,-.4),(3.6,3.4,4.6),[0x27,0x38,0x30])])
    bead(p+"neck",2.9,cream); turn(p+"foot",[ell((0,1,0),(2.6,3.8,2.0),cream)]+[ell((x,4.4,-.8),(.8,1.0,.8),K) for x in(-1.4,0,1.4)])
    for k,r in enumerate((2.9,2.4,1.9)): bead(p+f"tail{k}",r,cream)
    for k,h in enumerate((9,7)): add(p+f"tip{k}",render([cap((0,0,-1),(0,0,h),3.2,[0x16,0x16,0x27],r2=.3),cap((0,1.6,-1),(0,1.6,h*.55),1.9,[0x27,0x28,0x38],r2=.3)],(20,28),(10,18),vs=.9),(10,18))
    for flap,a in((0,34),(1,-14)):
        for sd,s in(("l",-1),("r",1)):
            turn(p+f"wing{sd}{flap}",[cap((0,0,0),(s*8.4,-4.6,6 if flap==0 else -1),1.7,wine,r2=1.0)]+[ell((s*(3.4+2.8*k),-1.8-1.7*k,(-1.6+2.0*k if flap==0 else -3.0-.6*k)),(2.4,1.7,4.6-.5*k),[0x05,0x06,0x16] if k%2 else wine,rot=(0,s*(a*.55+8*k),0)) for k in range(4)],(56,56),(28,32))
    # Ice: a slim wyvern whose wings are its arms, crowned with icicles
    ice=[0x01,0x11,0x21,0x31]; shard=[0x21,0x3C,0x30]; p="drake_ice_"
    heads(p,lambda b:[ell((0,0,0),(4.4,5.0,4.2),ice),cap((0,3,-.8),(0,9.8,-2.8),2.7,ice,r2=1.3),ell((0,6.8,-3.2),(1.9,3.6,.9),[0x31,0x30,0x30])]+[cap((s*(1.2+1.5*k),-1.2-k,3.0-k*.6),(s*(1.8+2.6*k),-5.4-k*.6,9.6-k*2.2),1.4,shard,r2=.2) for s in(-1,1) for k in range(3)]+slit(2.4,3.6,1.2,[0x04]*3,b))
    turn(p+"body",[ell((0,0,0),(4.4,4.6,6.0),ice),ell((0,2.2,-.2),(3.0,3.0,4.8),[0x31,0x30,0x30])])
    bead(p+"neck",2.4,ice); turn(p+"foot",[ell((0,1,0),(2.2,3.6,1.8),ice)]+[ell((x,4.2,-.7),(.7,1.1,.7),W) for x in(-1.2,0,1.2)])
    for k,r in enumerate((2.4,1.9,1.5)): bead(p+f"tail{k}",r,ice)
    add(p+"tip0",render([cyl((0,0,0),2.7,3.2,shard,r2=.2),cyl((0,0,-3.2),2.7,1.2,shard,r2=2.7)],(20,20),(10,12),vs=.9),(10,12))
    for flap,(ex,ez,tx,tz) in enumerate(((8,8,15,3),(8,3,14,-6))):
        for sd,s in(("l",-1),("r",1)):
            turn(p+f"wing{sd}{flap}",[cap((0,0,0),(s*ex*.9,-2,ez),1.5,ice,r2=1.2),cap((s*ex*.9,-2,ez),(s*tx*.86,-8,tz),1.2,ice,r2=.5),cap((s*ex*.9,-2,ez),(s*ex,-1.4,ez+3.4),.9,W,r2=.2)]
                 +[ell((s*(ex*.5+(tx*.8-ex*.5)*f),-2.0-5.4*f,ez*.55+(tz-ez*.55)*f-2.4),(2.6,2.0,4.2-f*1.6),[0x12,0x22,0x32],rot=(0,s*(24-40*f),0)) for f in(0,.4,.8)],(64,64),(32,36))
    # Stone: a boulder on four stout legs, with crystals growing out of the shell
    rock=[0x0F,0x2D,0x00,0x10]; hide=[0x08,0x18,0x28,0x38]; p="drake_stone_"
    heads(p,lambda b:[ell((0,0,0),(4.8,5.0,4.4),hide),cap((0,2.6,-1.0),(0,6.0,-1.6),3.6,hide,r2=3.0),cap((-2.2,8.0,-3.0),(2.2,8.0,-3.0),.5,K),ell((0,-1.4,2.6),(4.6,4.4,2.6),rock),cap((0,5.4,.8),(0,8.0,4.8),1.7,horn,r2=.4)]+slit(2.9,3.8,1.0,[0x07]*3,b)+[box((s*2.9,4.4,3.0),(2.2,1.2,.9),rock,rot=(0,s*14,0)) for s in(-1,1)])
    def slabs(q,n,lv):
        a=np.arctan2(q[...,0],q[...,1])*3.0; z=q[...,2]; row=np.floor(z/3.6); crack=(np.abs(z/3.6-np.round(z/3.6))<.13)|(np.abs(((a+row*1.1+30)%2.1)-1.05)<.12); return np.where(crack,0x0F,-1)
    turn(p+"body",[ell((0,-.6,2.0),(9.6,10.4,8.6),rock,tex=slabs),cyl((0,-.6,-2.4),9.8,1.5,hide)]+[cyl((x,y,9.4+h*.4),1.9,h,[0x13,0x23,0x33],r2=.2,rot=(rx,ry,0)) for x,y,h,rx,ry in((0,-1,3.8,0,0),(-4.4,-3.4,2.8,-18,-24),(4.2,-4.2,3.0,-18,24))],(56,56),(28,34))
    turn(p+"foot",[cyl((0,0,.6),3.0,2.6,hide,r2=2.6)]+[ell((x,2.6,-1.4),(.9,1.0,.9),W) for x in(-1.6,0,1.6)])
    for k,r in enumerate((2.6,2.0)): bead(p+f"tail{k}",r,hide)
    # Wind: a feathered serpent that never touches the ground
    jade=[0x0A,0x1A,0x2A,0x39]; plume=[0x18,0x28,0x38]; p="drake_wind_"
    heads(p,lambda b:[ell((0,0,0),(4.6,5.2,4.4),jade),cap((0,3,-1.0),(0,8.4,-2.0),3.0,jade,r2=2.2),ell((0,7.4,-3.2),(2.4,3.2,1.1),[0x28,0x38,0x30])]+[ell((s*1.2,10.2,-1.2),(.5,.5,.5),K) for s in(-1,1)]
        +[ell((0,-1.6-1.9*k,5.6-1.7*k),(1.3,1.7,4.0-.5*k),[0x16,0x27,0x28] if k%2 else plume,rot=(38+14*k,0,0)) for k in range(4)]+[ell((s*5.0,-1.8,.6+1.4*k),(3.2,1.0,1.4),plume if k else [0x1A,0x2A,0x39],rot=(0,-s*(16+24*k),0)) for s in(-1,1) for k in range(3)]+slit(2.5,3.8,1.4,[0x0F]*3,b))
    for k,r in enumerate((3.9,3.7,3.4,3.0,2.5,1.9)): turn(p+f"coil{k}",[ell((0,0,0),(r,r,r),jade),ell((0,1.4,-.3),(r*.68,r*.8,r*.8),[0x28,0x38,0x30])],(20,20),(10,10))
    turn(p+"tip0",[ell((s*1.6,-1.6,0),(1.3,3.6,.9),plume,rot=(0,0,s*24)) for s in(-1,1)]+[ell((0,-2.4,0),(1.2,4.0,.9),[0x16,0x27,0x28])],(24,24),(12,12))
    for flap,a in((0,30),(1,-20)):
        for sd,s in(("l",-1),("r",1)):
            turn(p+f"wing{sd}{flap}",[ell((s*(2.6+2.5*k),-1.0-.5*k,(1.5*k if flap==0 else -1.2*k)-.6),(2.3,.9,3.6-.5*k),[[0x1A,0x2A,0x39],plume,[0x16,0x27,0x28]][k%3],rot=(0,s*a,0)) for k in range(4)],(56,56),(28,32))

# ================================================================== FINALE  (Lord Tempura) AND THE BOLTED CRATE
def finale():
    """A demon lord with the head of a prawn: it hangs face down, so the tail fan stands up like a crown."""
    shell=[0x07,0x16,0x26,0x35]; batter=[0x18,0x28,0x38,0x30]; robe=[0x0F,0x04,0x13]
    band=lambda q,n,lv:np.where(np.abs((q[...,2]+20)%4.4-.5)<.55,0x07,-1)
    def head(b):
        return [ell((0,0,0),(6.0,6.0,6.6),shell,tex=band),ell((0,-1.0,7.0),(5.2,5.2,4.6),shell,tex=band),ell((0,-1.8,12.0),(3.9,3.8,4.0),shell,tex=band)]\
            +[ell((s*(1.2+2.9*k),-2.2,17.4-1.1*k),(1.9,1.0,4.6),[0x16,0x26,0x28],rot=(0,s*(9+25*k),0)) for s in(-1,1) for k in range(2)]\
            +[cap((0,4.6,-2.8),(0,6.4,-9.6),2.8,shell,r2=.7)]+[cap((s*1.8,5.0,-3.6),(s*6.8,8.0,-10.8),.75,[0x16,0x27,0x28],r2=.35) for s in(-1,1)]+[cap((s*3.0,4.2,-1.4),(s*10.4,6.4,-5.0),.7,[0x16,0x27,0x28],r2=.3) for s in(-1,1)]\
            +eyes(3.1,5.2,.8,2.6,3.0,iris=[0x04]*3,closed=b)+[box((s*3.2,5.6,4.6),(2.9,1.2,.9),[0x0F,0x07,0x07],rot=(0,s*22,0)) for s in(-1,1)]
    turn("tempura_head",head(False),(56,64),(28,38)); turn("tempura_blink",head(True),(56,64),(28,38))
    crumb=lambda q,n,lv:np.where((np.sin(q[...,0]*2.1)*np.sin(q[...,1]*2.3+q[...,2]*1.9))>.62,0x17,-1)
    for n,b in(("tempura_face",False),("tempura_wink",True)):          # for the dialogue boxes: without the tall crown
        im=render(head(b),(56,64),(28,38),yaw=1,vs=.9); im[:32]=0; add(n+"_1",im,(28,38))
    turn("tempura_body",[cyl((0,0,-4),11.0,11.0,robe,r2=6.6),cyl((0,1.4,-4),7.2,10.8,[0x05,0x15,0x25],r2=4.4),torus((0,0,-.4),7.4,1.5,GOLD),ell((0,6.4,-.4),(2.4,1.8,2.6),[0x11,0x21,0x31])]
        +[ell((s*8.2,-.4,6.6),(5.0,5.0,3.8),batter,tex=crumb) for s in(-1,1)]+[cap((s*9.4,-.6,8.6),(s*13.0,-1.4,13.6),1.7,[0x2D,0x10,0x30],r2=.3) for s in(-1,1)]+[ell((0,-3.4,7.4),(6.4,3.4,3.4),batter,tex=crumb)],(64,64),(32,38))
    turn("tempura_claw",[ell((0,0,0),(3.4,3.4,3.4),shell),cap((-1.4,2,.8),(-2.4,8.0,2.6),2.1,shell,r2=.7),cap((1.4,2,-.8),(2.2,7.0,-1.6),1.6,shell,r2=.5)],(32,32),(16,18))
    S=9.8
    def bolts(q,n,lv):
        o=np.full(q.shape[:-1],-1); u=np.where(np.abs(q[...,0])>9.2,q[...,1],q[...,0]); z=q[...,2]-8
        o[(np.abs(np.abs(u)-7.3)<1.0)&(np.abs(np.abs(z)-5.6)<1.0)]=0x38; o[(np.abs(u-z)<.8)|(np.abs(u+z)<.8)]=0x07; return o
    one("block_bolted",[box((0,0,7.6),(S,S,7.4),[0x08,0x17,0x27],tex=bolts)]+[box((0,0,z),(S+.7,S+.7,1.3),STEEL) for z in(1.4,14.7)]+[box((0,0,16),(S-2.4,S-2.4,.6),[0x08,0x17,0x27])]+[ell((0,S,8),(2.8,1.0,2.8),[0x05,0x15,0x25]),ell((S,0,8),(1.0,2.8,2.8),[0x05,0x15,0x25])],(48,64),(24,44),yaw=1,bands=(-.2,.6),inner=0)

# ================================================================== FLIGHT  (the Lien levels)
def flight():
    """Lien's dragon body, her false friend, and Tempura's flying demons. Happyday and Buzzlebub follow references/concept-art/Demons."""
    teal=[0x0C,0x1C,0x2C,0x3C]; light=[0x31,0x30,0x30]; blue=[0x02,0x11,0x21,0x31]
    for k,r in enumerate((4.9,5.3,5.0,4.5,3.8,3.0)):                 # a string of these follows her head
        turn(f"lien_coil{k}",[ell((0,0,0),(r,r+.8,r),teal),ell((0,.6,-r*.45),(r*.72,r*.9,r*.7),light),cap((0,-.4,r*.7),(0,-3.0,r+3.4-.3*k),1.7-.15*k,blue,r2=.3)],(32,32),(16,18))
    turn("lien_leg",[cap((0,0,1),(0,1.4,-2.4),1.7,teal,r2=1.3),ell((0,2.6,-2.8),(1.7,2.2,1.1),light)],(20,20),(10,10))
    turn("lien_tip",[ell((s*1.9,-2.6,.4),(1.5,4.4,1.0),teal,rot=(0,0,s*26)) for s in(-1,1)]+[ell((0,-3.6,.4),(1.4,5.2,1.1),light),ell((0,1,0),(2.0,2.4,2.0),teal)],(28,28),(14,14))
    # Happyday, a grinning blimp, with a basket for two
    hide=[0x07,0x17,0x27,0x37]; dark=[0x0F,0x08,0x07]
    def seams(q,n,lv):
        a=(np.arctan2(q[...,0],q[...,2])+6.283)%1.257; o=np.full(q.shape[:-1],-1); mid=q[...,1]<14
        o[(a<.628)&mid&(lv>=1)]=0x17; o[(np.abs(a-.628)<.05)&mid]=0x08; o[(np.minimum(a,1.257-a)<.05)&mid]=0x08; return o
    def blimp(g,flying):                                               # g: scale. The small one is what player two steers
        v=lambda *p:tuple(c*g for c in p)
        up=lambda x,y,z:v(x,y,z-(16 if flying else 0))                 # its basket hangs closer
        tex=lambda q,n,lv:seams(q/g,n,lv)
        out=[ell(up(0,0,52),v(17,23,15),hide,tex=tex)]
        out+=[ell(up(s*7.2,17.8,56.5),v(5.4,3.4,6.4),W) for s in(-1,1)]+[ell(up(s*6.4,20.8,55.4),v(3.0,1.5,4.0),K) for s in(-1,1)]+[box(up(s*7.6,17.6,65.4),v(3.8,1.4,1.0),dark,rot=(0,s*12,0)) for s in(-1,1)]
        out+=[ell(up(0,19.4,46.6),v(9.6,3.4,4.2),K)]+[box(up(x,21.4-abs(x)*.14,46.9),v(1.5,1.2,2.8-abs(x)*.12),W) for x in(-7,-3.6,3.6,7)]+[box(up(0,21.6,45.4),v(1.5,1.2,1.2),W)]
        out+=[ell(up(0,-23,52+a),v(1.5,6,6),dark) for a in(9,-9)]+[ell(up(s*9,-22,52),v(6,6,1.5),dark) for s in(-1,1)]
        out+=[cap(v(x,y,14),up(x*1.3,y*1.4,40),.6,WOOD) for x in(-7,7) for y in(-9,9)]
        return out+[box(v(0,0,8),v(8,11,5.4),WOOD,rd=1,tex=lambda q,n,lv:np.where((np.abs((q[...,2]/g+20)%3.6)<.7),0x07,-1)),box(v(0,0,13.6),v(8.8,11.8,1.0),[0x07,0x17,0x27]),box(v(0,0,14.4),v(6.8,9.8,.8),K)]
    for d in range(8):
        im=render(blimp(1.0,False),(104,112),(52,96),yaw=d,vs=1.0)
        add(f"happyday_{d}",im,(52,96))
        if d in(1,7): add("happyday_"+("e" if d==1 else "s"),im,(52,96))          # the names the story scenes use
        add(f"happyday_fly_{d}",render(blimp(.62,True),(72,72),(36,54),yaw=d,vs=1.0),(36,38))
    # Buzzlebub, Tempura's spy: a fat fly with a trumpet for a tongue
    olive=[0x0F,0x08,0x18,0x28]; moss=[0x0F,0x0A,0x08]
    def facet(q,n,lv): return np.where((np.sin(q[...,0]*3.1)*np.sin(q[...,2]*3.1))>.55,0x16,np.where((np.sin(q[...,0]*3.1+1.6)*np.sin(q[...,2]*3.1+1.6))>.7,0x12,-1))
    for nm,o in(("",0),("_open",2.2)):
        turn("bub"+nm,[ell((0,2,2),(12.5,11.0,11.0),olive),ell((0,-15,1),(11.0,14.0,10.0),moss,tex=lambda q,n,lv:np.where((np.abs((q[...,1]+40)%6.2)<1.2)&(lv>0),0x08,-1)),cap((0,-28,0),(0,-36,-2),2.2,K,r2=.2)]
            +[ell((s*6.6,9.0,7.0),(5.2,3.6,5.2),[0x28,0x38,0x30],tex=facet) for s in(-1,1)]+[ell((0,10.4,-3.4-o*.5),(9.6,3.8,3.6+o),K)]
            +[cyl((x,14.0-abs(x)*.26,-.8-o*.1),1.5,2.0,W,r2=.1,rot=(180,0,0)) for x in(-6.6,-2.3,2.3,6.6)]+[cyl((x,13.8-abs(x)*.26,-6.4-o*1.2),1.4,1.8,W,r2=.1) for x in(-4.4,0,4.4)]
            +[cap((0,12,-4.4-o*.6),(0,20+o*2,-6.4),1.8,RED,r2=2.0),cyl((0,22+o*2,-6.6),2.4,2.0,RED,r2=4.0,rot=(-90,0,0)),cyl((0,24.4+o*2,-6.6),2.8,.5,K,rot=(-90,0,0))]
            +[cap((s*8,y,-5),(s*13,y+2,-12),1.4,olive,r2=.7) for s in(-1,1) for y in(-6,0,5)],(96,96),(48,56))
    for flap,(a,z) in enumerate(((42,5),(-8,-1))):
        for sd,s in(("l",-1),("r",1)): turn(f"bub_wing{sd}{flap}",[ell((s*11,-5,z),(12,5.4,1.2),[0x31,0x30,0x30],rot=(0,-s*a,s*16))],(72,72),(36,40))
    # Imp: a small winged demon that throws fire
    plum=[0x04,0x14,0x24,0x34]
    for nm,b in(("",False),("_blink",True)):
        turn("imp"+nm,[ell((0,0,0),(6.2,5.8,5.6),plum),ell((0,3.4,-2.6),(4.0,3.0,2.0),[0x13,0x23,0x33])]+[cap((s*3.4,-.6,4),(s*5.4,-1.4,9.4),1.7,[0x2D,0x10,0x30],r2=.2) for s in(-1,1)]+eyes(2.5,4.7,.8,1.8,2.2,iris=[0x16]*3,closed=b)+[box((s*2.7,5.3,3.2),(2.4,1.0,.8),K,rot=(0,s*22,0)) for s in(-1,1)]
            +[cap((0,-4,-2),(0,-10,-4),1.4,plum,r2=.8),ell((0,-11.4,-4),(2.0,2.2,1.2),[0x07,0x16,0x26])],(44,44),(22,26))
    for flap,(a,z) in enumerate(((34,3),(-22,-2))):
        for sd,s in(("l",-1),("r",1)): turn(f"imp_wing{sd}{flap}",[ell((s*(3.4+3.4*k),-.6*k,z*(.3+.35*k)-k*.6),(3.0,1.0,3.8-.8*k),[0x0F,0x05,0x15],rot=(0,-s*a,0)) for k in range(3)],(48,48),(24,26))
    # Cannon: sits on the towers of the fort
    turn("cannon",[cyl((0,0,0),7.0,3.4,GREY,r2=6.0),ell((0,0,5.6),(5.6,5.6,4.6),STEEL),cyl((0,8,6.4),2.6,6.0,[0x0F,0x2D,0x00],rot=(-90,0,0)),cyl((0,14.6,6.4),3.4,1.0,STEEL,rot=(-90,0,0)),cyl((0,15.8,6.4),2.2,.5,K,rot=(-90,0,0)),ell((0,0,10),(1.6,1.6,1.2),RED[:3])],(48,48),(24,30))
    one("mine",[ell((0,0,9),(6.4,6.4,6.4),[0x0F,0x2D,0x00,0x10]),ell((0,6.0,9),(2.0,1.2,2.0),RED[:3])]+[cap((x*5,y*5,9+z*5),(x*10,y*10,9+z*9),1.7,STEEL,r2=.3) for x,y,z in((1,0,0),(-1,0,0),(0,1,0),(0,0,1),(0,0,-1),(.7,.5,.7),(-.7,.5,.7),(.7,.5,-.7),(-.7,.5,-.7))],(40,40),(20,30))
    for k in range(2):
        add(f"shot_foe{k}",render([ell((0,0,0),(3.9-.5*k,)*3,[0x16,0x26,0x37]),ell((0,2.4,.4),(1.9,1.4,1.9),W)],(16,16),(8,8),vs=.9),(8,8))
        turn(f"shot_water{k}",[ell((0,1,0),(2.6,3.4,2.6),[0x11,0x21,0x31,0x30]),ell((0,-3.4-k,0),(1.7,2.6,1.7),[0x21,0x31,0x30])],(24,24),(12,12))
        add(f"shot_candy{k}",render([ell((0,0,0),(3.4,3.4,3.4),[0x15,0x25,0x35]),cap((-2.5+k,0,2.5-k),(2.5-k,0,-2.5+k),1.0,W)],(16,16),(8,8),vs=.9),(8,8))
    add("orb_power",render([ell((0,0,0),(5.0,5.0,5.0),[0x17,0x27,0x37]),cyl((0,4.6,0),2.4,3.6,W,r2=.2),box((0,4.8,-1.6),(1.0,1.0,1.8),W)]+[cap((x*4,0,z*4),(x*7.4,0,z*7.4),1.5,GOLD,r2=.2) for x,z in((1,0),(-1,0),(0,1),(0,-1),(.7,.7),(-.7,.7),(.7,-.7),(-.7,-.7))],(24,24),(12,14),vs=.9),(12,8))
    add("orb_water",render([ell((0,0,0),(5.0,5.0,5.0),[0x11,0x21,0x31]),ell((-1.6,3.2,1.8),(1.5,1.2,1.7),W),cap((0,0,4),(0,-1,8.2),2.6,[0x11,0x21,0x31],r2=.3)],(24,24),(12,14),vs=.9),(12,8))
    # The portal in Grapple's gauntlet: arms of dark light that wind into a hole
    yy,xx=np.mgrid[0:80,0:80]-39.5; r=np.hypot(xx,yy)
    for k in range(3):
        a=(np.arctan2(yy,xx)+r*.13+k*2.0944/3)%(2.0944); im=np.zeros((80,80,4),np.uint8)
        for on,c in((r<38,0x04),((r<36)&(a<1.2),0x14),((r<33)&(a<.7),0x24),((r<29)&(a<.25),0x34),(r<13+a*2,0x0F)): im[on]=rgba(c)
        add(f"portal_{k}",im,(40,40))
    for k,parts in enumerate((((-18,0,9),(-6,3,13),(8,1,11),(20,-1,8)),((-11,0,8),(2,2,11),(13,0,7)))):
        add(f"cloud_{k}",render([ell((x,0,z),(r,r*.7,r*.62),[0x31,0x30,0x30,0x30]) for x,z,r in parts],(80,40),(40,24),vs=.9),(40,24))

def pack():
    items=sorted(SPR.items(),key=lambda k:(-k[1][0].shape[0],-k[1][0].shape[1],k[0])); W_=1024; x=y=1; rowh=0; pos={}; seen={}
    for n,(im,ox,oy) in items:
        key=im.tobytes()+bytes(im.shape[:2])
        if key in seen: pos[n]=seen[key]; continue
        h,w=im.shape[:2]
        if x+w+1>W_: x=1; y+=rowh+1; rowh=0
        pos[n]=(x,y); seen[key]=(x,y); x+=w+1; rowh=max(rowh,h)
    Ht=int(np.ceil((y+rowh+1)/64)*64); A=blank(W_,Ht); js={}
    for n,(im,ox,oy) in items:
        px,py=pos[n]; blit(A,im,px,py); js[n]=[px,py,im.shape[1],im.shape[0],ox,oy]
    save(A,f"{OUT}/sprites.png"); json.dump(js,open(f"{OUT}/sprites.json","w"),separators=(",",":")); print(len(js),"sprites",A.shape)

def _job(j):
    """One independent chunk of work; returns the sprites it drew."""
    global FORMS
    SPR.clear(); kind,arg=j
    if kind=="helio": keep=FORMS; FORMS={arg:keep[arg]}; helio(); FORMS=keep
    elif kind=="vixen": vixen(arg)
    else: globals()[kind]()
    return dict(SPR)

if __name__=="__main__":
    from concurrent.futures import ProcessPoolExecutor
    jobs=[("props",0),("enemies",0),("anigi",0)]+[("helio",f) for f in FORMS]+[("vixen",f) for f in VIXEN]+[("fx",0),("folk",0),("story",0),("dragons",0),("finale",0),("flight",0)]
    with ProcessPoolExecutor(max_workers=min(6,max(1,(__import__("os").cpu_count() or 2)-2))) as ex:
        done=list(ex.map(_job,jobs))
    SPR.clear()
    for d in done: SPR.update(d)
    pack()
