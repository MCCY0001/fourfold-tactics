"""Seven additional soundscapes. Long stereo field, mono local, irregular details."""
import numpy as np
from scipy import signal
from scipy.ndimage import gaussian_filter1d

NAMES=["forest","fjord","altar","ferry","capital","foundry","canyon","mirror"]
# Hard, distinctive transients are reserved for gameplay. Distant layers use
# muffled takes, including three soft specific spatial details in each scene.
LAYERS={
    "fjord":((6.7,44.4,65,8250),[(5.47,7.34),(7.42,8.28),(10.26,11.36),(20.52,21.87)]),
    "altar":((2.1,49.6,55,6400),[(.23,1.59),(7.45,8.86),(13.06,13.89),(14.12,15.23)]),
    "ferry":((.3,37.2,147,6100),[(.31,1.62),(6.25,7.66),(12.01,13.28),(14.44,15.91)]),
    "capital":((1.1,50.6,130,6200),[(.86,2.04),(3.09,4.44),(8.53,10.15),(15.,16.81)]),
    "foundry":((6.7,50.6,78,6800),[(1.76,3.01),(9.,10.),(17.48,18.22),(19.12,20.36)]),
    "canyon":((.6,50.6,73,5350),[(.23,1.51),(8.54,9.33),(16.17,17.33),(19.17,20.12)]),
    "mirror":((.4,37.3,115,7900),[(.65,1.62),(3.,3.87),(6.85,8.45),(15.3,16.56)])
}
HZ=48000


def control(p,y):
    # Very loud foreground transients do not belong in the local loop.
    env=np.max(abs(y).reshape(-1,240),axis=1)
    ref=np.percentile(env,93)
    ride=np.clip(ref*1.82/np.maximum(env,.0000001),.08,1)
    return y*np.repeat(gaussian_filter1d(ride,6.),240)


def distant(p,x,seconds):
    low=p.eq(x,105,5600)
    result=np.zeros(round(seconds*HZ),dtype='float32')
    for t,level in ((.005,-1),(.048,-9),(.103,-16),(.174,-19),(.235,-24)):
        p.put(result,low,t,level)
    return p.peak(p.soften(result,.018,.075))


def export(p,folder):
    for i,name in enumerate(NAMES[1:],1):
        (start,stop,hpf,lpf),cuts=LAYERS[name]
        bed=name+"_bed"
        spot=name+"_spot"
        x=p.eq(p.load(bed)[round(start*HZ):round(stop*HZ)],hpf,lpf)
        if name=="canyon":
            # The midrange whistle is a distant layer, not a creature call.
            x=signal.sosfiltfilt(signal.butter(2,(325,1850),"bandstop",fs=HZ,output="sos"),x,axis=0)*.76+.24*x
            x=x.astype("float32")
        if name=="mirror":
            x-=.28*p.eq(x,2400,6900)
        x=p.ride(x,4.1)
        x=p.loop(x,2.83+i*.06)
        air=p.master(x,-25.9 if name!="altar" else -27.1,-5.8)
        p.print_track(name+"_air",air,bed,folder,.45,32000)
        local=p.eq(p.load(spot)[round(.12*HZ):round(25.8*HZ)].mean(1),103,6700)
        local=control(p,local)
        # Local wood, stone and cloth, at a second independent loop period.
        local=p.peak(p.loop(local,1.58+i*.09),-8.2)
        bases={"altar":("kit_embers",9.51,10.97),"foundry":("kit_gear",3.3,3.91),
               "canyon":("pulse",3.979,4.82),"capital":("glass",12.08,15.01),
               "ferry":("weir",19.44,22.87),"fjord":("kit_frost",11.81,13.51),
               "mirror":("kit_herbs",13.58,14.33)}
        source,a,b=bases[name]
        other=p.sample(source,a,b,70,6300,.004,.091)
        other=p.varispeed(other,{"capital":.44,"canyon":.78,"mirror":.75}.get(name,.89))
        p.put(local,other,3.81+i*.82,-14)
        if name=="canyon":
            # Distant echo of an isolated call, well outside the rhythm of play.
            p.put(local,other,4.97+i*.82,-17)
            p.put(local,other,5.26+i*.82,-23)
        if name=="foundry":
            p.put(local,other,12.6,-16)
        if name=="ferry":
            p.put(local,other,14.8,-17)
        tex=p.eq(air[:len(local)].mean(1),340,6200)
        local+=p.peak(p.soften(tex,1.4,1.35),-22.5)
        local=p.master(local,-26.15,-6.65)
        p.print_track(name+"_near",local,spot+" "+source+" "+bed,folder,.46,32000)
        for slot,(a,b) in enumerate(cuts):
            x=p.sample(spot,a,b,110,6400,.014,.08)
            d=distant(p,x,min(1.74,b-a+.16))
            p.add(f"spot{i}_{slot}",(0,d,-5),level=-9.4,cap=1.66)
