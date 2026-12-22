"""Renders every song (ogg) and sound effect (wav). Usage: gen_audio.py [assets/audio]"""
import sys, os, wave
from concurrent.futures import ProcessPoolExecutor
from apu import *
import songs
OUT=sys.argv[1] if len(sys.argv)>1 else "assets/audio"
def do_song(a):
    n,d,loop=a; import soundfile as sf
    x=song(n,d["bpm"],d["p1"],d["p2"],d["tri"],d["dr"],loop); pk=float(np.abs(x).max()); x=x*(.72/pk)
    if not loop: x=np.concatenate([x,np.zeros(SR//10,np.float32)])
    with sf.SoundFile(f"{OUT}/music/{n}.ogg","w",SR,1,format="OGG",subtype="VORBIS") as f:   # chunked: libsndfile overflows its stack on long writes
        for i in range(0,len(x),4096): f.write(x[i:i+4096])
    return f"{n:9s} {len(x)/SR:5.1f}s peak {pk:.2f}"
# ---- effects: frames of (pulse midi, vol, duty) and (noise period, vol[, short])
def sweep(a,b,n,v0=13,v1=2,duty=2,curve=1.0,arp=None):
    k=np.arange(n)/max(n-1,1); m=a+(b-a)*k**curve
    if arp: m=m+np.array(arp)[np.arange(n)%len(arp)]
    return m,np.round(v0+(v1-v0)*k),np.full(n,DUTY[duty])
def seq(notes,fl=3,v=12,duty=2,tail=8):
    m=[];vv=[]
    for i,x in enumerate(notes):
        L=fl if i<len(notes)-1 else fl+tail
        for k in range(L): m.append(x if x else 0); vv.append(0 if not x else max(v-int(k*(v/(L+1))) if i==len(notes)-1 else v-k,1))
    return np.array(m,float),np.array(vv,float),np.full(len(m),DUTY[duty])
def nz(p0,p1,n,v0=12,v1=0,short=False):
    k=np.arange(n)/max(n-1,1); return np.round(p0+(p1-p0)*k),np.round(v0+(v1-v0)*k),short
def sfx(n,p=None,p2=None,z=None,t=None):
    L=max([len(q[0]) for q in(p,p2,z,t) if q is not None])+1
    pad=lambda a:np.concatenate([a,np.zeros(L-len(a))])
    zero=np.zeros(L*(FS//FR)); A=B=N=zero; T=zero+7.5
    if p: A=pulse(hz(pad(p[0])),pad(p[1]),pad(p[2]))
    if p2: B=pulse(hz(pad(p2[0])),pad(p2[1]),pad(p2[2]))
    if z: N=noise(pad(z[0]),pad(z[1]),z[2])
    if t: T=triangle(hz(pad(t[0])),pad(t[1]))
    x=finish(mix(A,B,T,N,zero),1.5,False); x=np.clip(x,-.95,.95); x[-200:]*=np.linspace(1,0,200)
    with wave.open(f"{OUT}/sfx/{n}.wav","wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x*32767).astype('<i2').tobytes())
def effects():
    sfx("jump",sweep(62,81,11,12,3,2,.7)); sfx("double_jump",sweep(69,88,12,12,2,1,.6),sweep(74,93,12,6,1,0,.6))
    sfx("homing",sweep(90,62,14,13,4,0,.6),z=nz(3,8,12,7,0)); sfx("lock",seq([88,95],2,7,0,3))
    sfx("attack",sweep(70,55,6,9,2,1),z=nz(4,9,7,10,0)); sfx("dash",sweep(48,84,14,10,3,0),z=nz(9,2,18,13,0)); sfx("charge",sweep(50,74,30,4,12,1,1.4,[0,7,12]))
    sfx("blast",sweep(60,36,16,12,0,2),z=nz(8,13,22,15,0)); sfx("hit",sweep(64,45,7,13,2,2),z=nz(6,11,8,14,0)); sfx("stomp",sweep(52,76,9,13,3,2),z=nz(8,12,6,12,0))
    sfx("coin",seq([83,88],4,11,2,14)); sfx("key",seq([76,81,85,88],4,12,1,16),seq([64,69,73,76],4,7,2,16)); sfx("relic",seq([72,76,79,84,88,91],4,12,1,22),seq([60,64,67,72,76,79],4,8,2,22))
    sfx("heart",seq([72,79,84],4,11,2,10)); sfx("oneup",seq([76,79,88,84,86,91],5,12,2,14)); sfx("powerup",seq([60,64,67,72,67,72,76,79,84],3,12,1,14),seq([48,52,55,60,55,60,64,67,72],3,8,2,14)); sfx("powerdown",seq([76,72,68,64,60,56],4,12,1,6))
    sfx("spring",sweep(52,86,16,13,3,1,.5,[0,0,12,12])); sfx("lantern",seq([79,86],3,11,0,6),z=nz(5,8,5,8,0))
    sfx("door",sweep(45,57,16,10,3,2),z=nz(12,9,18,9,0)); sfx("locked",seq([48,0,46],4,12,1,5)); sfx("unlock",seq([60,0,67,72,79],3,12,1,10),z=nz(4,4,3,9,0))
    sfx("switch",seq([67,55],3,13,2,4),z=nz(5,5,4,10,0)); sfx("gate",sweep(33,38,30,11,4,1,1,[0,1]),z=nz(13,10,30,10,2)); sfx("checkpoint",seq([67,71,74,79],5,12,2,18),seq([55,59,62,67],5,8,1,18))
    sfx("break",sweep(50,30,12,12,0,3),z=nz(9,14,20,15,0)); sfx("burn",z=nz(6,11,30,13,0)); sfx("freeze",seq([96,91,98,93,100],3,9,0,12)); sfx("splash",z=nz(3,10,22,13,0),t=sweep(60,40,12,15,0))
    sfx("hurt",sweep(72,48,16,14,3,1,1,[0,6]),z=nz(8,12,8,10,0)); sfx("land",z=nz(11,13,4,7,0),t=sweep(45,36,4,15,0)); sfx("enemy_die",sweep(79,43,18,13,1,1,.8,[0,12]),z=nz(5,12,16,12,0))
    sfx("shoot",sweep(76,64,8,10,2,0),z=nz(5,8,5,8,0)); sfx("fire",sweep(55,43,12,10,1,2),z=nz(5,10,16,13,0)); sfx("crumble",z=nz(12,14,24,11,0)); sfx("thud",sweep(40,28,10,14,0,2),z=nz(13,15,14,15,0))
    sfx("roll",z=nz(13,14,14,9,3)); sfx("flame",z=nz(8,6,22,10,2)); sfx("spikes",sweep(88,94,5,9,3,0),z=nz(2,3,6,9,0,True)); sfx("belt",sweep(60,72,10,8,2,1)); sfx("boost",sweep(57,93,18,13,3,1,.6,[0,7]),z=nz(9,3,16,9,0))
    sfx("cart",z=nz(10,12,6,8,2,True)); sfx("alert",seq([84,0,84],3,12,0,4)); sfx("wind",z=nz(7,4,26,6,2))
    sfx("ui_move",seq([79],2,8,1,2)); sfx("ui_accept",seq([76,83],3,10,1,6)); sfx("ui_cancel",seq([72,64],3,10,1,4)); sfx("ui_error",seq([50,0,50],3,11,2,4)); sfx("pause",seq([76,72,76,72],4,11,2,4))
    sfx("place",seq([72],2,11,2,4)); sfx("erase",sweep(64,52,5,10,2,1),z=nz(7,9,4,6,0)); sfx("tally",seq([91],1,8,1,2)); sfx("text",seq([67],1,6,0,1)); sfx("save",seq([72,76,79,84],3,10,1,8))
    sfx("boss_hit",sweep(60,36,14,15,3,2,1,[0,5]),z=nz(9,12,14,15,0)); sfx("boss_roar",sweep(38,31,40,15,3,1,1,[0,1,0,-1]),z=nz(12,14,40,12,2)); sfx("tongue",sweep(50,80,9,12,3,3)); sfx("respawn",sweep(60,84,20,3,11,2,1,[0,4,7]))
    return "sfx ok"
def job(a): return effects() if a=="sfx" else do_song(a)
if __name__=="__main__":
    os.makedirs(OUT+"/music",exist_ok=True); os.makedirs(OUT+"/sfx",exist_ok=True)
    jobs=["sfx"]+[(n,d,True) for n,d in songs.S.items()]+[(n,d,False) for n,d in songs.J.items()]
    with ProcessPoolExecutor(max_workers=min(6,max(1,(os.cpu_count() or 2)-2))) as ex:
        for r in ex.map(job,jobs): print(r)
