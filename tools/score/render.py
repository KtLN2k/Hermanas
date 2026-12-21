"""Render the original Hermanas score and foley offline with numpy, scipy and ffmpeg.
Run from the project root. No sample libraries or network services are required.
"""
from pathlib import Path
from functools import lru_cache
from subprocess import run
import sys
import numpy as np
from scipy import signal, io

OUT = Path('music/soft')
OUT.mkdir(parents=True,exist_ok=True)
SR = 32000
tau = 2*np.pi
rng = np.random.default_rng(7)

def noise(t,low,high):
    sos=signal.butter(2,[low,high],btype='bandpass',fs=SR,output='sos')
    x=signal.sosfilt(sos,rng.standard_normal(t.size))
    return x/(x.std()+1e-9)

def clock(seconds):
    return np.arange(round(seconds*SR))/SR

def swell(t,attack,release):
    return np.sin(np.pi*.5*np.minimum(t/attack,1))**2 * np.sin(np.pi*.5*np.minimum((t[-1]-t)/release,1))**2

@lru_cache(128)
def voice(which,midi,ticks):
    hold=ticks/16
    hz=440*2**((midi-69)/12)
    t=clock(hold+.65)
    p=tau*hz*t
    if which in ('bow','reed'):
        # Slow breath, slightly different players inside the string section.
        vib=.0045*np.sin(tau*4.82*t)*(1-np.exp(-3*t)) + .0013*np.sin(tau*.87*t)
        ph=p+tau*hz/SR*np.cumsum(vib)
        if which=='reed':
            x=np.sin(ph)+.15*np.sin(2*ph)+.052*np.sin(3*ph)+.017*noise(t,1050,3200)
            return x*swell(t,.115,.58)*(.79+.13*np.sin(t*4))*np.exp(-.32*t)
        x=np.zeros_like(t)
        for detune in [-.003,.001,.004]:
            for n,amp in enumerate([1,.47,.23,.145,.085,.047,.021],1):
                x+=amp*np.sin(n*(ph+detune*p)+rng.uniform(0,tau))
        return x*swell(t,.52,.79)*(.85+.14*np.sin(3*t))*.31
    # Damped modes of strings, paired courses and the rounded strike of felt.
    ratios,depth,decay={
        'felt':([1,.44,.17,.103,.057,.026,.013],.00015,1.08),
        'harp':([1,.3,.12,.041,.024],.00006,1.48),
        'bass':([1,.49,.27,.09,.031],.00008,.94),
        'bell':([1,.22,.072,.023],.00042,1.7),
        'wood':([1,.18,.05],.0007,7.5)
    }[which]
    x=np.zeros_like(t)
    for n,amp in enumerate(ratios,1):
        ratio=([1,2.004,3.01,4.26][n-1] if which=='bell' else
               [1,3.94,5.7][n-1] if which=='wood' else n*(1+depth*n*n))
        ph=p*ratio
        if ratio*hz>8400:continue
        partial=.74*np.sin(ph)+.26*np.sin(ph*1.0019+.09)
        x+=amp*partial*np.exp(-t*decay*(.83+.28*n)*(hz/360)**.23)
    if which in ('felt','harp','wood'):
        x+=.041*noise(t,180,1350)*np.exp(-t*36)
    return x*swell(t,.013 if which=='felt' else .007,.55)

def put(buf,start,x,level,pan=0):
    i=round(start*SR)
    j=min(len(buf),i+len(x))
    if j<=max(i,0):return
    buf[max(i,0):j]+=x[max(0,-i):j-i,None]*level*np.sqrt([1-pan,1+pan])

def room(x,wet):
    t=clock(1.85)
    mono=x.mean(axis=1)
    for side in (0,1):
        impulse=noise(t,140,4400)*np.exp(-3.9*t)*swell(t,.056,.45)
        impulse/=np.linalg.norm(impulse)
        for delay,gain in [(.026,.52),(.046,.43),(.099,.28),(.158,.19)]:
            impulse[int(SR*delay*(1+.18*side))]+=gain
        x[:,side]+=signal.oaconvolve(mono,impulse)[:len(x)]*wet
    return x

def export(name,x,target,loop=False):
    x=signal.sosfilt(signal.butter(2,43,fs=SR,btype='highpass',output='sos'),x,axis=0)
    x*=min(10**(target/20)/np.sqrt(np.mean(x**2)),.91/np.max(np.abs(x)))
    x=.96*np.tanh(x)
    if loop:
        run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(SR),'-ac','2','-i','-',
             '-c:a','libvorbis','-q:a','2.8',str(OUT/(name+'.ogg'))],
            input=x.astype('<f4').tobytes(),check=True)
    else:io.wavfile.write(OUT/(name+'.wav'),SR,np.round(x*32767).astype('<i2'))
    print(name,round(len(x)/SR,2),round(10*np.log10(np.mean(x*x)),2),flush=True)

# Each row is a complete phrase in scale degrees. A dash sustains the
# previous note. The three ascending notes of the notebook recur at dusk.
SCORES={
 'theme':(62,78,'15644125 16344151 42653625 14642511',[
 '2-4-8- 7-4-2- 5--42- 3-----','1-2-4- 5--7-- 6-54-- 2-----',
 '8--76- 4-2-1- 2--45- 7-----','4-2-4- 5-7-9- 8----- 1-----']),
 'town':(65,96,'14512541 63142551 14514251 64152511',[
 '4-5-4- 2-1-2- 3--12- 4-----','6--54- 2-4-1- 3-2-1- 0-----',
 '1-2-4- 6-5-4- 7--64- 2-----','4-5-7- 9-7-5- 4--2-- 0-----']),
 'field':(60,88,'41652514 16254551 64153124 41652451',[
 '5---4- 2--1-- 4--57- 8-----','7--54- 2--10- 1-2-4- 3-----',
 '2-4-5- 7--98- 5---4- 2-----','1-24-- 5-4-1- 2--10- 0-----']),
 'night':(59,68,'64113625 64155364 26364125 64142511',[
 '5----- 7---8- 4----- 2-----','2---4- 5--7-- 9--8-- 7-----',
 '1--24- 5--42- 4--7-- 6-----','4--21- 2---4- 1----- 0-----']),
 'desert':(62,86,'62633654 63625436 26245366 62364236',[
 '2-1-2- 5--42- 1---0- 1-----','5--46- 5---2- 4-1-0- 1-----',
 '5---7- 9--87- 6-54-- 5-----','2--12- 5-4-2- 1--0-- 5-----']),
 'battle':(63,126,'66412536 64513625 42653145 66412536',[
 '2-5-7- 9--87- 6-4-5- 4---2-','1-25-- 4-5-7- 6-54-- 2-----',
 '4--5-7 8-7-4- 5--72- 4-21--','2-5-7- 9-87-- 6-4-2- 5-----']),
 'boss':(60,74,'62436536 64152636 23146541 62432536',[
 '5----- 2--1-- 0---1- 2-----','4----- 5--4-- 1-2-1- 0-----',
 '1--54- 2---1- 0----- 4-----','5---4- 2--10- 1----- 2-----']),
 'boss2':(61,132,'66345236 64153625 24632536 64513236',[
 '5-25-- 4-2-1- 0-1-2- 5-----','7-87-- 5-42-- 1-2-4- 6-----',
 '2--4-5 7--9-- 8-76-- 5-42--','5-25-- 4-25-- 7-6-4- 5-----'])}

def score(name):
    global rng
    rng=np.random.default_rng(338+sum(map(ord,name)))
    voice.cache_clear()
    key,bpm,bass,phrases=SCORES[name]
    roots=[int(n)-1 for n in bass.replace(' ','')]
    scale=[0,2,4,5,7,9,11]
    def pitch(deg):return key+12*(deg//7)+scale[deg%7]
    eighth=30/bpm
    length=round(len(roots)*6*eighth*SR)
    buf=np.zeros((length+7*SR,2))
    unit=length/(SR*6*len(roots))
    active=name in ('battle','boss2')
    dusk=name in ('night','boss')
    def note(beat,v,midi,duration,level,pan):
        when=beat*unit+rng.uniform(.003,.024)
        sound=voice(v,midi,max(2,round(duration*unit*16)))
        put(buf,when,sound,level*rng.uniform(.91,1.06),pan)
    for bar,r in enumerate(roots):
        b=bar*6
        root=pitch(r)-24
        if root<43:root+=12
        # Each chord gets its own inversion so the inner voices move by step.
        chord=[pitch(r+j) for j in [0,2,4,7]]
        chord=sorted(n-12 if n>69 else n for n in chord[:3])
        chord.append(chord[0]+12)
        note(b,'bass',root,5.4,.26,-.08)
        if active or bar%4 in (1,2):note(b+3,'bass',root+7,2,.13,.04)
        if bar%8<7:
            for j,n in enumerate(chord[:3]):
                note(b+.05*j,'bow',n-12,6.0,.075 if bar<8 else .12,[-.46,.54,-.12][j])
        pattern=[0,1,2,3,2,1] if bar%2==0 else [0,2,1,3,1,2]
        if name in ('town','field'):pattern=[1,2,0,1,3,2]
        for j,v in enumerate(pattern):
            if not active and (j==5 and bar%2 or (bar%8==7 and j>2) or (dusk and j%2)):continue
            note(b+j,'harp',chord[v],2.3,[.17,.11,.13,.15,.095,.09][j],-.38+.16*v)
        if active or (name in ('field','town','desert') and 8<=bar<24):
            for j in ([0,2,3,5] if active else [0,3]):
                t=clock(.48)
                skin=np.sin(tau*(82*t+.89*(1-np.exp(-23*t))))+.11*noise(t,160,1500)
                put(buf,(b+j)*unit,skin*np.exp(-10*t)*swell(t,.009,.14),.21 if j==0 else .09)
        if (bar in (6,14,22,30) and not dusk):
            for j,n in enumerate(chord):
                note(b+3+.44*j,'bell',n+12,2,.064,.47)
    for h in range(8):
        line=phrases[[0,1,0,2,3,2,1,3][h]].replace(' ','')
        assert len(line)==24
        for j,d in enumerate(line):
            if d=='-':continue
            end=next((k for k in range(j+1,24) if line[k]!='-'),24)
            midi=pitch(int(d))+(12 if name=='boss2' and int(d)<=3 else 0)
            v='reed' if h in (2,4,5) or (active and h%2==1) else 'felt'
            note(h*24+j,v,midi,end-j,.29 if v=='reed' else .43,.11)
            if h in (2,4,6) and j%6==0:note(h*24+j+.04,'felt',midi-12,3,.12,-.38)
            if h in (0,6) and j in (0,2,4) and not active:note(h*24+j+.05,'bell',midi+12,2.7,.074,.3)
    buf=room(buf,.25 if dusk else .17)
    buf[:len(buf)-length]+=buf[length:]
    export(name,buf[:length],-18.3 if active else -19.6,True)

def effect(name,seconds,notes=(),cloth=None,level=-21):
    buf=np.zeros((round(seconds*SR),2))
    if cloth:
        f1,f2,strength,decay=cloth
        t=clock(seconds)
        x=noise(t,f1,f2)*np.exp(-decay*t)*swell(t,.012,.06)
        put(buf,0,x,strength)
    for offset,midi,volume,v in notes:
        put(buf,offset,voice(v,midi,8),volume,.16*np.sin(offset*15))
    t=clock(seconds)
    buf*=swell(t,.006,min(seconds*.52,.39))[:,None]
    export(name,buf,level)

def effects():
    effect('sfx_open',.144,[(0,69,.88,'wood')],(260,1240,.21,42),-23)
    effect('sfx_page',.213,[(.01,62,.24,'wood')],(430,2500,.3,17),-25)
    for page,midi in enumerate([66,69,76],1):
        effect('sfx_leaf'+str(page),.56,[(.052,midi,.56,'felt')],(430,2050,.24,22),-23)
    effect('sfx_step',.132,[(.009,43,.34,'wood')],(74,620,.65,27),-19)
    effect('sfx_hit',.31,[(0,38,.76,'wood'),(.011,49,.52,'wood')],(83,1260,.62,19),-18)
    effect('sfx_slash',.31,[],(356,2260,.4,8),-21)
    effect('sfx_arrow',.37,[(0,69,.27,'wood')],(310,2310,.36,8),-22)
    effect('sfx_door',.47,[(.09,47,.2,'wood')],(140,920,.39,6),-23)
    effect('sfx_guard',.31,[(0,51,.63,'wood'),(.02,58,.31,'harp')],(260,1490,.27,20),-21)
    effect('sfx_equip',.32,[(0,55,.29,'wood'),(.055,62,.21,'harp')],(435,1520,.21,18),-21)
    for name,notes,pace,level in [
        ('start',[66,69,76],.118,-22),('perfect',[69,74,78],.078,-22),
        ('coin',[74,81],.066,-23),('chest',[62,69,74],.098,-21),
        ('heal',[62,66,69,73],.12,-21),('magic',[62,69,76,81],.065,-22),
        ('jump',[59,66],.054,-23),('spot',[57,61],.09,-20),
        ('battle',[45,52,57],.092,-20),('burst',[40,47,52,59],.057,-20),
        ('beam',[59,66,73],.071,-21),('shadow',[45,52,60],.102,-21),
        ('rest',[62,66,69,76],.19,-21),('forge',[50,57,62],.07,-21)]:
        notes=[(j*pace,n,.58**(j*.49),'harp' if j%2 else 'felt') for j,n in enumerate(notes)]
        effect('sfx_'+name,pace*len(notes)+.39,notes,(140,1080,.12,16),level)
    effect('victory',4.2,[(j*.27,n,.48,'felt') for j,n in enumerate([54,62,69,73,71,69,74])]+
           [(1.62,base,.26,'harp') for base in (50,57,66,69)],level=-19)

if __name__=='__main__':
    for name in sys.argv[1:] or ['effects',*SCORES]:
        if name=='effects':effects()
        else:score(name)
