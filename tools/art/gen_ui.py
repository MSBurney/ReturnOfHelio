"""Pixel font (BMFont .fnt), title logo, window frame, editor icons and room backdrops."""
import sys
from nes import *
OUT=sys.argv[1] if len(sys.argv)>1 else "assets/gfx"
G={
'A':"..##...####.##..####..########..####..##",'B':"#####.##..#######.##..####..########.",
}
F="""
A .####. ##..## ##..## ###### ##..## ##..## ##..##
B #####. ##..## ##..## #####. ##..## ##..## #####.
C .####. ##..## ##.... ##.... ##.... ##..## .####.
D ####.. ##.##. ##..## ##..## ##..## ##.##. ####..
E ###### ##.... ##.... #####. ##.... ##.... ######
F ###### ##.... ##.... #####. ##.... ##.... ##....
G .####. ##..## ##.... ##.### ##..## ##..## .#####
H ##..## ##..## ##..## ###### ##..## ##..## ##..##
I ###### ..##.. ..##.. ..##.. ..##.. ..##.. ######
J ...### ....## ....## ....## ##..## ##..## .####.
K ##..## ##.##. ####.. ###... ####.. ##.##. ##..##
L ##.... ##.... ##.... ##.... ##.... ##.... ######
M ##...## ###.### ####### ##.#.## ##...## ##...## ##...##
N ##..## ###.## ###### ###### ##.### ##..## ##..##
O .####. ##..## ##..## ##..## ##..## ##..## .####.
P #####. ##..## ##..## #####. ##.... ##.... ##....
Q .####. ##..## ##..## ##..## ##.### ##.##. .##.##
R #####. ##..## ##..## #####. ####.. ##.##. ##..##
S .####. ##..## ##.... .####. ....## ##..## .####.
T ###### ..##.. ..##.. ..##.. ..##.. ..##.. ..##..
U ##..## ##..## ##..## ##..## ##..## ##..## .####.
V ##..## ##..## ##..## ##..## ##..## .####. ..##..
W ##...## ##...## ##...## ##.#.## ####### ###.### ##...##
X ##..## ##..## .####. ..##.. .####. ##..## ##..##
Y ##..## ##..## ##..## .####. ..##.. ..##.. ..##..
Z ###### ....## ...##. ..##.. .##... ##.... ######
0 .####. ##..## ##.### ###### ###.## ##..## .####.
1 ..##.. .###.. ..##.. ..##.. ..##.. ..##.. ######
2 .####. ##..## ....## ..###. .##... ##.... ######
3 .####. ##..## ....## ..###. ....## ##..## .####.
4 ...##. ..###. .####. ##.##. ###### ...##. ...##.
5 ###### ##.... #####. ....## ....## ##..## .####.
6 .####. ##.... ##.... #####. ##..## ##..## .####.
7 ###### ##..## ...##. ..##.. ..##.. ..##.. ..##..
8 .####. ##..## ##..## .####. ##..## ##..## .####.
9 .####. ##..## ##..## .##### ....## ....## .####.
. .. .. .. .. .. ## ##
, ... ... ... ... .## .## ##.
! ## ## ## ## ## .. ##
? .####. ##..## ....## ..###. ..##.. ...... ..##..
' ## ## #. .. .. .. ..
" ##.## ##.## #..#. ..... ..... ..... .....
- ..... ..... ..... ##### ..... ..... .....
+ ...... ..##.. ..##.. ###### ..##.. ..##.. ......
/ .....# ....## ...##. ..##.. .##... ##.... #.....
: .. ## ## .. ## ## ..
; ... .## .## ... .## .## ##.
( ..## .##. ##.. ##.. ##.. .##. ..##
) ##.. .##. ..## ..## ..## .##. ##..
[ #### ##.. ##.. ##.. ##.. ##.. ####
] #### ..## ..## ..## ..## ..## ####
% ##...# ##..## ...##. ..##.. .##... ##..## #...##
& .###.. ##.##. .###.. .##### ##.##. ##.##. .##.##
# .#.#.. #####. .#.#.. .#.#.. #####. .#.#.. ......
* ...... #.##.# .####. ###### .####. #.##.# ......
< ...## ..##. .##.. ##... .##.. ..##. ...##
> ##... .##.. ..##. ...## ..##. .##.. ##...
= ..... ##### ..... ..... ##### ..... .....
_ ...... ...... ...... ...... ...... ...... ######
\u00d7 ..... #...# .#.#. ..#.. .#.#. #...# .....
\u2190 ...#... ..##... .###### ####### .###### ..##... ...#...
\u2192 ...#... ...##.. ######. ####### ######. ...##.. ...#...
\u2191 ...#... ..###.. .#####. ####### ..###.. ..###.. ..###..
\u2193 ..###.. ..###.. ..###.. ####### .#####. ..###.. ...#...
\u2196 #####.. ####... #####.. ##.###. #...### .....## .......
\u2197 ..##### ...#### ..##### .###.## ###...# ##..... .......
\u2198 ....... ##..... ###...# .###.## ..##### ...#### ..#####
\u2199 ....... .....## #...### ##.###. #####.. ####... #####..
\u2665 .##.##. ####### ####### ####### .#####. ..###.. ...#...
\u2605 ...#... ...#... ####### .#####. ..###.. .##.##. .#...#.
\u25cf ..###.. .##.##. ##.#.## ##.#.## ##.#.## .##.##. ..###..
\u25b6 ##..... ####... ######. ####### ######. ####... ##.....
\u2713 ......# .....## #...##. ##.##.. .###... ..#.... .......
\u2026 ........ ........ ........ ........ ........ ##.##.## ##.##.##
"""
# Gamepad buttons: letters cut out of a disc or a pill. The game puts them into texts, see PADS in input_manager.gd.
TINY={'A':"### #.# ### #.# #.#",'B':"##. #.# ##. #.# ##.",'C':"### #.. #.. #.. ###",'E':"### #.. ##. #.. ###",'H':"#.# #.# ### #.# #.#",'I':"# # # # #",'K':"#.# #.# ##. #.# #.#",
'L':"#.. #.. #.. #.. ###",'N':"#..# ##.# #.## #..# #..#",'O':"### #.# #.# #.# ###",'P':"### #.# ### #.. #..",'R':"##. #.# ##. #.# #.#",'S':"### #.. ### ..# ###",'T':"### .#. .#. .#. .#.",
'X':"#.# #.# .#. #.# #.#",'Y':"#.# #.# .#. .#. .#.",'1':".#. ##. .#. .#. ###",'+':"... .#. ### .#. ...",'-':"... ... ### ... ..."}
DISC="..#####.. .#######. ######### ######### ######### ######### ######### .#######. ..#####..".split()
SIGNS={'cross':"#...# .#.#. ..#.. .#.#. #...#",'circle':".###. #...# #...# #...# .###.",'square':"##### #...# #...# #...# #####",'triangle':"..#.. ..#.. .#.#. .#.#. #####"}
PAD=0xE000        # first of the private characters, in this order; 0xE0FF is an invisible mark in front of each
BUTTONS=['A','B','X','Y','cross','circle','square','triangle','LB','RB','L1','R1','L','R','BACK','START','SHARE','OPTIONS','-','+','dpad','STICK']
def button(n):
    if n=='dpad': return "...###... ...###... ...###... ######### ######### ######### ...###... ...###... ...###...".split()
    if n in SIGNS or (len(n)==1 and n in 'ABXY'):
        rows=[list(r) for r in DISC]; cut=(SIGNS[n] if n in SIGNS else TINY[n]).split()
    else:                                              # a pill as long as its word
        cut=['.'.join(p) for p in zip(*[TINY[c].split() for c in n])]; w=len(cut[0])+4
        rows=[list('.'+'#'*(w-2)+'.')]+[list('#'*w) for _ in range(7)]+[list('.'+'#'*(w-2)+'.')]
    x0=(len(rows[0])-len(cut[0]))//2
    for j,r in enumerate(cut):
        for i,c in enumerate(r):
            if c=='#': rows[2+j][x0+i]='.'
    return [''.join(r) for r in rows]
def font():
    gl={}
    for ln in F.strip().split("\n"):
        p=ln.split(" "); gl[p[0]]=p[1:8]
    im=blank(256,64); chars=[]; x=y=0
    def put(code,rows):
        nonlocal x,y
        w=len(rows[0])
        if x+w+2>256: x=0; y+=10
        for j,r in enumerate(rows):
            for i,c in enumerate(r):
                if c=='#': im[y+j,x+i]=(255,255,255,255)
        chars.append((code,x,y,w,len(rows),w+1)); x+=w+2
    for c,r in gl.items(): put(ord(c),r)
    for c in "abcdefghijklmnopqrstuvwxyz":
        q=[k for k in chars if k[0]==ord(c.upper())][0]; chars.append((ord(c),)+q[1:])
    x,y=0,y+10
    for i,n in enumerate(BUTTONS): put(PAD+i,button(n))
    assert y<50
    chars+=[(32,0,60,1,1,5),(PAD+0xFF,0,60,1,1,0)]
    save(im,f"{OUT}/font8.png")
    with open(f"{OUT}/font8.fnt","w",encoding="utf-8",newline="\n") as f:
        f.write('info face="Helio8" size=8 bold=0 italic=0 charset="" unicode=1 stretchH=100 smooth=0 aa=1 padding=0,0,0,0 spacing=0,0\n')
        f.write('common lineHeight=10 base=8 scaleW=256 scaleH=64 pages=1 packed=0\npage id=0 file="font8.png"\n')
        f.write(f'chars count={len(chars)}\n')
        for c in chars: f.write(f'char id={c[0]} x={c[1]} y={c[2]} width={c[3]} height={c[4]} xoffset=0 yoffset={0 if c[4]>7 else 1} xadvance={c[5]} page=0 chnl=15\n')

def seg(px,py,a,b):
    a,b=np.array(a,float),np.array(b,float); ba=b-a
    h=np.clip(((px-a[0])*ba[0]+(py-a[1])*ba[1])/max((ba*ba).sum(),1e-6),0,1)
    return np.hypot(px-a[0]-h*ba[0],py-a[1]-h*ba[1])
def strokes(size,segs,r,rings=()):
    w,h=size; y,x=np.mgrid[0:h,0:w]+.5; d=np.full((h,w),1e3)
    for a,b in segs: d=np.minimum(d,np.maximum(np.abs(seg(x,y,a,b)),0))
    for (cx,cy,R) in rings: d=np.minimum(d,np.abs(np.hypot(x-cx,(y-cy))-R))
    return d<r
def letters3d(mask,grad,side,depth,hi=0x30):
    h,w=mask.shape; H,W=h+depth+4,w+depth+4; im=blank(W,H)
    M=np.pad(mask,((2,depth+2),(2,depth+2)))
    ex=np.zeros_like(M)
    for k in range(depth,0,-1):
        s=np.roll(np.roll(M,k,0),k,1); ex|=s; im[s]=rgba(side[1] if k<=depth//2 else side[0])
    o=outline(im); im=o
    ys=np.where(M.any(1))[0]; y0,y1=ys.min(),ys.max()
    edge=M&~(np.roll(M,1,0)&np.roll(M,-1,0)&np.roll(M,1,1)&np.roll(M,-1,1))
    for y in range(H):
        t=(y-y0)/max(y1-y0,1); k=t*len(grad); i=int(np.clip(k,0,len(grad)-1)); fr=k-i
        for x in np.where(M[y])[0]:
            j=i
            if fr>.75 and (x+y)%2==0: j=min(i+1,len(grad)-1)
            im[y,x]=rgba(grad[j])
    im[edge]=BLACK
    inn=M&~edge
    hl=inn&np.roll(edge,1,0)&~np.roll(edge,1,1); im[hl]=rgba(hi)
    hl=inn&np.roll(edge,1,1); im[hl]=rgba(hi)
    return outline(im)
def logo():
    im=blank(250,104)
    # HELIO
    L=[]; r=7.2; top,bot=10,52
    def T(x,pts): return [((x+a[0],a[1]),(x+b[0],b[1])) for a,b in pts]
    m=(top+bot)/2
    s=T(10,[((0,top),(0,bot)),((23,top),(23,bot)),((0,m),(23,m))])
    s+=T(54,[((0,top),(0,bot)),((0,top),(20,top)),((0,m),(16,m)),((0,bot),(20,bot))])
    s+=T(94,[((0,top),(0,bot)),((0,bot),(20,bot))])
    s+=T(134,[((0,top),(0,bot))])
    big=letters3d(strokes((214,62),s,r,[(180,m,20)]),[0x38,0x28,0x27,0x17,0x16],[0x02,0x12],7)
    blit(im,big,14,30)
    # sun rays round the O
    cx,cy=14+182,30+m+2
    rays=blank(250,104)
    for k in range(12):
        a=k*np.pi/6+.13
        for t in np.arange(29.5,37 if k%2 else 40,.4):
            wd=max(0,(40-t)*.24)
            for q in np.arange(-wd,wd+.1,.5):
                X=int(cx+np.cos(a)*t-np.sin(a)*q); Y=int(cy+np.sin(a)*t+np.cos(a)*q)
                if 0<=X<250 and 0<=Y<104: rays[Y,X]=rgba(0x28 if t<34 else 0x38)
    base=outline(rays); blit(base,im,0,0); im=base
    # face of Helio inside the O : placed by the title screen as a live puppet
    # RETURN OF
    gl={ln.split(" ")[0]:ln.split(" ")[1:8] for ln in F.strip().split("\n")}
    x=0; W=blank(180,20); mk=np.zeros((20,180),bool)
    for c in "RETURN OF":
        if c==" ": x+=9; continue
        g=gl[c]
        for j,rw in enumerate(g):
            for i,q in enumerate(rw):
                if q=="#": mk[j*2:j*2+2,x+i*2:x+i*2+2]=True
        x+=len(g[0])*2+3
    w=blank(x+6,22)
    for d in(3,2,1): w[1+d:17+d,1+d:1+d+x][mk[:16,:x]]=rgba(0x12 if d==1 else 0x02)
    for j in range(16): w[1+j,1:1+x][mk[j,:x]]=rgba(0x30 if j<9 else 0x31)
    blit(im,outline(w),17,5)
    save(im,f"{OUT}/logo.png")

def windows():
    """Three 24x24 nine-patch frames: menu (blue), dark (editor), gold (highlight)."""
    im=blank(96,24)
    for k,(bg,a,b) in enumerate(((0x02,0x30,0x21),(0x0F,0x10,0x00),(0x05,0x38,0x27),(0x0C,0x3C,0x2C))):
        q=im[:,k*24:k*24+24]; q[:]=rgba(0x0F); q[1:23,1:23]=rgba(a); q[2:22,2:22]=rgba(b); q[3:21,3:21]=rgba(0x0F); q[4:20,4:20]=rgba(bg)
        for (y,x) in((0,0),(0,23),(23,0),(23,23)): q[y,x]=0
        for (y,x) in((1,1),(1,22),(22,1),(22,22)): q[y,x]=rgba(0x0F)
        for (y,x) in((4,4),(4,19),(19,4),(19,19)): q[y,x]=rgba(0x0F)
    save(im,f"{OUT}/windows.png")

IC={
"draw":["........oo..",".......owwo.","......owyyo.",".....oyyyo..","....oyyyo...","...oyyyo....","..oyyyo.....",".owyyo......",".owwo.......",".ooo........"],
"erase":["............",".....ooooo..","....opppppo.","...opppppoo.","..opppppowo.",".owwwppowo..",".owwwwowo...",".owwwwoo....",".oooooo....."],
"fill":["....oo......","...o..o.....","...oooo.....","..owwwwoo...",".owwwwwwoo..",".obbbbbbobb.","..obbbbo.bb.","...obbo..bb.","....oo...b.."],
"rect":["oooooooooooo","owwwwwwwwwwo","owooooooooWo","owo......owo","owo......owo","owo......owo","owooooooooWo","owwwwwwwwwwo","oooooooooooo"],
"up":[".....oo.....","....oggo....","...oggggo...","..oggggggo..",".oggggggggo.",".ooooggoooo.","....oggo....","....oggo....","....oggo....","....oooo...."],
"down":["....oooo....","....orro....","....orro....","....orro....",".oooorroooo.",".orrrrrrrro.","..orrrrrro..","...orrrro...","....orro....",".....oo....."],
"move":[".....oo.....","....owwo....","...oowwoo...","..oo.ww.oo..",".owwwwwwwwo.",".owwwwwwwwo.","..oo.ww.oo..","...oowwoo...","....owwo....",".....oo....."],
"undo":["...oo.......","..owo.......",".owwoooooo..","owwwwwwwwwo.",".owwoooowwwo","..owo...owwo","...oo...owwo","....ooooowwo","....owwwwwo.","....oooooo.."],
"redo":[".......oo...",".......owo..","..oooooowwo.",".owwwwwwwwwo","owwwoooowwo.","owwo...owo..","owwo...oo...","owwooooo....",".owwwwwo....","..oooooo...."],
"play":["..oo........","..ogoo......","..ogggoo....","..ogggggoo..","..ogggggggo.","..ogggggoo..","..ogggoo....","..ogoo......","..oo........"],
"stop":["............",".oooooooooo.",".orrrrrrrro.",".orrrrrrrro.",".orrrrrrrro.",".orrrrrrrro.",".orrrrrrrro.",".orrrrrrrro.",".oooooooooo."],
"save":["oooooooooooo","obbwwwwwwbbo","obbwwwwobbbo","obbwwwwwwbbo","obbbbbbbbbbo","obbwwwwwwbbo","obbwooowwbbo","obbwwwwwwbbo","oooooooooooo"],
"menu":["............",".oooooooooo.",".owwwwwwwwo.",".oooooooooo.",".owwwwwwwwo.",".oooooooooo.",".owwwwwwwwo.",".oooooooooo."],
"room":["....oooo....","...oyyyyo...","..oyyyyyyo..",".oyyyyyyyyo.",".oooooooooo.",".owwwooowwo.",".owwwo.owwo.",".owwwo.owwo.",".oooooooooo."],
"pick":["oo..........","owo.........","owwo........","owwwo.......","owwwwo......","owwwwwo.....","owwwwwwo....","owwwoooo....","owoowo......","oo.owwo.....","....oo......"],
"help":["...oooooo...","..owwwwwwo..",".owwoooowwo.",".ooo..owwwo.",".....owwoo..",".....owwo...",".....oooo...",".....owwo...",".....oooo..."],
"grid":["o..o..o..o..",".oo.oo.oo...",".oo.oo.oo...","o..o..o..o..",".oo.oo.oo...",".oo.oo.oo...","o..o..o..o.."],
"map":["oooooooooooo","oyyooyyyooyo","oyyyoyryoyyo","oyygoyyyoyyo","oygyoybyogyo","oyyyoybyoyyo","oyyooyyyooyo","oooooooooooo"],
"copy":["ooooooo.....","owwwwwo.....","owooooooooo.","owowwwwwwwo.","owowooooowo.","owowwwwwwwo.","owowooooowo.","ooowwwwwwwo.","..ooooooooo."],
}
def icons():
    P={'o':0x0F,'w':0x30,'W':0x30,'y':0x28,'p':0x25,'b':0x21,'g':0x2A,'r':0x16}
    im=blank(16*len(IC),16); names=[]
    for k,(n,r) in enumerate(IC.items()):
        a=from_rows(r,P); blit(im,a,k*16+(16-a.shape[1])//2,(16-a.shape[0])//2); names.append(n)
    save(im,f"{OUT}/icons.png"); open(f"{OUT}/icons.txt","w").write(",".join(names))

def backdrops():
    y,x=np.mgrid[0:64,0:64]
    def sea(c,fr,hot=False):
        im=np.zeros((64,64,4),np.uint8); im[:]=rgba(c[0])
        ph=fr*np.pi/2
        w=np.sin(2*np.pi*(x+4*np.sin(2*np.pi*y/32+ph))/32+ph)+np.sin(2*np.pi*y/16-ph)*.9
        im[w>1.35]=rgba(c[1]); im[w>1.72]=rgba(c[2])
        if hot: im[w<-1.6]=rgba(c[3])
        return im
    def strip(n,fn): save(np.concatenate([fn(f) for f in range(4)],1),f"{OUT}/bg_{n}.png")
    strip("sea",lambda f:sea([0x02,0x12,0x21],f)); strip("lava",lambda f:sea([0x07,0x16,0x27,0x06],f,True)); strip("icesea",lambda f:sea([0x0C,0x1C,0x2C],f))
    def dark(fr):    # dark shaft with faint rock ribs, like an NES cave
        im=np.zeros((64,64,4),np.uint8); im[:]=BLACK
        for k in range(0,64,8): im[:,k]=rgba(0x2D) if k%16==0 else rgba(0x0F)
        for k,(a,b) in enumerate(((5,9),(27,30),(44,12),(52,50),(13,47),(36,58))):
            c=0x08 if (k+fr)%4 else 0x18; im[b,a]=rgba(c); im[b,a+1]=rgba(0x08)
        im[(x%16==0)&((y//4+x//16)%3==0)]=BLACK; return im
    strip("shaft",dark)
    def sky(fr):
        im=np.zeros((64,64,4),np.uint8); im[:]=rgba(0x0F); 
        for k in range(16):
            a,b=(k*23+7)%64,(k*37+11)%64; tw=(k+fr)%4
            im[b,a]=rgba([0x30,0x21,0x12,0x21][tw])
            if k%5==0 and tw==0: im[b,(a+1)%64]=im[b,a-1]=im[(b+1)%64,a]=im[b-1,a]=rgba(0x21)
        return im
    strip("stars",sky)
if __name__=="__main__": font(); logo(); windows(); icons(); backdrops(); print("ui ok")
