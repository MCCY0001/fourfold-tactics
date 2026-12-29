"""Select complete Mandarin lines. All pickups use the same role and saved voice."""
import numpy as np
import parselmouth as pm
from parselmouth.praat import call
from scipy import signal

# CUTS
CUTS={
    "4_in":[("troop4",.526,1.59)],
    "4_out":[("troop4",2.23,2.405),("troop4",2.969,3.762)],
    "5_in":[("troop5",.122,.74),("troop5",.938,2.238)],
    "5_out":[("troop5",2.833,3.405),("troop5",.278,.411),("troop5",3.648,4.191)],
    "6_in":[("troop6",.54,1.398)],
    "6_out":[("troop6",2.021,2.53),("troop6",2.782,3.455)],
    "7_in":[("pair7",.116,1.565)],
    "7_out":[("troop7",1.95,3.495)],
    "8_in":[("troop8",.115,1.47)],
    "8_out":[("troop8",1.923,2.405),("pair8",2.899,4.206)],
    "31_in":[("troop31",.148,.85),("troop31",.914,1.613)],
    "31_out":[("troop31",2.127,2.702),("troop31",2.803,3.599)],
    "42_in":[("pair42",.129,1.176),("pair42",1.379,2.087)],
    "42_out":[("pair42",2.62,4.205)],
    "46_in":[("troop46",.117,.958),("troop46",1.108,1.872)],
    "46_out":[("troop46",.143,.585),("troop46",3.285,3.559)],
    "58_in":[("troop58",.405,1.637)],
    "58_out":[("pair58",2.554,3.492),("troop58",3.249,3.601)],
    "89_in":[("troop89",.113,.931),("troop89",1.073,2.096)],
    "89_out":[("troop89",2.724,3.159),("troop89",.343,.405),("troop89",1.626,1.687),
              ("pair89",3.712,3.835),("troop89",3.706,4.116)],
    "138_in":[("pair138",.067,1.032),("pair138",1.397,2.127)],
    "138_out":[("pair138",3.019,3.691),("pair138",3.949,4.973)],
    "140_in":[("troop140",.045,.696),("troop140",.783,1.632)],
    "140_out":[("troop140",2.131,2.75),("troop140",3.07,3.65)],
    "141_in":[("troop141",.088,1.667)],
    "141_out":[("troop141",2.096,2.997),("troop141",3.224,3.829)],
    "143_in":[("pair143",.112,1.833)],
    "143_out":[("pair143",2.637,3.02),("pair143",3.577,3.709),("pair143",3.222,3.913)],
    "145_in":[("troop145",.164,.77),("troop145",.937,1.867)],
    "145_out":[("pair145",2.533,4.253)],
    "146_in":[("troop146",.301,.643),("pair146",5.452,5.785),("troop146",.869,1.694)],
    "146_out":[("troop146",2.168,2.58),("pair146",2.888,3.968)],
    "148_in":[("troop148",.101,.716),("troop148",.872,1.277),("pair148",1.226,2.081)],
    "148_out":[("pair148",2.511,3.974)],
    "150_in":[("troop150",.202,.912),("troop150",.961,1.584)],
    "150_out":[("pair150",2.514,4.059)],
    "151_in":[("pair151",.137,1.814)],
    "151_out":[("pair151",2.606,4.169)],
    "152_in":[("troop152",.178,1.598)],
    "152_out":[("troop152",2.109,3.53)]
}
# Time in the assembled line, pitch in Hz. Retain untreated breaths.
TONE={
 "4_in":[(.211,.365,[92,92,103,112]),(.397,.53,[98,105,120]),(.56,.72,[120,87,76]),(.762,.915,[75,83,101,115])],
 "4_out":[(.048,.201,[116,115,114]),(.318,.443,[121,96,78]),(.528,.65,[85,107,121]),(.682,.78,[107,98]),(.784,.856,[101,112])],
 "5_in":[(.738,.895,[254,215,162]),(1.506,1.63,[175,153,157])],
 "5_out":[(.566,.707,[258,231,176,145])],
 "6_in":[(.138,.282,[94,99,121,138]),(.3,.396,[137,133,134]),(.414,.552,[104,125,142])],
 "7_out":[(.122,.323,[267,263,258]),(.357,.538,[268,204,164]),(.749,.94,[261,259,255]),(1.054,1.27,[210,221,249,272])],
 "8_in":[(.711,.852,[187,193,218,250])],
 "31_in":[(.874,1.046,[177,206,235])],
 "42_in":[(.108,.289,[91,101,118,128]),(.32,.51,[95,102,113,120]),(.523,.702,[128,103,86]),(1.206,1.431,[125,106,85])],
 "42_out":[(1.011,1.155,[93,78,89])],
 "46_in":[(1.116,1.299,[221,176,195,226])],
 "46_out":[(.278,.435,[262,208,183]),(.48,.668,[183,165,159])],
 "58_out":[(.536,.67,[165,179,218,235]),(.835,.985,[228,191,151])],
 "140_in":[(.35,.582,[165,168,163,162])],
 "140_out":[(.147,.324,[124,132,155,181]),(.338,.513,[121,102,106,128])],
 "143_in":[(.165,.342,[167,162,160]),(.929,1.133,[96,83,88,106])],
 "143_out":[(.088,.28,[97,103,119]),(.323,.51,[159,147,124,95,83]),(.613,.75,[127,108,86])],
 "145_in":[(.116,.245,[241,237,238]),(1.122,1.238,[251,214,174]),(1.245,1.401,[219,201,151])],
 "146_in":[(.157,.36,[235,183,131]),(.43,.671,[119,100,129])],
 "148_in":[(.144,.293,[278,271,269]),(.318,.509,[213,254,278]),(.704,.947,[283,281,276]),(.884,1.006,[286,216,172]),(1.411,1.663,[167,186,214,259])],
 "150_out":[(.131,.362,[182,222,237]),(.373,.599,[208,211,245]),(.953,1.314,[253,219,177,141])],
 "151_out":[(.21,.407,[134,94,88,105]),(.482,.601,[117,110])],
 "152_in":[(.445,.619,[96,104,130]),(.733,.88,[144,120,86])],
 "152_out":[(.176,.342,[141,118,98,89]),(.484,.698,[109,88,81,105]),(.736,.907,[128,102,79]),(1.004,1.258,[101,81,87,103])]
}
def inflect(y,key):
    if key not in TONE:
        return y
    man=call(pm.Sound(y.astype(float),48000),"To Manipulation",.007,66,230)
    if int(key.split('_')[0]) in (5,7,8,31,46,58,141,145,148,150):
        man=call(pm.Sound(y.astype(float),48000),"To Manipulation",.007,116,430)
    tier=call(man,"Extract pitch tier")
    for a,b,tones in TONE[key]:
        call(tier,"Remove points between",a,b)
        for t,f in zip(np.linspace(a,b,len(tones)),tones):
            call(tier,"Add point",float(t),float(f))
    call([tier,man],"Replace pitch tier")
    return call(man,"Get resynthesis (overlap-add)").values[0,:len(y)].astype('float32')


def sentry(p,clips):
    """Comp the sentry's last count from his two takes. Times below are local."""
    shao,liquid,vowel,pickup,ge=clips

    def pitch(x,points,floor=75,ceiling=285):
        m=call(pm.Sound(x.astype(float),p.HZ),"To Manipulation",.005,floor,ceiling)
        tier=call(m,"Extract pitch tier")
        call(tier,"Remove points between",0,len(x)/p.HZ)
        for t,f in points:
            call(tier,"Add point",t,f)
        call([tier,m],"Replace pitch tier")
        return call(m,"Get resynthesis (overlap-add)").values[0,:len(x)]

    def join(a,b,t):
        n=round(t*p.HZ)
        fade=np.sin(np.linspace(0,np.pi/2,n))**2
        return np.r_[a[:-n],a[-n:]*fade[::-1]+b[:n]*fade,b[n:]]

    # Half third tone. The lateral from 来 and the vowel from 的 in the
    # entrance take replace the extraneous syllables before the number.
    shao=pitch(p.peak(shao,-6),[(0,160),(.168,161),(.214,151),(.282,118),(.349,105),(.383,104),(.434,119)])
    le=join(p.peak(liquid,-14.5),p.peak(vowel,-11.3),.009)
    le=pitch(le,[(.003,121),(.044,139),(.084,149),(len(le)/p.HZ-.001,144)],71,312)
    head=join(shao,le,.018)
    # Only 一 comes from the pickup. Match its much higher register to
    # the main take, then let the rising tone settle into a softer 个.
    yi=p.peak(p.varispeed(pickup,.87),-9.9)
    yi=pitch(yi,[(0,132),(.053,140),(.079,162),(.121,178),(.15,172)])
    ge=pitch(p.peak(ge,-10.8),[(.035,149),(.089,142),(.157,123),(.207,99),(.236,92)])
    first=np.r_[p.soften(head,.007,.023),np.zeros(round(.085*p.HZ)),p.soften(yi,.004,.009)]
    count=np.r_[p.soften(first,.006,.007),p.soften(p.varispeed(ge,.953),.003,.013)]
    return p.varispeed(count,.951).astype("float32")


def line(p,key):
    k=int(key.split('_')[0])
    chunks=[]
    for i,(track,a,b) in enumerate(CUTS[key]):
        x=p.load(track)[round(a*p.HZ):round(b*p.HZ)].mean(1)
        if key in ("8_out","46_out","146_in","146_out"):
            x=p.peak(x,-8)
        if key=="143_out" and i==0:
            x=p.varispeed(x,1.075)
        if key=="143_out" and i==1:
            x=p.peak(x,-9.)
        if key=="46_out" and i==1:
            x=p.varispeed(x,.864)*.58
        if key=="8_in":
            # Keep the fricative onset and soften the brief plosive underneath.
            air=x[1200:4060]
            h=p.eq(air,4700,11500)
            front=p.peak(p.soften(np.r_[h,h[::-1]],.024,.02),-29.2)
            x=np.r_[front,x[3800:]]

        chunks.append(x if key=="89_out" else p.soften(x,.004,.011))
    take=sentry(p,chunks) if key=="89_out" else np.concatenate(chunks)
    y=inflect(p.eq(take,83,10900),key)
    y+=p.eq(y,1900,4400)*.17
    if k in [46,31]:
        y=p.varispeed(y,.932)
    if k==152:
        y=p.varispeed(y,.952)
        y+=.38*p.eq(y,152,550)+.23*p.eq(y,2100,5400)
    y=p.peak(y,-.5)
    high=p.eq(y,5400)
    ess=np.sqrt(np.maximum(0,signal.fftconvolve(high**2,np.ones(570)/570,mode='same')))
    y-=high*np.clip((ess-.04)/.12,0.,.49)
    y=.59*np.tanh(y/.77)
    y=p.stack((0,y,0),(.023,y,-27),(.046,y,-32))
    y=p.master(p.soften(y,.006,.038),-17.85,-3.35)
    if key in ("5_out","46_out"):
        a,b,d=(.699,.713,.016) if key=="5_out" else (.444,.446,.023)
        left,right=y[:int(p.HZ*a)],y[int(p.HZ*b):]
        n=round(d*p.HZ)
        theta=np.linspace(0,np.pi/2,n)
        blend=left[-n:]*np.cos(theta)+right[:n]*np.sin(theta)
        y=np.concatenate([left[:-n],blend,right[n:]]).astype("float32")
    return y


def record(p):
    for key in CUTS:
        sources=" ".join(dict.fromkeys(row[0] for row in CUTS[key]))
        p.print_track(key,line(p,key),sources,p.AUDIO/'troops',rate=24000)
