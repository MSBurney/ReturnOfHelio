"""Original soundtrack, written in a small MML dialect. '|' marks bars and is length-checked."""
def bars(ch,fn): return " ".join(fn(c)+" |" for c in ch.split())
ROOT=dict(C=0,Db=1,D=2,Eb=3,E=4,F=5,Gb=6,G=7,Ab=8,A=9,Bb=10,B=11)
NM=['c','c+','d','d+','e','f','f+','g','g+','a','a+','b']
def ch(c):
    r=c.rstrip("m7ds"); r=c[:2] if len(c)>1 and c[1]=='b' else c[0]; q=c[len(r):]
    n=ROOT[r]; iv={'':(0,4,7),'m':(0,3,7),'7':(0,4,10),'m7':(0,3,10),'d':(0,3,6),'s':(0,5,7)}[q]; return n,iv
def nn(n,base): 
    n+=base*12; return f"o{n//12}{NM[n%12]}"
def bass(pat,base=2):
    """pat: string of steps per bar; digits = chord tone, 'o' = octave root, '-' rest, '.' hold"""
    def f(c):
        n,iv=ch(c); out=[]; u=16//len(pat)*1; L=16*1//(16//len(pat)); i=0
        while i<len(pat):
            k=1
            while i+k<len(pat) and pat[i+k]=='.': k+=1
            p=pat[i]; L=len(pat); s="r" if p=='-' else nn(n+{'0':0,'1':iv[1],'2':iv[2],'o':12,'s':10,'6':9,'l':-1,'w':2}[p],base)
            out.append(s+str(L)+"".join(f" ^{L}" for _ in range(k-1))); i+=k
        return " ".join(out)
    return f
def comp(pat,base=4,v=6,d=1,e=5):
    """rhythmic chord stabs using a fast arpeggio (the classic NES fake chord)."""
    def f(c):
        n,iv=ch(c); n2=n if n<6 else n-12; out=[f"v{v} @{d} E{e} q{''.join('%x'%i for i in iv)}"]; i=0; L=len(pat)
        while i<L:
            k=1
            while i+k<L and pat[i+k]=='.': k+=1
            out.append(("r" if pat[i]=='-' else nn(n2,base+(1 if pat[i]=='X' else 0)))+str(L)+"".join(f" ^{L}" for _ in range(k-1))); i+=k
        return " ".join(out)+" q0"
    return f
def arpg(pat,base=4,v=6,d=1,e=5):
    def f(c):
        n,iv=ch(c); n2=n if n<8 else n-12; L=len(pat); out=[f"v{v} @{d} E{e}"]
        for p in pat: out.append("r%d"%L if p=='-' else nn(n2+{'0':0,'1':iv[1],'2':iv[2],'3':12,'4':12+iv[1],'5':12+iv[2]}[p],base)+str(L))
        return " ".join(out)
    return f
S={}
# ---- Title : "Return of the Balloon Dragon" --------------------------------------------------
c="C G Am F C G F G  C G Am F Dm G C C  F G Em Am F G C G  Ab Bb C C Ab Bb G G"
mel="""o5 v12 @2 E4 l8 g4. e c4 d e | d4. <b g2> | c4. <a >c4 e4 | f4 e d c4 <a4> | g4. e c4 d e | d4. g b4 >d4< | a4. f a4 >c4 | <b2 g4 a b |
>c4. <g e4 g4 | b4. g d4 g4 | a4. e c4 e4 | f4 a4 >c4 <a4 | f4. d f4 a4 | g4 a b >d4 <b4 | >c2^4 <g4 | >c2 r2< |
@1 a4. a a g f a | b4. b b a g b | b4 g4 e4 g4 | a4. e c4 e4 | f4 a4 >c4. <a | b4 >d4 g4 f4 | e4. c <g4 >c4 | d2 <g2 |
@2 >c4. <g+ d+4 g+4 | >d4. <a+ f4 a+4 | >e4 c4 <g4 >c4 | e2^4 r4 | d+4. c <g+4 >c4 | f4. d <a+4 >d4 | g4 f4 d4 <b4 | >d2 <g a b >d< |"""
S["title"]=dict(bpm=138,p1=mel,p2=bars(c,arpg("0121012321210121",4,6,1,5)),tri=bars(c,bass("0-00o-0-0-00o-2-")),dr="[k-h-s-hkk-h-s-h-]15 k-h-s-hks-s-ssss [k-hhs-hkk-khs-ho]15 k-k-s-s-sssscccc".replace("cccc","c---"))
# ---- Higuera Hills : rock'n'roll twelve-bar -----------------------------------------------------
c="G7 G7 G7 G7 C7 C7 G7 G7 D7 C7 G7 D7  G7 C7 G7 G7 C7 C7 G7 E7 A7 D7 G7 D7  Em C G D Em C D D7"
mel="""o5 v12 @1 E4 l8 r d g b a g e d | g4. e d4 r4 | r d g b >c <b a g | b4. a g4 r4 | r e g >c <b a g e | a4. g e4 r4 | r d g b a g e d | g2 r4 d e |
f+ a >d <a f+ a >c <a | e g >c <g e g b- g | g b >d <b a g e d | g4 d4 d e f+ a |
@2 b >d r <b >d r <b g | >c e r c e r c <g | b >d r <b >d g d <b | g4 r4 g a b- b | >c <g e g >c e d c | <b- g e g b-4 g4 | b >d g d <b g d g | g+ b >e <b g+ b e4 |
c+ e a >c+ <a e c+ e | d f+ a >c <a f+ d f+ | g4 g a b4 >d4 | g4 <g4 r d e f+ |
@1 b4. g e4 g4 | >c4. <b a4 g4 | b g d g b >d <b g | a4. f+ d4 r4 | e g b >e d <b g b | >c <g e g >c e d c | <a f+ d f+ a >c <a f+ | >d4 <a4 f+4 d4 |"""
S["grass"]=dict(bpm=164,p1=mel,p2=bars(c,comp("-x-x-x-x-x-xx-x-",4,6,1,2)),tri=bars(c,bass("0.0.1.1.2.2.6.2.",2)),dr="[k-h-s-h-k-k-s-h-]11 k-h-s-hks-s-s-ss [k-h-s-h-k-k-s-h-]11 kkh-s-k-s-s-ssss [k-hhs-hhk-khs-hh]7 s-s-ssssk-s-c---")
# ---- Copperline Mine : sneaking funk ------------------------------------------------------------
c="Am Am F G Am Am F E  Dm Dm Am Am Bb Bb E E  Am C D F Am C E E"
mel="""o4 v12 @1 E4 l16 a8 r a >c8 <a g a8 r8 e8 g8 | a8 r a >c8 d c d+8 d c <a8 r8 | a8 r f a8 >c <a f8 r8 >c8 <a8 | b8 r g b8 >d <b g8 a8 b8 r8 | a8 r a >c8 <a g a8 r8 e8 g8 | a8 r a >c8 d c d+8 d c <a8 r8 | >f8 r e d8 c <a >c8 <a8 f8 a8 | g+8 r b >e8 d <b g+8 e8 r4 |
@2 >f4 d8 f8 a4 f8 d8 | e8 f e d8 <a8 >d4 r4 | e4 c8 e8 a4 e8 c8 | d8 e d c8 <a8 >c4 r4 | d4 <a+8 >d8 f4 d8 <a+8 | >d8 f d <a+8 f8 a+4 r4 | b8 g+8 e8 g+8 b8 >d8 <b8 g+8 | e8 e8 f+8 g+8 a8 b8 >c8 d8 |
@0 e8 r c <a8 >c e e8 d8 c8 <a8 | g8 r >c e8 c <g >c8 e8 g8 e8 | f+8 r d <a8 >d f+ a8 f+8 d8 <a8 | >f8 r c <a8 >c f a8 f8 c8 <a8 | >e8 r c <a8 >c e a8 e8 c8 <a8 | >g8 r e c8 e g >c8 <g8 e8 c8 | <b8 >d8 <g+8 b8 e8 g+8 b8 >d8 | e8 d8 <b8 g+8 e8 r8 r4 |"""
S["mine"]=dict(bpm=126,p1=mel,p2=bars(c,comp("--x--x----x-x---",4,6,0,2)),tri=bars(c,bass("0-0--00-o-0--0s-",2)),dr="[k-hhs-hkh-khs-h-]7 k-hhs-hks-s-tttt [k-h-s-hkk-k-s-ho]7 t-t-s-s-k-k-ssss [khhks-hkhkkhs-ho]7 k-k-s-s-t-t-c---")
# ---- Frostbell Peaks : music-box waltz feel in 4 ------------------------------------------------
c="E B C#m A E B A B  C#m A E B C#m A B B  A B Gbm C#m A B E B".replace("C#m","Dbm").replace("Gbm","Gbm")
mel="""o5 v11 @2 E4 l8 g+4 b4 e4 g+ a | b4. f+ d+2 | e4 g+4 c+4 e f+ | e4. c+ <a2> | g+4 b4 >e4 d+ c+ | <b4. f+ b2 | a4 g+ f+ e4 c+4 | d+2 f+4 r4 |
@1 e4. c+ <g+4 >c+4 | c+4. <a e4 a4 | >e4. <b g+4 b4 | b4. f+ d+4 f+4 | >e4 g+4 c+4 e4 | c+4 e4 <a4 >c+4 | d+4. e f+4 a4 | b2^4 r4 |
@2 >c+4 <a4 e4 a4 | b4 f+4 d+4 f+4 | a4 f+ g+ a4 >c+4 | <g+4. e c+2 | c+ e a >c+ <a e c+ e | d+ f+ b >d+ <b f+ d+ f+ | e g+ b >e <b g+ e4 | f+2 r2 |"""
S["ice"]=dict(bpm=124,p1=mel,p2=bars(c,arpg("0121232101212321",5,5,1,5)),tri=bars(c,bass("0...2...o...2.0.",2)),dr="[k---h---s---h-h-]7 k---h---s-h-s-h- [k-h-h-h-s-h-h-ho]7 k---s---s-s-s-s- [k-h-h-k-s-h-h-ho]7 k-h-s-h-s-s-c---")
# ---- Tempura Keep : driving march ----------------------------------------------------------------
c="Dm Dm Bb C Dm Dm Gm A  Dm C Bb A Dm C Bb A  Gm Dm A Dm Gm Dm E A"
mel="""o5 v12 @1 E4 l8 d4 d16 e16 f d4 <a4 | >d16 e16 f16 g16 a4 f4 d4 | d4 <a+16 >c16 d <a+4 f4 | >c4 e16 f16 g e4 c4 | d4 d16 e16 f d4 <a4 | >a4 g f e4 f d | <a+4 >d g d4 <a+4 | >c+4 e a e4 c+4 |
@2 f4. e d <a >d f | e4. d c <g >c e | d4. c <a+ f a+ >d | c+4. <b a >c+ e a | f4 a >d <a4 f4 | e4 g >c <g4 e4 | d4 f a+ f4 d4 | e4 a >c+ <a4 e4 |
@1 o4 >d <a+ g a+ >d4 g4 | f d <a >d f4 a4 | <c+ e a >c+ e4 g4 | f4 e4 d4 r4 | d <a+ g a+ >d4 g4 | a f d f a4 >d4 | <b g+ e g+ b4 >d4 | c+4 <a4 e4 a4 |"""
S["keep"]=dict(bpm=158,p1=mel,p2=bars(c,arpg("0212021203230212",4,6,0,2)),tri=bars(c,bass("0-000-000-00o-2-",2)),dr="[k-hhs-hhk-kks-hh]7 k-s-k-s-ssssttt- [k-khs-hkk-khs-hk]7 s-ssk-ssk-k-ssss [kkhks-hkkkhks-ho]7 t-t-s-s-ssssc---")
# ---- Hidden Temple -------------------------------------------------------------------------------
c="Em F Em F Em F G F  Am Bb Am Bb Gm F E E"
mel="""o5 v10 @0 E3 l8 e2 r4 f e | f4. e c2 | e2 r4 g a | b-4 a4 f2 | b4. a g4 e4 | f4 a4 >c4 <a4 | b4 g4 d4 g4 | a4. f c2 |
a4. e >c4 <b4 | a+4. f >d4 c4< | a4 b >c e4 c4 | d4. c <a+2 | a+4 g4 d4 g4 | a4. g f4 c4 | e2 g+2 | b2^4 r4 |"""
S["temple"]=dict(bpm=104,p1=mel,p2=bars(c,arpg("0-2-3-2-1-2-3-2-",4,6,2,5)),tri=bars(c,bass("0.....2.o...2...",2)),dr="[k-----t-----t-h-]7 k-----t---t-t-t- [k--h--t--h--t-h-]7 k-----t---s-c---")
# ---- King Ribbit ---------------------------------------------------------------------------------
c="Em Em F F Em Em Gb B  Am Am Em Em F Gb G B"
mel="""o5 v13 @1 E4 l16 e8 e e d+8 e8 g8 e8 b8 e8 | e8 e e d+8 e8 a+8 a8 g8 e8 | f8 f f e8 f8 a8 f8 >c8 <f8 | f8 a8 >c8 d+8 c8 <a8 f8 d+8 | e8 e e d+8 e8 g8 e8 b8 e8 | e8 g8 b8 >e8 d8 <b8 g8 e8 | f+8 a+8 >c+8 f+8 e8 c+8 <a+8 f+8 | b8 a8 f+8 d+8 <b8 >d+8 f+8 a8 |
@2 >c4 <a8 >c8 e4 c8 <a8 | g+8 a8 b8 >c8 d8 c8 <b8 a8 | b4 g8 b8 >e4 <b8 g8 | f+8 g8 a8 b8 >c8 <b8 a8 g8 | a4 f8 a8 >c4 <a8 f8 | a+4 f+8 a+8 >c+4 <a+8 f+8 | b4 g8 b8 >d4 <b8 g8 | >d+8 <b8 f+8 d+8 b8 b8 b4 |"""
S["boss"]=dict(bpm=172,p1=mel,p2=bars(c,comp("x-xx-xx-x-xx-xx-",4,7,0,2)),tri=bars(c,bass("00o000o000o00ols".replace("s","0"),2)),dr="[k-h-s-hkk-khs-hk]7 ssssk-k-ssssk-k- [k-khs-kkk-khs-kk]7 s-s-s-s-ssssssss")
# ---- World map -----------------------------------------------------------------------------------
c="F C Dm Bb F C Bb C  Dm Am Bb F Gm C F C"
mel="""o5 v11 @2 E4 l8 c4 f a g4 f4 | e4. g c2 | d4 f a >c4 <a4 | a+4. a f2 | c4 f a >c4 d4 | c4. <g e4 g4 | a+ a g f g4 a4 | g2^4 r4 |
@1 a4. f d4 f4 | e4. c <a4 >c4 | d4 f a+ a4 g4 | a4. f c4 f4 | g4. a a+4 >d4 | c4 <a+4 g4 e4 | f4 a4 >c4 <a4 | g4 e4 c4 r4 |"""
S["map"]=dict(bpm=122,p1=mel,p2=bars(c,comp("--x---x---x-x---",4,6,1,2)),tri=bars(c,bass("0..0..2.0..0o.2.",2)),dr="[k--hs-h-k-khs-h-]15 k--hs-h-s-s-ssss")
# ---- Editor : "Blueprints" -----------------------------------------------------------------------
c="C Am Dm G C Am F G  Em Am Dm G Em A7 D7 G"
mel="""o5 v10 @1 E2 l8 e r g r e c r <a> | c r e r a4 g4 | f r a r f d r <b> | d r g r b4 a4 | g e r c e g r e | a e r c e a r >c< | a f c f a4 >c4 | <b g d g b4 r4 |
@0 g b r g e g r e | c e r a >c4 <a4 | f a r f d f r d | b g r d g4 r4 | g b >e <b g b g e | c+ e a e c+ e g e | f+ a >c <a f+ d f+ a | g4 d4 g r r4 |"""
S["editor"]=dict(bpm=132,p1=mel,p2=bars(c,comp("x--x--x-x--x-x--",4,5,2,2)),tri=bars(c,bass("0--0--2-o--0--2-",2)),dr="[k--ht-h-k-tht-h-]15 k--ht-h-t-t-s-s-")
# ---- Demo complete / credits ----------------------------------------------------------------------
c="C Em F G C Em F G  Am Em F C Dm G C G  F G Em Am Dm G C C"
mel="""o5 v12 @2 E4 l8 e4. f g4 >c4 | <b4. g e2 | f4. g a4 >c4 | <b4. a g2 | >c4. <b g4 e4 | g4. e <b4 >e4 | a4. g f4 a4 | g2^4 r4 |
@1 >c4. <b a4 e4 | g4. f+ e4 <b4 | >f4. a >c4 <a4 | g4. e c2 | f4. e d4 f4 | g4. a b4 >d4 | c2 <g4 e4 | d2 g2 |
@2 a4. f >c4 <a4 | b4. g >d4 <b4 | >e4. d <b4 g4 | >c4. <b a4 e4 | f4 a4 >d4 c4 | <b4 >d4 g4 f4 | e4 c4 <g4 >e4 | c2^4 r4 |"""
S["credits"]=dict(bpm=116,p1=mel,p2=bars(c,arpg("01232123",4,7,1,4)),tri=bars(c,bass("0.0.2.0.o.0.2.0.",2)),dr="[k---s--kk-k-s---]7 k---s--ks-s-ssss [k-h-s-hkk-khs-h-]15 k-k-s-s-c-------")
J={}
J["clear"]=dict(bpm=168,p1="o5 v13 @2 E4 l8 c e g >c4 <g >c e | g2^4 r4 |",p2="o4 v9 @1 E4 l8 g >c e g4 e g >c | o4 q047 >c2^4 r4 q0 |",tri="o3 l8 c c g c4 g c g | c2^4 r4 |",dr="k-k-k-s-k-k-s-s-c---------------")
J["secret"]=dict(bpm=176,p1="o5 v13 @1 E4 l8 e g+ b >d+ e4 <b >e | g+2^4 r4 |",p2="o5 v8 @1 E4 l8 c+ e g+ b >c+4 <g+ >c+ | o4 q047 >e2^4 r4 q0 |",tri="o3 l8 a a >e <a b4 b b | >e2^4 r4 |",dr="k-k-k-s-k-k-s-s-c---------------")
J["die"]=dict(bpm=150,p1="o5 v13 @2 E4 l16 b a+ a g+ g f+ f e d+8 d8 c+8 c8 |",p2="o4 v9 @1 E4 l16 g f+ f e d+ d c+ c <b8 a+8 a8 g+8 |",tri="o3 l8 e d+ d c+ c <b a+ a |",dr="s---s---s-s-t-t-")
J["gameover"]=dict(bpm=104,p1="o5 v12 @2 E4 l8 e4. d c4 <b4 | a4. g+ a2 |",p2="o4 v8 @1 E4 l8 a4. g+ a4 e4 | c4. <b >c2 |",tri="o3 l4 a e a g+ | a e <a2 |",dr="k---s---k---s---k---s---c-------")
J["power"]=dict(bpm=200,p1="o4 v12 @1 E4 l16 g b >d g a >d f+ a b >d g8^4 |",p2="o4 v8 @2 E4 l16 d g b >d <a >d f+ a g b >d8^4 |",tri="o3 l8 g g a a g >g4. |",dr="k---k---s-------")
