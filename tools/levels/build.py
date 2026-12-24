"""Writes the four campaign levels, the world map and campaign.json, and checks that all of them can be completed.
Run from the project folder:  python tools/levels/build.py
Levels edited in the in-game editor are plain JSON in data/levels; running this script overwrites them."""
import json, sys
from multiprocessing import Pool
from kit import *

def higuera():
    r=Room('meadow','Checker Meadow',52,38)
    r.fill(2,8,14,4,3).fill(4,4,8,4,5).fill(2,12,14,12,1).fill(11,10,3,2,2)
    r.fill(16,13,4,10,1,WATER).fill(16,17,4,2,1,PATH)
    r.fill(20,4,12,6,3).fill(20,10,12,14,1).fill(28,3,4,2,6); r.ramp(24,13,N,3,1,2)
    r.tile(20,17,9,2,PATH); r.tile(2,17,14,2,PATH); r.tile(29,16,1,4,DASH+E); r.tile(30,16,2,4,PATH)
    r.fill(36,10,14,14,1).fill(38,4,12,6,5).fill(36,3,2,2,5).fill(42,3,5,2,8); r.ramp(36,12,N,2,1,4)
    r.fill(50,15,2,7,4); r.tile(36,17,13,2,PATH)
    r.put('start',4,18)
    r.put('sign',8,15,text="WELCOME BACK, HELIO! RUN WITH {MOVE}, JUMP WITH {JUMP}. JUMP AGAIN IN THE AIR FOR EXTRA HEIGHT.")
    r.put('sign',5,13,text="WHITE SALT SHOWS HOW HIGH THE WATER ONCE STOOD. YOU CAN JUMP THERE! PURPLE NIGHTWEED ONLY GROWS OUT OF REACH.")
    r.put('sign',14,15,text="DEEP WATER! YOU CAN SWIM, BUT NOT FOR LONG.")
    r.put('sign',22,20,text="{JUMP} NEAR AN ENEMY, THEN {JUMP} AGAIN TO HOME IN ON IT! OR PUNCH IT WITH {ATTACK}.")
    r.put('sign',48,20,text="SOMETHING HUMS BEHIND THIS DOOR. IT NEEDS A KEY. BURROWS HIDE ALL SORTS OF THINGS...")
    r.put('relic',5,5,index=1); r.put('tree',10,5); r.put('tree',3,9); r.put('bush',14,9); r.put('bush',2,22); r.put('palm',14,22)
    r.coins(7,18,13,18,4); r.coins(6,9,9,9,3); r.coins(17,17,18,17,2)
    r.many('nibbler',(25,20),(29,13)); r.put('hopper',22,7)
    r.coins(21,17,27,17,4); r.coins(25,12,25,8,3); r.ring(27,7); r.coins(32,17,35,17,4,arc=1,z=1)
    r.put('door',29,5,pair=2,face=S); r.put('mushroom',21,5); r.put('tree',21,23); r.put('barrel',31,12); r.put('barrel',30,11)
    r.put('itembox',23,16,holds='heart')
    r.put('checkpoint',38,21); r.put('nibbler',42,15); r.put('nibbler',45,20); r.put('spitter',48,11)
    r.put('spring',42,11,power=2,aim='up'); r.coins(39,17,46,17,4); r.coins(36,11,36,5,4); r.put('hopper',47,7); r.ring(40,7)
    r.put('door',44,5,pair=1,face=S); r.put('door',49,18,pair=3,face=W,locked=True); r.many('tree',(49,4),(39,4),(37,23)); r.put('bush',47,23)

    r.fill(6,32,6,4,1); r.put('sign',12,22,text="A TREASURE ISLE! RUN, JUMP, JUMP AGAIN, THEN DASH IN THE AIR WITH {DASH} TO REACH IT.")        # needs the air dash
    r.coins(8,24,8,31,5,arc=2,z=2); r.bonus('itembox',7,34,holds='oneup'); r.ring(9,34); r.put('spring',11,32,power=3,aim='up-right')
    r.put('bolted',43,22); r.put('sign',42,20,text="BOLTED CRATES TAKE TWO HEROES! RUN APART TO STRETCH THE BAND. WHOEVER LETS GO FIRST IS SHOT ACROSS!")

    b=Room('burrow','Old Burrow',34,24,theme='mine')
    b.fill(2,13,2,7,4).fill(4,10,12,3,4).fill(4,13,12,7,1).fill(16,16,4,2,1,CRUMBLE).fill(20,12,10,8,1).fill(24,8,6,4,2).fill(24,4,6,4,3).fill(10,4,3,3,4)
    b.put('door',4,16,pair=2,face=E); b.put('nibbler',11,16); b.many('barrel',(8,13),(9,13),(14,19)); b.put('lamp',6,13); b.put('lamp',22,12)
    b.coins(7,17,13,17,4); b.coins(16,16,19,16,3); b.many('hopper',(25,14),(23,18)); b.put('key',27,5); b.ring(27,5); b.many('crystal',(29,4),(25,4),(29,19))
    b.put('sign',26,9,text="LANTERNS! JUMP, THEN KEEP PRESSING {JUMP} TO HOME FROM ONE TO THE NEXT.")
    b.put('lantern',21,6,z=4); b.put('lantern',17,6,z=4); b.put('relic',11,5,index=2); b.coins(28,14,28,18,3)

    h=Room('hollow','Serpent Hollow',42,24,theme='temple')
    h.fill(1,8,2,9,5).fill(3,8,9,9,1).fill(12,5,8,12,5).fill(14,1,3,3,8).fill(28,6,11,11,4).fill(28,4,11,2,7)
    h.put('door',3,12,pair=3,face=E); h.put('form',7,12,form='serpent'); h.put('sign',9,10,text="THE SERPENT LEAPS HIGH AND GLIDES WHILE YOU HOLD {JUMP}.")
    h.many('pillar',(4,8),(10,8),(4,16),(28,6),(38,6),(28,16)); h.many('torch',(12,5),(12,16)); h.coins(12,11,18,11,4); h.coins(20,11,27,11,6,arc=1,z=5)
    h.put('relic',15,2,index=3); h.many('buzzfly',(23,8),(25,14)); h.many('hopper',(32,8),(32,14)); h.put('goal',36,11,exit='secret'); h.ring(32,11)

    c=Room('rise','Windmill Rise',38,44)
    c.fill(1,33,2,10,4).fill(3,34,14,8,1).fill(10,22,10,8,3).fill(28,22,8,8,3).fill(28,16,8,6,5).fill(10,14,8,7,6).fill(10,4,17,8,8).fill(8,2,20,2,10).fill(8,4,2,8,9)
    c.fill(10,30,10,4,1); c.ramp(12,33,N,4,1,2)
    c.tile(3,37,9,2,PATH); c.tile(12,34,4,5,PATH); c.tile(10,25,10,2,PATH)
    c.put('door',3,38,pair=1,face=E); c.put('nibbler',10,36); c.put('nibbler',18,31); c.coins(6,38,14,38,5); c.coins(13,33,13,28,4); c.many('tree',(4,35),(16,41)); c.put('bush',19,33)
    c.put('spikeback',13,24,face=E); c.put('sign',11,28,text="SPIKEBACKS POP THEIR SPIKES WHEN YOU JUMP. WAIT, OR DASH INTO THEM WITH {DASH}!")
    c.put('platform',20,25,size=2,dx=6,z=3,speed=5); c.coins(21,25,26,25,3,z=4); c.put('tree',19,22); c.put('palm',19,29)
    c.put('checkpoint',31,28); c.put('itembox',34,26,holds='oneup'); c.put('spitter',34,18); c.put('nibbler',31,24); c.coins(30,23,30,18,4)
    c.put('lantern',25,18,z=7); c.put('lantern',21,18,z=7); c.put('buzzfly',23,15); c.coins(12,17,16,17,3); c.put('hopper',13,18); c.put('tree',10,14)
    c.put('hopper',14,7); c.put('nibbler',18,9); c.coins(12,8,21,8,6); c.put('goal',24,7,exit='normal'); c.many('tree',(11,4),(17,4)); c.put('bush',20,4); c.many('palm',(26,4),(26,11)); c.put('form',16,10,form='serpent')
    return Level('higuera_hills','Higuera Hills','grass',[r,b,h,c])

def copperline():
    y=Room('yard','Station Yard',36,32)
    y.fill(2,6,20,6,3).fill(2,12,20,14,1).fill(16,4,5,2,6).fill(2,4,5,2,6); y.ramp(9,15,N,3,1,2)
    y.fill(22,15,10,7,1).fill(22,8,10,7,7).fill(32,15,2,7,4).fill(25,11,3,4,1)
    y.tile(2,19,20,2,PATH); y.tile(22,18,10,2,PATH)
    y.put('start',4,20); y.put('sign',7,18,text="COPPERLINE STATION. ALL CARTS LEAVE FROM THE FAR DOOR."); y.many('barrel',(3,13),(4,13),(3,14),(20,24),(19,24))
    y.many('lamp',(6,16),(16,16),(12,24)); y.put('nibbler',12,20); y.put('spikeback',16,22,face=W); y.put('crusher',18,19); y.coins(8,20,16,20,5)
    y.put('door',18,6,pair=2,face=S); y.put('hopper',14,8); y.coins(10,14,10,10,3); y.ring(13,9); y.put('door',4,6,pair=5,face=S); y.put('crystal',21,6)
    y.many('cracked',(25,14),(26,14),(27,14),tall=3); y.put('door',26,11,pair=4,face=S,secret=True); y.coins(25,12,27,12,3)
    y.put('boulder',23,15,face=S,every=3); y.put('checkpoint',29,20); y.put('door',31,18,pair=1,face=W); y.coins(25,18,28,18,3); y.put('itembox',14,17,holds='coin'); y.put('bolted',8,23,holds='heart')

    f=Room('flooded','Flooded Cut',34,28)
    f.fill(1,16,2,8,4).fill(3,16,6,8,1).fill(9,8,16,16,1,WATER).fill(13,18,3,3,1).fill(18,14,3,3,2).fill(13,10,3,3,1).fill(25,8,6,11,2).fill(25,6,6,2,5).fill(12,6,3,2,5)
    f.put('door',3,19,pair=2,face=E); f.put('sign',6,17,text="THE PUMPS BROKE YEARS AGO. HOP ACROSS OR HOLD YOUR BREATH. {DASH} IN THE AIR GETS YOU FURTHER!"); f.put('hopper',14,19); f.coins(10,19,12,19,2); f.coins(16,17,17,16,2); f.ring(19,15)
    f.put('fan',14,11,power=5); f.put('relic',13,6,index=1); f.put('spitter',29,16); f.put('hopper',27,14); f.put('key',28,9); f.ring(28,9); f.put('buzzfly',21,11); f.many('crystal',(25,8),(30,8),(30,18)); f.put('heart',3,22)

    l=Room('line','The Long Rail',66,42)
    l.fill(1,26,2,8,8).fill(3,26,8,8,6); l.rail([(9,30),(20,30)],6); l.rail([(23,30),(30,30),(30,20)],6); l.rail([(30,16),(30,8),(38,8)],6); l.rail([(39,8),(46,8)],5); l.rail([(50,8),(56,8),(56,18)],4); l.rail([(56,22),(56,30)],3)
    l.fill(52,31,9,7,3).fill(61,31,2,7,6).fill(40,32,4,4,4)
    l.put('door',3,30,pair=1,face=E); l.put('sign',6,27,text="HOP IN! THE CART STEERS ITSELF. {JUMP} CLEARS THE GAPS."); l.put('cart',9,30,face=E,speed=13); l.put('checkpoint',5,32); l.many('lamp',(3,26),(10,33))
    l.coins(12,30,19,30,4); l.coins(21,30,22,30,2,z=8); l.coins(25,30,29,30,3); l.coins(30,27,30,22,3); l.coins(30,19,30,17,3,z=8); l.coins(30,14,30,10,3); l.coins(32,8,38,8,3); l.coins(41,8,45,8,3); l.coins(47,8,49,8,3,z=7); l.coins(56,10,56,16,3); l.coins(56,19,56,21,3,z=6); l.coins(56,24,56,29,3)
    l.many('nibbler',(26,30),(56,13)); l.put('hopper',34,8); l.put('door',60,34,pair=6,face=W); l.put('checkpoint',58,36); l.many('lamp',(52,37),(60,31))
    l.put('lantern',49,34,z=5); l.put('lantern',46,34,z=5); l.put('relic',41,33,index=2); l.put('oneup',42,34)

    d=Room('deep','Deep Works',46,42)
    d.fill(1,30,2,8,5).fill(3,30,10,8,1).fill(13,31,10,6,1).fill(23,28,10,10,1).fill(23,25,10,3,5).fill(33,31,11,5,1)
    d.tile(13,31,10,3,BELT+W); d.tile(13,34,10,3,BELT+E); d.fill(38,31,3,5,1,SPIKES)
    d.fill(3,26,3,4,5).fill(7,26,6,4,5).fill(6,26,1,4,1).fill(4,19,6,7,1).fill(4,17,6,2,5)
    d.put('door',3,34,pair=6,face=E); d.put('sign',9,36,text="THE CONVEYORS PULL. RIDE THE ONE THAT GOES YOUR WAY."); d.put('crusher',16,35); d.put('crusher',20,34); d.put('nibbler',9,33); d.coins(12,35,22,35,5); d.coins(13,32,22,32,4)
    d.put('knight',28,33,face=W); d.put('checkpoint',24,37); d.put('door',28,28,pair=7,face=S,locked=True); d.many('lamp',(24,28),(32,28)); d.put('barrel',31,37); d.put('barrel',32,37); d.put('form',30,28,form='time'); d.put('sign',31,30,text="HEAVY FEET? THE TIME STONE TURNS YOU BACK TO YOUR OLD SELF.")
    d.put('form',35,32,form='metal'); d.put('switch',35,35,ch=1); d.put('sign',34,31,text="METALSAUR: DASH THROUGH CRACKED ROCK WITH {DASH}. THE SWITCH OPENS A SHORTCUT TO THE YARD."); d.put('oneup',42,33); d.coins(41,32,43,32,2); d.coins(41,34,43,34,2)
    d.put('gate',6,28,ch=1,face=S); d.put('door',6,19,pair=5,face=S); d.ring(6,22); d.put('crystal',4,24); d.put('crystal',9,19)

    s=Room('shaft','Lift Shaft',30,42)
    s.fill(1,30,2,8,4).fill(3,30,8,8,1).fill(14,28,8,8,6).fill(10,14,14,10,8).fill(10,24,6,4,7).fill(20,24,2,4,7).fill(10,6,12,6,11).fill(8,4,14,2,13); s.ramp(16,27,N,4,6,2)
    s.put('door',3,34,pair=7,face=E); s.put('platform',11,32,size=2,z=1,dz=5,speed=4); s.coins(6,34,9,34,3); s.put('nibbler',7,32); s.put('lamp',4,30)
    s.put('checkpoint',20,34); s.coins(17,33,17,29,3); s.put('buzzfly',19,21); s.put('boulder',17,14,face=S,every=3); s.put('boulder',19,14,face=S,every=4); s.coins(18,27,18,24,3)
    s.put('spikeback',13,19,face=E); s.put('knight',21,18,face=W); s.put('fan',12,15,power=5); s.coins(12,15,12,15,1,z=3); s.put('hopper',13,9); s.put('goal',19,8,exit='normal'); s.many('lamp',(10,6),(21,6)); s.coins(12,8,17,8,4); s.put('itembox',21,22,holds='heart')

    v=Room('vault','Crystal Vault',26,24,theme='temple')
    v.fill(1,8,2,9,5).fill(3,9,6,7,1).fill(9,11,5,3,1,CRUMBLE).fill(14,7,8,11,2).fill(14,5,8,2,5)
    v.put('door',3,12,pair=4,face=E); v.many('crystal',(3,9),(8,9),(3,15),(14,7),(21,7),(14,17),(21,17)); v.coins(9,12,13,12,4); v.put('relic',17,8,index=3); v.put('goal',19,12,exit='secret'); v.put('hopper',17,15)
    return Level('copperline_mine','Copperline Mine','mine',[y,f,l,d,s,v])

def frostbell():
    a=Room('slopes','Frostbell Slopes',52,40)
    a.fill(2,20,14,6,10).fill(2,26,14,10,6).fill(8,22,2,4,6); a.ramp(21,28,W,6,3,3); a.fill(16,26,6,2,3).fill(16,34,6,2,3)
    a.fill(22,26,14,10,3,ICE).fill(39,24,9,12,3).fill(39,21,9,3,6).fill(48,26,2,8,6).fill(24,22,8,4,5)
    a.put('start',5,31); a.put('sign',7,29,text="ICE AHEAD! HOLD THE OTHER WAY TO BRAKE, OR JUST GO FASTER."); a.put('door',4,26,pair=4,face=S); a.many('iceblock',(8,25),(9,25),tall=3); a.put('relic',8,22,index=1); a.coins(8,24,9,24,2)
    a.many('pine',(3,34),(14,35),(14,27)); a.put('snowman',12,33); a.coins(12,30,20,30,5); a.many('nibbler',(27,29),(31,33)); a.put('spikeback',28,31,face=S); a.many('snowman',(24,27),(33,27)); a.coins(23,31,34,31,6); a.put('hopper',27,23); a.ring(30,24); a.put('oneup',25,23)
    a.coins(36,30,38,30,3,z=4); a.put('checkpoint',41,33); a.put('door',43,24,pair=1,face=S,locked=True); a.put('door',47,30,pair=2,face=W); a.put('spitter',40,25); a.put('sign',45,25,text="THE TOWER IS LOCKED. THE KEY SANK SOMEWHERE IN THE GROTTO."); a.many('pine',(47,35),(39,35)); a.coins(43,30,45,30,2)
    a.put('dashdust',15,30); a.put('bolted',43,33,holds='heart')

    g=Room('grotto','Echo Grotto',44,34)
    g.fill(1,21,2,9,5).fill(3,22,8,8,1).fill(11,6,22,24,1,WATER).fill(20,8,5,5,1).fill(26,18,4,4,2).fill(16,23,4,3,1).fill(33,5,8,7,2).fill(33,3,8,2,5).fill(19,6,7,2,4)
    g.put('door',3,26,pair=2,face=E); g.put('form',8,24,form='phocid'); g.put('sign',6,23,text="PHOCID SWIMS AS LONG AS IT LIKES. {ATTACK} FREEZES ENEMIES. PUSH THEM OR STAND ON THEM."); g.coins(12,25,15,25,3); g.put('hopper',17,24); g.coins(21,22,25,20,3); g.put('spitter',28,19); g.put('nibbler',27,21)
    g.coins(22,14,22,18,3); g.put('key',21,9); g.put('form',23,11,form='phocid'); g.put('buzzfly',17,14); g.put('buzzfly',28,12); g.coins(27,9,32,9,4); g.put('relic',37,7,index=2); g.put('form',34,10,form='phocid'); g.put('hopper',38,9); g.many('crystal',(40,5),(33,5),(20,8),(3,22),(3,29)); g.put('heart',29,18)

    g.fill(3,20,8,2,5); g.put('door',9,22,pair=5,face=S)
    i=Room('icehouse','The Ice House',24,20)
    i.fill(1,5,2,10,5).fill(3,6,9,9,1).fill(3,4,9,2,5).fill(12,5,2,5,5).fill(12,11,2,4,5).fill(12,10,2,1,1).fill(14,6,7,9,1).fill(14,4,7,2,5)
    i.put('door',3,10,pair=5,face=E); i.put('form',5,7,form='phocid'); i.put('sign',8,7,text="THIS SWITCH SPRINGS BACK! FREEZE AN ENEMY AND PUSH IT ON. ICE IS HEAVY.")
    i.many('nibbler',(9,13),(10,8)); i.put('hopper',5,13); i.put('switch',7,11,ch=2,hold=True); i.put('gate',12,10,ch=2,face=E); i.many('crystal',(3,14),(11,14),(20,6)); i.put('snowman',20,14)
    i.bonus('switch',15,10,ch=2); i.bonus('oneup',18,8); i.bonus('heart',18,12); i.ring(18,10); i.ring(18,10,2)

    t=Room('belfry','Frostbell Tower',42,46)
    t.fill(1,34,2,8,4).fill(3,34,12,8,1).fill(10,26,10,6,5).fill(28,24,9,8,5).fill(37,25,2,7,8).fill(28,18,9,6,7).fill(10,16,9,8,8).fill(8,6,12,8,12).fill(26,7,4,4,12).fill(6,4,16,2,14)
    t.tile(28,20,9,4,ICE); t.tile(10,18,9,4,ICE)
    t.put('door',3,38,pair=1,face=E); t.put('fan',12,35,power=5); t.put('sign',9,37,text="THE UPDRAFT WILL CARRY YOU. STEER WHILE YOU FLOAT!"); t.put('nibbler',8,35); t.coins(5,38,11,38,4); t.coins(12,33,12,33,1,z=4); t.many('pine',(4,41),(13,41))
    t.put('spikeback',14,28,face=E); t.coins(13,29,18,29,3); t.put('platform',20,28,size=2,dx=6,z=5,speed=5); t.coins(22,28,26,28,2,z=6); t.put('checkpoint',30,30); t.put('knight',33,27,face=W); t.put('door',36,29,pair=3,face=W); t.put('snowman',29,24); t.put('hopper',31,21); t.put('spitter',35,19); t.coins(29,21,34,21,3)
    t.put('lantern',25,20,z=9); t.put('lantern',22,20,z=9); t.put('buzzfly',23,23); t.put('spikeback',15,20,face=S); t.put('fan',12,17,power=5); t.coins(13,20,17,20,3); t.put('hopper',14,10); t.coins(10,9,14,9,3); t.put('goal',17,9,exit='normal'); t.many('pine',(9,7),(19,13)); t.put('torch',8,6)
    t.put('lantern',22,9,z=13); t.put('relic',27,8,index=3); t.coins(28,9,29,10,2)

    k=Room('hearth','Hearth Room',26,20,theme='keep')
    k.fill(1,5,2,10,5).fill(3,6,8,8,1).fill(11,5,3,5,5).fill(11,11,3,4,5).fill(11,10,3,1,1).fill(14,6,8,8,1).fill(22,5,2,10,5).fill(3,4,8,2,5).fill(14,4,8,2,5)
    k.put('door',3,10,pair=3,face=E); k.put('form',7,10,form='bush'); k.put('sign',8,7,text="FIRE BURNS BRAMBLES AND MELTS ICE. THIS WAY LEADS BACK TO THE START..."); k.put('bramble',12,10,tall=3); k.many('torch',(4,6),(10,6),(14,6),(21,6)); k.ring(17,10); k.put('heart',17,7); k.put('door',21,10,pair=4,face=W); k.put('itembox',19,8,holds='oneup')
    return Level('frostbell_peaks','Frostbell Peaks','ice',[a,g,i,t,k])

def tempura():
    a=Room('gate','Burning Gate',50,36)
    a.fill(2,22,12,10,2).fill(2,20,12,2,5).fill(14,26,5,2,2,CRUMBLE).fill(19,20,10,12,2).fill(20,15,4,4,6).fill(28,14,6,5,8).fill(28,12,6,2,11).fill(29,24,8,5,2).fill(37,20,9,12,2).fill(37,17,9,3,6).fill(46,22,2,8,6).fill(2,24,1,1,2)
    a.tile(3,26,11,2,PATH); a.tile(19,26,27,2,PATH)
    a.put('start',4,27); a.put('sign',7,24,text="TEMPURA KEEP. KING RIBBIT DRINKS EVERY RIVER DRY FOR HIS LORD."); a.many('torch',(3,22),(12,22),(19,21),(28,31)); a.many('banner',(6,22),(9,22)); a.coins(7,27,18,27,7)
    a.put('knight',25,27,face=W); a.put('nibbler',21,29); a.put('spring',22,20,power=2,aim='up'); a.put('relic',21,16,index=1); a.coins(20,24,27,24,4)
    a.put('flame',31,26,delay=0); a.put('flame',33,27,delay=2); a.put('flame',35,26,delay=4); a.put('flame',32,24,delay=1); a.coins(30,27,36,27,4)
    a.put('door',31,14,pair=5,face=S,secret=True); a.coins(29,17,32,17,3)
    a.put('checkpoint',39,30); a.put('door',41,20,pair=1,face=S,locked=True); a.put('door',45,26,pair=2,face=W); a.many('statue',(38,20),(44,20)); a.put('hopper',42,24); a.put('sign',39,22,text="ONLY THE KEY OF THE GRINDING HALLS OPENS THE SUN TOWER."); a.many('barrel',(44,31),(45,31))
    a.coins(29,30,36,30,6,arc=1,z=3); a.put('sign',26,30,text="FEELING BRAVE? JUMP TWICE AND DASH OVER THE GAP WITH {DASH}. NO FLAMES THERE!"); a.put('bolted',42,29,holds='oneup')

    h=Room('halls','Grinding Halls',42,46)
    h.fill(1,34,2,8,5).fill(3,34,8,8,1).fill(11,36,14,4,1).fill(25,32,10,10,1).fill(25,28,4,4,5).fill(30,28,5,4,5).fill(29,28,1,4,1).fill(24,16,12,12,1).fill(24,13,12,3,5).fill(6,17,8,9,1).fill(6,15,8,2,4)
    h.tile(11,36,14,4,BELT+E); h.tile(33,33,2,2,PATH)
    h.put('door',3,38,pair=2,face=E); h.put('sign',8,35,text="THE HALLS NEVER STOP GRINDING. WATCH THE SHADOWS!"); h.put('crusher',14,37); h.put('crusher',18,38); h.put('crusher',22,37); h.coins(12,38,24,38,6); h.many('torch',(4,34),(10,34)); h.put('knight',29,35,face=W); h.many('spiketrap',(31,37),(31,38),(31,39),(31,40),delay=0); h.put('switch',33,40,ch=1); h.put('checkpoint',26,41); h.put('barrel',34,32); h.coins(33,36,33,38,2)
    h.put('gate',29,30,ch=1,face=S); h.many('torch',(28,27),(30,27)); h.put('knight',28,21,face=S); h.put('spikeback',32,24,face=W); h.many('flame',(27,18),(33,18),delay=0); h.put('key',34,17); h.ring(30,21,2); h.put('door',30,16,pair=5,face=S,secret=True)
    h.put('platform',22,21,size=2,dx=-6,z=1,speed=5); h.coins(18,21,20,21,2,z=2); h.put('relic',8,19,index=2); h.put('spitter',7,22); h.put('hopper',11,20); h.put('heart',12,24); h.many('pillar',(6,17),(13,17),(6,25))

    t=Room('tower','Sun Tower',34,46)
    t.fill(1,34,2,8,4).fill(3,34,8,8,1).fill(16,34,8,8,2).fill(18,22,10,8,6).fill(3,20,6,10,7).fill(4,17,2,3,8,CRUMBLE).fill(4,14,2,3,9,CRUMBLE).fill(3,6,17,8,10).fill(12,3,9,3,13).fill(24,11,5,5,8)
    t.put('door',3,38,pair=1,face=E); t.put('spring',9,37,power=1,aim='down-right'); t.put('sign',7,35,text="THE ARROW SPRING THROWS YOU ACROSS. KEEP HOLDING FORWARD!"); t.coins(11,37,15,37,4,z=5); t.put('spikeback',20,38,face=E); t.put('spitter',22,35); t.put('heart',17,41); t.many('torch',(4,34),(16,34))
    t.put('platform',20,32,size=2,z=2,dz=4,speed=4); t.put('checkpoint',26,28); t.put('knight',22,25,face=E); t.many('buzzfly',(14,22),(24,20)); t.coins(20,27,25,27,3)
    t.put('lantern',15,25,z=8); t.put('lantern',12,25,z=8); t.coins(5,26,5,21,3); t.put('hopper',7,24); t.coins(4,18,4,15,2); t.coins(7,9,14,9,4); t.many('statue',(12,6),(19,6)); t.put('knight',11,10,face=W); t.put('door',16,6,pair=3,face=S); t.put('checkpoint',17,11); t.put('heart',18,12); t.put('relic',26,13,index=3); t.put('spring',24,12,power=2,aim='up-left'); t.many('torch',(14,6),(18,6)); t.put('rockdust',27,14)

    b=Room('throne','Throne of Ribbit',38,36)
    b.fill(2,14,2,9,5).fill(4,15,4,7,1).fill(8,8,20,20,1).fill(8,5,20,3,5)
    b.tile(9,17,18,3,PATH)
    b.put('door',4,18,pair=3,face=E); b.many('heart',(5,15),(5,21)); b.put('boss',20,18); b.put('goal',25,18,exit='normal'); b.many('pillar',(8,8),(27,8),(8,27),(27,27)); b.many('torch',(12,8),(23,8)); b.many('banner',(15,8),(20,8)); b.many('barrel',(9,9),(26,9),(9,26),(26,26))
    return Level('tempura_keep','Tempura Keep','keep',[a,h,t,b])

def world():
    m=Room('map','The Isles',44,34)
    m.fill(4,16,16,12,1).fill(6,12,12,4,1).fill(5,17,5,4,2).fill(6,12,6,3,2)                 # home meadow
    m.fill(20,18,10,9,1).fill(22,15,8,3,3).fill(24,14,5,3,4)                                   # copper hills
    m.fill(14,4,14,8,2,ICE).fill(16,2,10,3,4,ICE).fill(18,1,5,2,6,ICE)                          # frost ridge
    m.fill(32,8,9,10,2).fill(33,7,7,2,4).fill(34,6,5,2,6)                                       # the keep
    m.fill(6,29,9,4,2,PATH).fill(6,29,3,2,4,PATH).fill(13,29,2,1,3,PATH)                          # Fort Omoa, in the sea
    m.many('tree',(7,13),(9,12),(15,13),(5,18),(17,26),(5,26)); m.many('bush',(12,26),(16,17),(8,25)); m.many('palm',(18,27),(27,26)); m.put('mushroom',14,25)
    m.many('rock',(22,25),(28,24)); m.many('crystal',(23,16),(28,16)); m.put('barrel',21,19); m.put('lamp',26,18)
    m.many('pine',(15,5),(17,10),(26,5),(25,10)); m.many('snowman',(16,8),(22,5)); m.many('torch',(34,9),(39,9)); m.many('statue',(33,16),(40,16)); m.put('banner',36,8); m.put('banner',7,30); m.many('torch',(9,30),(13,30))
    return Level('world_map','The Isles','grass',[m],music='map')

CAMPAIGN=[
 dict(id='higuera_hills',title='Higuera Hills',blurb='ROLLING HILLS AND A HUMMING DOOR',node=[10,22],next='copperline_mine',secret_next='frostbell_peaks',path=[(10,22),(24,22)],secret_path=[(10,22),(12,22),(12,8),(20,8)]),
 dict(id='copperline_mine',title='Copperline Mine',blurb='THE LAST CART HAS NOT LEFT YET',node=[24,22],next='frostbell_peaks',secret_next='tempura_keep',path=[(24,22),(24,19),(20,19),(20,8)],secret_path=[(24,22),(36,22),(36,13)]),
 dict(id='frostbell_peaks',title='Frostbell Peaks',blurb='SLIPPERY ALL THE WAY UP',node=[20,8],next='tempura_keep',secret_next='',path=[(20,8),(30,8),(30,13),(36,13)],secret_path=[]),
 dict(id='tempura_keep',title='Tempura Keep',blurb='SOMETHING CROAKS ON THE THRONE',node=[36,13],next='',secret_next='',path=[],secret_path=[]),
]
# Flying levels: always open, always to be flown again. The path leads to the level they come before.
FLIGHTS=[dict(id='omoa_skies',title='Omoa Skies',blurb='HOW LIEN FLEW INTO A TRAP',node=[10,31],next='higuera_hills',path=[(10,31),(10,22)])]
def cells(p):
    out=[]
    for (a,b),(c,d) in zip(p,p[1:]):
        n=max(abs(c-a),abs(d-b))
        for k in range(n+1):
            q=[a+(c-a)*k//n,b+(d-b)*k//n]
            if q not in out: out.append(q)
    return out

def one(f):
    lv=f(); lv.save(f"data/levels/{lv.id}.json"); return len(Check(lv).run())+len(Check(lv,tricks=True).run(False))

if __name__=="__main__":
    with Pool(4) as p: bad=sum(p.map(one,(higuera,copperline,frostbell,tempura)))     # one process per level
    w=world(); w.save("data/world_map.json")
    out=[]
    for e in CAMPAIGN:
        e=dict(e); e['file']=f"res://data/levels/{e['id']}.json"; e['path']=cells(e['path']); e['secret_path']=cells(e['secret_path']); out.append(e)
    json.dump({'levels':out,'flights':[dict(f,path=cells(f['path'])) for f in FLIGHTS]},open("data/campaign.json","w",newline="\n"),indent=1)
    sys.exit(1 if bad else 0)
