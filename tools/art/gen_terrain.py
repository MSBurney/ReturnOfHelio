"""Generates assets/gfx/terrain_<theme>.png : one 512x256 atlas of 32x32 slots per theme.
Slot numbers are mirrored in scripts/level/terrain.gd."""
import sys, os
import numpy as np
from nes import *

OUT=sys.argv[1] if len(sys.argv)>1 else "assets/gfx"
COLS,ROWS=16,8
YY,XX=np.mgrid[0:32,0:32]
_nes=rgba
def rgba(c): return c+(255,) if isinstance(c,tuple) else _nes(c)            # a palette number, or a color of our own
def world(sx,sy,z=0.0):
    s=(sy+.5+z)/4; d=(sx+.5)/8
    return (s+d)/2,(s-d)/2
# diamond coords for slot pixels (origin 16,16), in units 0..2
GX,GY=world(XX-16,YY-16)
DIA=(GX>=0)&(GX<2)&(GY>=0)&(GY<2)
def h2(x,y,s=0): return ((x*374761393+y*668265263+s*982451653)^((x*31+y*17+s*7)<<13))*1274126177>>7&0xFF
H=np.vectorize(lambda x,y,s:h2(int(x),int(y),int(s)))

def lerp_pal(lv,pal): 
    out=np.zeros(lv.shape+(4,),np.uint8)
    for i,c in enumerate(pal): out[lv==i]=rgba(c)
    return out

# ------------------------------------------------------------------ themes
T={
 "grass":dict(A=[0x1A,0x2A,0x0A],B=[0x0A,0x1A,0x0B],alt=([0x27,0x37,0x17],[0x17,0x27,0x08]),
   left=[0x0F,0x08,0x18,0x28],right=[0x0F,0x0F,0x08,0x18],cap=[0x0A,0x1A,0x2A],style="turf",wall="stone"),
 "mine":dict(A=[0x17,0x27,0x07],B=[0x07,0x17,0x0F],alt=([0x18,0x28,0x08],[0x08,0x18,0x0F]),
   left=[0x0F,0x07,0x17,0x27],right=[0x0F,0x0F,0x07,0x17],cap=[0x07,0x17,0x27],style="cushion",wall="crackle"),
 "ice":dict(A=[0x31,0x30,0x21],B=[0x21,0x31,0x11],alt=([0x30,0x30,0x32],[0x32,0x30,0x22]),
   left=[0x02,0x11,0x21,0x30],right=[0x0F,0x02,0x11,0x21],cap=[0x21,0x31,0x30],style="snow",wall="iceblock"),
 "keep":dict(A=[0x10,0x30,0x00],B=[0x00,0x10,0x2D],alt=([0x05,0x15,0x07],[0x07,0x05,0x0F]),
   left=[0x0F,0x2D,0x00,0x10],right=[0x0F,0x0F,0x2D,0x00],cap=[0x2D,0x00,0x10],style="slab",wall="brick"),
 "temple":dict(A=[0x23,0x33,0x13],B=[0x03,0x13,0x0F],alt=([0x28,0x38,0x18],[0x18,0x28,0x08]),
   left=[0x0F,0x03,0x13,0x28],right=[0x0F,0x0F,0x03,0x18],cap=[0x18,0x28,0x38],style="slab",wall="panel"),
}

def top(pal,style,seed):
    """Checker tile. pal=[base,light,dark]"""
    lv=np.zeros((32,32),int)
    e=np.minimum.reduce([GX,GY,2-GX,2-GY])
    if style=="turf":
        r=H(XX,YY,seed); lv[(r<14)]=1; lv[(r>244)]=2
        # little V-shaped blades
        for k in range(3):
            bx=8+h2(seed,k,3)%16; by=21+h2(seed,k,5)%6
            for dx,dy,c in((-1,-1,1),(0,0,1),(1,-1,1),(0,1,2)):
                if 0<=by+dy<32: lv[by+dy,bx+dx]=c
        lv[(GX<0.13)|(GY<0.13)]=1
    elif style=="cushion":
        lv[(GX<0.28)|(GY<0.28)]=1
        lv[(GX>1.72)|(GY>1.72)]=2
        c=((GX-.55)**2+(GY-.55)**2)<0.05; lv[c]=1
        r=H(XX,YY,seed); lv[(r<7)&(e>.3)]=2
    elif style=="snow":
        lv[(GX<0.2)|(GY<0.2)]=1; lv[(GX>1.8)|(GY>1.8)]=2
        r=H(XX,YY,seed); lv[(r<10)&(e>.25)]=1
        a=((GX-GY+seed*.7)%2); lv[(np.abs(a-1)<.09)&(e>.4)&(GX+GY>1.4)&(GX+GY<2.9)]=1
    else:
        lv[(GX<0.14)|(GY<0.14)]=1; lv[(GX>1.8)|(GY>1.8)]=2
        r=H(XX,YY,seed); lv[(r<6)&(e>.2)]=2
        if seed%3==1:
            for k in range(7):
                x=11+k; y=22+((k*seed)%3)-1; lv[y,x]=2
    im=lerp_pal(lv,pal); im[~DIA]=0; return im

# ------------------------------------------------------------------ walls
def pat(kind,var):
    """16x16 (h,w) levels 0..3, tiling in both axes."""
    y,x=np.mgrid[0:16,0:16]; lv=np.full((16,16),2)
    if kind=="stone":
        rows=[(0,8,0),(8,8,5)]
        for y0,hh,off in rows:
            for k in range(2):
                x0=off+k*8; w=8
                for j in range(hh):
                    for i in range(w):
                        px=(x0+i)%16; py=y0+j
                        b=i==0 or j==hh-1; c=(i in(1,w-1) and j in(0,hh-2))
                        lv[py,px]=0 if b or c else (3 if j==0 or i==1 else (1 if j==hh-2 or i==w-1 else 2))
        for k in range(4): lv[h2(k,var,1)%16,h2(k,var,2)%16]=1
        if var==2:
            for j in range(16):
                xx=(6+[0,1,1,2,1,1,0,-1][j%8])%16; lv[j,xx]=4; 
                if j%4==1: lv[j,(xx+1)%16]=5; lv[j,(xx-1)%16]=4
    elif kind=="crackle":
        pts=[(h2(k,var//3,11)%16,h2(k,var//3,12)%16) for k in range(6)]
        d=[]
        for (a,b) in pts:
            dx=np.minimum(abs(x-a),16-abs(x-a)); dy=np.minimum(abs(y-b),16-abs(y-b)); d.append(np.hypot(dx,dy*1.2))
        d=np.sort(np.array(d),0); g=d[1]-d[0]
        lv=np.where(g<1.1,0,np.where(d[0]<1.6,3,np.where(d[0]<3.6,2,1)))
        if var==2:
            lv[:, 6:10]=6; lv[:,6]=0; lv[:,10]=0; lv[:,7]=7; lv[3,7:10]=0; lv[11,7:10]=0
    elif kind=="iceblock":
        lv[:]=2; lv[0]=3; lv[:,0]=3; lv[15]=0; lv[:,15]=1
        lv[14,1:15]=1
        for k in(0,1,2,7,8): 
            for j in range(3,12):
                i=(k+15-j)
                if 2<i<14: lv[j,i]=3 if k<3 else 1
        if var==1: lv[5:9,9:13]=1
        if var==2:
            for i in range(1,15):
                L=[9,5,2,7,12,6,3][i%7]; lv[0:L,i]=3; 
                if L<15: lv[L,i]=1
    elif kind=="brick":
        for r in range(2):
            for j in range(8):
                for i in range(16):
                    q=(i+r*8)%16; py=r*8+j
                    lv[py,i]=0 if j==7 or q==15 else (3 if j==0 or q==0 else(1 if j==6 or q==14 else 2))
        for k in range(3): lv[h2(k,var,4)%16,h2(k,var,6)%16]=1
        if var==2:
            lv[2:14,5:11]=0; lv[2,5]=1; lv[2,10]=1; lv[3:13,7:9]=8; lv[2:14,4]=3; lv[13,5:11]=3
    else: # panel
        lv[:]=2; lv[0]=3; lv[1]=1; lv[15]=0; lv[:,0]=0; lv[:,1]=1
        if var!=1:
            c=np.hypot(x-8,y-8); lv[(c<5)]=0; lv[(c<4)]=1; lv[(c<2)]=3 if var==2 else 2
        else:
            lv[5:12,4:13]=1; lv[6:11,5:12]=2; lv[8,6:11]=3
    return lv
EXTRA={4:0x0A,5:0x2A,6:0x08,7:0x18,8:0x28}

def face_pair(lvl_l,lvl_r,pl,pr,h=16,mask=None):
    im=blank(32,32)
    for i in range(16):
        st=(i+1)//2
        for j in range(h):
            for side in(0,1):
                L=(lvl_l if side==0 else lvl_r)[j%16,i if side==0 else 15-i]
                if L<0: continue
                p=pl if side==0 else pr
                c=EXTRA[L] if L>3 else p[L]
                sx=i if side==0 else 31-i
                if st+j<32: im[st+j,sx]=rgba(c)
    return im

def cap_levels(base,theme,var):
    """Overlay the top fringe on a wall pattern."""
    lv=base.copy(); s=theme["wall"]
    if s=="stone":
        drip=[3,4,5,4,3,5,6,4,3,4,3,5,4,6,5,3] if var==0 else [4,3,3,5,4,3,4,6,5,3,4,5,3,3,5,4]
        for i in range(16):
            for j in range(drip[i]+1): lv[j,i]=9 if j<1 else (10 if j<drip[i] else 11)
    elif s=="iceblock":
        drip=[3,4,3,2,3,5,4,3,2,3,4,3,2,4,3,2]
        for i in range(16):
            for j in range(drip[i]): lv[j,i]=12
            lv[drip[i],i]=13
    elif s=="crackle":
        lv[0,:]=3; lv[1,:]=2; lv[2,:]=0
        for i in range(0,16,4): lv[1,i]=0
    elif s=="brick":
        lv[0,:]=3; lv[1:3,:]=2; lv[3,:]=0; 
    else:
        lv[0,:]=14; lv[1,:]=15; lv[2,:]=14; lv[3,:]=0
    return lv
EXTRA.update({9:0x2A,10:0x1A,11:0x0A,12:0x30,13:0x32,14:0x28,15:0x38})
DARK={9:10,10:11,11:0,12:13,13:1,14:14,15:14}

def dim(lv): 
    out=lv.copy()
    for k,v in DARK.items(): out[lv==k]=v
    return out

def fade(im,k):
    """Dither walls into the abyss."""
    out=im.copy(); b=np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])
    t=b[YY%4,XX%4]
    for i in range(32):
        st=(i+1)//2 if i<16 else (32-i)//2
        for j in range(32):
            jj=j-st
            if 0<=jj<16:
                f=(k*16+jj)/48*17
                if t[j,i]<f: out[j,i]=BLACK
    return out

# ------------------------------------------------------------------ specials
def liquid(kind,fr):
    c=dict(water=[0x12,0x11,0x21,0x31],lava=[0x16,0x17,0x27,0x37])[kind]
    ph=fr*np.pi/2; sx,sy=XX-16,YY-16
    w=np.sin(sx*.39+np.sin(sy*.8+ph)*1.4+ph)+np.sin(sy*1.55-ph+sx*.19)
    lv=np.where(w>1.45,3,np.where(w>.85,2,np.where(w>-.5,1,0)))
    if kind=="lava":
        lv=np.where(w>1.3,3,np.where(w>.5,2,np.where(w>-.9,1,0)))
    im=lerp_pal(lv,c); im[~DIA]=0; return im
def liquid_face(kind,fr):
    c=dict(water=[0x02,0x12,0x21,0x31],lava=[0x07,0x16,0x27,0x37])[kind]
    y,x=np.mgrid[0:16,0:16]
    lv=np.zeros((16,16),int)
    for i in range(16):
        o=h2(i,3,5)%16
        for j in range(16):
            k=(j-fr*4+o)%16; lv[j,i]=3 if k<2 else 2 if k<6 else 1 if k<12 else 0
    return face_pair(lv,np.maximum(lv-1,0),c,c)
def belt(d,fr):
    # d 0:N(-y) 1:E(+x) 2:S(+y) 3:W(-x)
    along={0:2-GY,1:GX,2:GY,3:2-GX}[d]; across={0:GX,2:GX,1:GY,3:GY}[d]
    a=(along-fr/4.0+abs(across-1)*.8)%1.0
    lv=np.where(a<.45,2,1); lv[(across<.2)|(across>1.8)]=0
    lv[(across<.32)&(across>.2)|(across<1.8)&(across>1.68)]=3
    im=lerp_pal(lv,[0x0F,0x2D,0x28,0x00]); im[~DIA]=0; return im
def spikes(pal):
    im=top([0x2D,0x00,0x0F],"slab",0)
    for (cx,cy) in((16,20),(10,23),(22,23),(16,26)):
        for j in range(11):
            w=(j+1)//3
            for i in range(-w,w+1):
                y=cy-10+j+1
                im[y,cx+i]=rgba(0x30 if i<0 or w==0 else (0x10 if i==0 else 0x00))
            im[cy-10+j+1,max(cx-w-1,0)]=BLACK; im[cy-10+j+1,min(cx+w+1,31)]=BLACK
    return im
def crumble(pal,seed):
    im=top(pal,"slab",seed)
    path=[(8,24),(10,23),(11,24),(13,22),(14,20),(15,21),(16,23),(17,24),(18,23),(20,24),(21,22),(23,23),(16,25),(15,27),(17,19),(18,18),(12,25),(12,26)]
    for x,y in path: im[y,x]=BLACK; 
    for x,y in path[::2]:
        if DIA[y,x+1]: im[y,x+1]=rgba(pal[1])
    return im

def ramp(theme,d,hi,ck):
    """8px rise over one 32x16 cell; hi = second half. Ray-cast top surface + exposed faces."""
    pal=theme["AB"[ck]]; pl,pr=theme["left"],theme["right"]
    im=blank(32,32); bl=pat(theme["wall"],0)
    def zt(x,y):
        f={0:(2-y)/2,1:x/2,2:y/2,3:(2-x)/2}[d]; return 8*hi+8*f
    for py in range(32):
        for px in range(32):
            sx,sy=px-16,py-16
            # march ray from front to back: larger z / larger x,y first
            hit=None
            for zi in np.arange(18,-.01,-.125):
                x,y=world(sx,sy,zi)
                if 0<=x<2 and 0<=y<2 and zi<=zt(x,y):
                    x2,y2=world(sx,sy,zi+.125)
                    if y2>=2: hit=("L",x,zi)
                    elif x2>=2: hit=("R",y,zi)
                    else: hit=("T",x,y)
                    break
            if hit is None: continue
            if hit[0]=="T":
                x,y=hit[1],hit[2]; a={0:2-y,1:x,2:y,3:2-x}[d]
                c=pal[0]
                if min(x,y)<.14: c=pal[1]
                if (a%1.0)<.13 : c=pal[2]
                if (a%1.0)>=.13 and (a%1.0)<.26: c=pal[1]
                im[py,px]=rgba(c)
            else:
                i=min(int(hit[1]*8),15); j=int(16-hit[2])%16
                if hit[0]=="L": im[py,px]=rgba(pl[min(bl[j,i],3)] if bl[j,i]<4 else pl[2])
                else: im[py,px]=rgba(pr[min(bl[j,i],3)] if bl[j,i]<4 else pr[2])
    return im

def edge(which,theme):
    im=blank(32,32); c=rgba(theme["A"][1] if theme["style"]!="snow" else 0x30)
    t=.17
    m={0:GX<t,1:GY<t,2:GY>2-t,3:GX>2-t}[which]&DIA
    im[m]=BLACK if which<2 else c
    return im
def shade(which):
    im=blank(32,32); v=GX if which==0 else GY
    m=DIA&((v<.35)|((v<.95)&((XX+YY)%2==0))); im[m]=BLACK; return im
def rail(kind):
    im=blank(32,32)
    def put(m,c): im[m&DIA]=rgba(c)
    def straight(al,ac):
        put((np.abs((al%.5)-.25)<.1)&(np.abs(ac-1)<.72),0x08)
        for o in(.55,1.45): put(np.abs(ac-o)<.13,0x0F); put(np.abs(ac-o)<.07,0x10)
    if kind==0: straight(GX,GY)
    elif kind==1: straight(GY,GX)
    else:
        cx,cy={2:(2,2),3:(2,0),4:(0,2),5:(0,0)}[kind]
        r=np.hypot(GX-cx,GY-cy); a=np.arctan2(GY-cy,GX-cx)
        put((np.abs(((a/(np.pi/2))%.334)-.167)<.06)&(np.abs(r-1)<.72),0x08)
        for o in(.55,1.45): put(np.abs(r-o)<.14,0x0F); put(np.abs(r-o)<.08,0x10)
    return im
def tuft(theme,k):
    im=blank(32,32); s=theme["style"]
    if s=="turf":
        if k<2:
            P={'g':0x2A,'d':0x0A,'w':0x30,'y':0x28,'r':0x25 if k else 0x30}
            r=from_rows([".r...r.","ryr.ryr",".r...r.",".g.r.g.",".gryrg.","..grg..","...g..."],P); blit(im,r,12,17)
        else:
            r=from_rows(["g..g..g.g",".g.g.g.g.",".ggggggg.","..ddddd.."],{'g':0x2A,'d':0x0A}); blit(im,r,11+(k-2)*2,20)
    elif s=="cushion":
        r=from_rows([".oo..","ollo.","olmmo","ommmo",".ooo."],{'o':0x0F,'l':0x27,'m':0x17}) if k%2 else from_rows([".....","..o.o",".olmo","olmmo",".ooo."],{'o':0x0F,'l':0x38,'m':0x18})
        blit(im,r,10+k*2,20)
    elif s=="snow":
        r=from_rows(["..w..",".wbw.","wbWbw",".wbw.","..w.."],{'w':0x30,'b':0x21,'W':0x30}) if k%2 else from_rows([".www..","wwwwww",".bbbb."],{'w':0x30,'b':0x22}); blit(im,r,11+k,20)
    else:
        r=from_rows(["o.....",".o.oo.","..o..o",".o...."],{'o':0x0F}) if k%2 else from_rows([".ddd.","d...d","d...d",".ddd."],{'d':theme["A"][2]}); blit(im,r,12+k,21)
    return im
def dash(d):
    im=belt(d,0); along={0:2-GY,1:GX,2:GY,3:2-GX}[d]; ac=np.abs({0:GX,2:GX,1:GY,3:GY}[d]-1)
    lv=np.full((32,32),0); a=along+ac*.9
    for o in(.75,1.45,2.15): lv[(np.abs(a-o)<.2)]=1
    lv[(ac>.85)]=2
    im=lerp_pal(lv,[0x05,0x28,0x30]); im[~DIA]=0; return im

# ------------------------------------------------------------------ what grows on ledges
# Salt: left where the water of Yaqar used to stand, on every ledge that can be jumped onto.
# Nightweed: Tempura's creeper, on cliffs that are too high for that.
SALT=[0x0F,0x10,0x30,0x3C]; WEED=[(18,0,34),(74,16,120),(122,48,184),(216,184,248)]      # darker than any purple of the palette
def ledge_face(kind,var):
    """Hangs over the upper rim of a wall; transparent below."""
    drip=([4,5,6,5,4,4,5,7,6,5,4,5,4,5,6,5],[5,4,4,5,7,6,5,4,5,6,5,4,4,5,5,4])[var] if kind=="salt" else ([7,9,8,6,8,11,9,7,6,8,10,13,10,7,6,8],[6,8,12,9,7,6,9,10,8,6,7,9,11,8,6,7])[var]
    lv=np.full((16,16),-1)
    for i in range(16):
        for j in range(drip[i]+1):
            if kind=="salt": c=0 if j==drip[i] else 1 if j>=drip[i]-1 else 3 if (i*5+j*3+var)%11==0 else 2
            else:
                k=(i*2+j*3+var*5)%7                                     # small overlapping leaves
                c=0 if j==drip[i] or k==0 else 2 if k in(3,) or j==0 else 1
                if (i*7+j*5+var*3)%29==0 and 1<j<drip[i]: c=3           # a pale flower here and there
            lv[j,i]=c
    pal=SALT if kind=="salt" else WEED
    right=lv.copy()
    if kind=="salt": right[lv==2]=1; right[lv==3]=2
    else: right[(lv==2)&(np.mgrid[0:16,0:16][0]>0)]=1
    return face_pair(lv,right,pal,pal)
def ledge_edge(kind,which):
    """The same seen from above, along one side of a tile (W, N, S, E)."""
    im=blank(32,32); v={0:GX,1:GY,2:2-GY,3:2-GX}[which]; a=GY if which in(0,3) else GX
    w=.30+.13*np.sin(a*np.pi*3)+(.1 if kind=="weed" else 0)
    line=.13 if which<2 else 0                                              # the far sides keep their black outline
    m=DIA&(v<w); pal=SALT if kind=="salt" else WEED
    r=H(XX,YY,which+3)
    im[m]=rgba(pal[1])
    im[m&((r%5<3) if kind=="salt" else (r%5==0))]=rgba(pal[2])
    if kind=="salt": im[DIA&(v>=w)&(v<w+.45)&(r%9==0)]=rgba(pal[2])         # crumbs
    else:
        im[DIA&(v>=w)&(v<w+.14)]=BLACK; im[DIA&(v>=w)&(v<w+.4)&(r%8==0)]=rgba(pal[1])
        im[m&(r%23==0)]=rgba(pal[3])
    im[DIA&(v<line)]=BLACK
    return im
def flight_band(var):
    """Nightweed all around a tower, at the height at which Lien flies. Bright rims make it stand out on any wall."""
    y,x=np.mgrid[0:16,0:16]; k=(x*2+y*3+var*5)%7
    lv=np.where(k==0,0,np.where(k==3,2,1)); up=2+(np.sin((x+var*8)*np.pi/8*2)*1.4).round().astype(int); lo=13+(np.sin((x+var*8)*np.pi/8*3)*1.4).round().astype(int)
    lv=np.where((x*7+y*5+var*3)%23==0,3,lv)
    lv=np.where((y==up)|(y==lo),3,np.where((y<up)|(y>lo),0,lv)); lv=np.where((y<up-1)|(y>lo+1),-1,lv)
    right=np.where(lv==2,1,np.where((lv==3)&(y!=up)&(y!=lo),2,lv))
    return face_pair(lv,right,WEED,[WEED[0],(56,8,96),WEED[1],(168,128,224)])

def build(name):
    t=T[name]; A=blank(COLS*32,ROWS*32)
    def put(slot,im): A[(slot//COLS)*32:(slot//COLS)*32+32,(slot%COLS)*32:(slot%COLS)*32+32]=im
    for k in range(3): put(k,top(t["A"],t["style"],k+1)); put(3+k,top(t["B"],t["style"],k+4))
    alts="slab" if name!="keep" else "snow"
    for k in(0,1): put(6+k,top(t["alt"][k],"slab" if name!="grass" else "cushion",k))
    for k in(0,1):
        im=top([[0x31,0x30,0x21],[0x3C,0x30,0x21]][k] if name!="ice" else [[0x3C,0x30,0x2C],[0x2C,0x3C,0x1C]][k],"snow",k+7); put(8+k,im)
        put(10+k,crumble([[0x27,0x37,0x17],[0x17,0x27,0x07]][k] if name!="mine" else [[0x10,0x30,0x00],[0x00,0x10,0x2D]][k],k))
        put(12+k,top([[0x08,0x18,0x0F],[0x18,0x28,0x08]][k],"turf",k+20))
    put(14,spikes(t["A"]))
    im=blank(32,32); e=np.minimum.reduce([GX,GY,2-GX,2-GY]); im[DIA&(e<.13)&((XX//2)%2==0)]=rgba(0x00); put(15,im)
    pl,pr=t["left"],t["right"]
    P=[pat(t["wall"],k) for k in range(3)]
    for k in(0,1):
        c=cap_levels(P[k],t,k); put(16+k,face_pair(c,dim(c),pl,pr))
    for k in range(3): put(18+k,face_pair(P[k],P[k],pl,pr))
    for k in range(3): put(21+k,fade(face_pair(P[0],P[0],pl,pr),k))
    f=P[0].copy(); f[9:12]=1; f[12]=12; f[13]=12; f[14]=13; f[15]=13; f[12,::3]=1; put(24,face_pair(f,dim(f),pl,pr))
    ap=[0x0F,t["alt"][1][2] if t["alt"][1][2]!=0x0F else t["alt"][1][0],t["alt"][1][0],t["alt"][0][1]]
    plank=np.full((16,16),2); plank[::4]=0; plank[1::4]=3
    for r in range(4): plank[r*4+1:r*4+4,(r*7+3)%16]=0
    if name in("keep","temple"): plank=P[0]
    pc=plank.copy(); pc[0]=3; pc[1]=3; pc[2]=0
    put(25,face_pair(pc,np.where(pc>0,np.maximum(pc-1,0),0),ap if name not in("keep","temple") else pl,ap if name not in("keep","temple") else pr))
    put(26,face_pair(plank,np.where(plank>0,np.maximum(plank-1,0),0),ap if name not in("keep","temple") else pl,ap if name not in("keep","temple") else pr))
    ib=pat("iceblock",1); icp=[0x02,0x11,0x21,0x30]; put(27,face_pair(cap_levels(ib,dict(wall="iceblock"),0),dim(cap_levels(ib,dict(wall="iceblock"),0)),icp,[0x0F,0x02,0x11,0x21]))
    put(28,face_pair(ib,ib,icp,[0x0F,0x02,0x11,0x21]))
    for f in range(4):
        put(32+f,liquid("water",f)); put(36+f,liquid("lava",f)); put(40+f,liquid_face("water",f)); put(44+f,liquid_face("lava",f))
        for d in range(4): put(48+d*4+f,belt(d,f))
    for d in range(4):
        for hi in(0,1):
            for ck in(0,1): put(64+d*4+hi*2+ck,ramp(t,d,hi,ck))
    for k in range(4): put(80+k,edge(k,t))
    put(84,shade(0)); put(85,shade(1))
    for k in range(6): put(86+k,rail(k))
    for k in range(4): put(96+k,tuft(t,k)); put(100+k,dash(k))
    for k in(0,1): put(112+k,ledge_face("salt",k)); put(114+k,ledge_face("weed",k)); put(124+k,flight_band(k))
    for k in range(4): put(116+k,ledge_edge("salt",k)); put(120+k,ledge_edge("weed",k))
    save(A,f"{OUT}/terrain_{name}.png"); return A

if __name__=="__main__":
    for n in T: build(n); print(n)
