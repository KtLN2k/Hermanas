"""Render the sounds of Hermanas (steps, pages, hits) offline with numpy, scipy and ffmpeg.
Run from the project root. No sample libraries or network services are required.
The music itself is in tools/music.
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

if __name__=='__main__':effects()
