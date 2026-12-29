from kit import *
from sea import fin,SIDE,jawteeth
from cats import cape_
def quad(F,legh=.7,r=(.36,.36,.62),neck=None,nr=(.22,.17,.15),legr=.105,foot=None,shoes=None,hoof=.12,zz=(.34,-.42),lx=.22,tail=None):
    y=legh+r[1]*.6;b=join(.2,ell((0,y,-.04),r),ell((0,y+.04,.28),(r[0]*.95,r[1]*.98,r[1])))
    if neck: b=join(.13,b,tube(neck,nr))
    b=join(.08,b,*[tube([(s*lx,legh+.05,z),(s*lx*1.05,legh*.55,z+(.04 if z>0 else -.03)),(s*lx*1.05,.12,z)],[legr*1.5,legr,legr*.95]) for s in(-1,1) for z in zz])
    if tail: b=join(.04,b,tube(*tail))
    o=[(b,F)]
    if shoes:
        for s in(-1,1):
            for z in zz: o+=shoe((s*lx*1.08,0,z+.02),s*8,*shoes,s=1.12)
    elif foot: o.append((join(0,*[lathe([(0,0),(legr*1.15,0),(legr,hoof),(0,hoof)],.03,(s*lx*1.05,0,z)) for s in(-1,1) for z in zz]),foot))
    return o,b
HO=M((52,36,28),(120,92,74))
def giraffe_(): # camel
    base=M((228,166,70),(255,220,140));br=M((120,60,20),(178,100,44))
    def cell(p):
        k=5.2;q=np.stack([np.arctan2(X(p),Z(p)+.0*Y(p))*1.1,Y(p),Z(p)*.6],-1)*k;i=np.floor(q);a=np.full(p.shape[:-1],9.);b=a.copy()
        for dx in(-1,0,1):
            for dy in(-1,0,1):
                for dz in(-1,0,1):
                    c=i+V(dx,dy,dz);h=np.stack([np.modf(np.abs(sin(c@V(127.1,311.7,74.7)*(1+.1*j))*43758.5))[0] for j in range(3)],-1);d=ln(c+.15+.7*h-q);b=np.where(d<a,a,np.minimum(b,d));a=np.minimum(a,d)
        return b-a
    F=over(base,lambda p,n:step(.1,.17,cell(p))*step(.3,.45,Y(p)),br);o,b=quad(F,.62,(.32,.31,.5),[(0,.95,.35),(0,1.4,.5),(0,1.85,.6)],[.2,.13,.115],foot=HO,tail=([(0,.95,-.5),(0,.7,-.66),(0,.5,-.68)],[.04,.03,.045]))
    hd=join(.09,ell((0,1.95,.66),(.17,.16,.2)),ell((0,1.88,.9),(.125,.11,.18)));hd=join(.03,hd,*[ell((s*.24,2.02,.58),(.12,.055,.04),rot(0,0,s*18)) for s in(-1,1)]);o.append((hd,over(over(base,lambda p,n:step(.1,.17,cell(p))*step(.8,.6,Z(p)),br),lambda p,n:step(.95,1.0,Z(p)),M((250,214,150),(255,240,200)))))
    o.append((join(0,*[join(0,tube([(s*.075,2.05,.62),(s*.085,2.24,.6)],[.028,.026],1),ell((s*.086,2.27,.6),.045)) for s in(-1,1)]),M((90,44,16),(160,88,40))));o.append((join(0,*[ell(on(hd,s*.05,1.92,.0),(.018,.014,.015)) for s in(-1,1)]),dark));o+=smile(hd,0,1.83,.07,.02,.012)
    return o+glasses(hd,0,1.99,.2,.16,.06,z=.84,ear=.24)
def horse(): # unicorn: the horse in sneakers
    F=fur((108,54,24),(190,112,60),k=1.6);o,b=quad(F,.68,(.34,.34,.58),[(0,1.0,.4),(0,1.3,.56),(0,1.55,.68)],[.26,.19,.16],shoes=((26,104,232),(250,250,252)))
    hd=join(.1,ell((0,1.62,.74),(.175,.19,.2)),ell((0,1.48,1.0),(.125,.13,.2),rot(28,0,0)));hd=join(.03,hd,*[cone((s*.1,1.78,.66),(s*.13,1.94,.66),.06,.015) for s in(-1,1)]);o.append((hd,over(F,lambda p,n:np.maximum(step(.06,.04,np.abs(X(p)))*step(.2,.6,n[...,2]),step(1.08,1.14,Z(p))),M((226,214,206),(255,252,250)))))
    H=fur((30,16,12),(92,52,34));o.append((join(.05,*[ell((.03*sin(i*2),1.8-.1*i,.56-.085*i-.006*i*i),(.075,.12,.11)) for i in range(7)],ell((0,1.8,.78),(.07,.08,.12))),H));o.append((tube([(0,1.1,-.56),(0,1.06,-.8),(.04,.7,-.9),(0,.42,-.86)],[.06,.1,.12,.03]),H))
    o.append((join(0,*[ell(on(hd,s*.06,1.44,.0),(.028,.03,.02)) for s in(-1,1)]),dark));o+=smile(hd,0,1.36,.08,.02,.012)
    for s in(-1,1): o+=eye(hit(hd,s*2,1.67,.8,(-s,0,0),-.045),.07,(s,.05,.45),(60,30,14),1.0)
    return o
def llamahead(F,face,c,glass=True,ban=True):
    hd=join(.1,ell((0,0,0),(.235,.23,.22)),ell((0,-.07,.21),(.135,.11,.15)));e=join(.0,*[cone((s*.15,.16,-.02),(s*.2,.43,.0),.07,.025) for s in(-1,1)]);tuft=join(.05,*[ell((.1*sin(i*1.9),.2+.03*cos(i*3),.06+.05*cos(i*1.7)),.1) for i in range(5)])
    o=[(hd,over(F,lambda p,n:step(.12,.2,Z(p)),face)),(join(.03,e,tuft),F),(join(.02,ell((0,-.035,.35),(.045,.03,.03))),dark)]+smile(hd,0,-.12,.06,.02,.012)
    if glass: o+=glasses(hd,0,.04,.21,.17,.07,z=.26,ear=.26)
    else: 
        for s in(-1,1): o+=eye(hit(hd,s*.12,.05,3,back=-.03),.06,(s*.5,.05,1),(40,24,16),1.)
    return place(o,c)
def woolly(a,b,k=11.): 
    B_=M(a,b,8);return lambda p,n:B_(p,n)*(.86+.2*step(.25,.6,noise(p*k)))[...,None]
def alpaca(): # popsicle
    F=woolly((222,184,150),(255,236,214));o,b=quad(F,.42,(.4,.4,.52),[(0,.85,.3),(0,1.25,.4),(0,1.55,.42)],[.3,.24,.22],legr=.12,foot=HO,hoof=.09,lx=.2);cu=join(.04,b,*[ell((.4*sin(i*2.4)*sin(.6+(i%5)*.35),.72+.36*cos(.6+(i%5)*.35),-.05+.5*cos(i*2.4)*sin(.6+(i%5)*.35)),.13) for i in range(20)]);o[0]=(cu,F)
    return o+llamahead(F,M((236,206,178),(255,240,224)),(0,1.72,.46))+[(ell((0,.82,-.6),(.13,.13,.12)),F)]
def llama(): # yeti: a snowy llama in a knitted scarf and pompom hat
    F=woolly((198,214,236),(255,255,255));o,b=quad(F,.55,(.42,.42,.58),[(0,1.0,.34),(0,1.4,.46),(0,1.66,.48)],[.3,.22,.2],legr=.13,foot=M((60,70,96),(130,144,176)),hoof=.12,lx=.23)
    K=lambda a,b_:(lambda B_:lambda p,n:B_(p,n)*(.8+.25*step(-.4,.6,sin(Y(p)*60)*sin(np.arctan2(X(p),Z(p)-.45)*26)))[...,None])(M(a,b_,8))
    st=lambda p,n:mix(K((190,24,34),(250,76,70))(p,n),K((230,234,244),(255,255,255))(p,n),step(-.1,.1,sin(Y(p)*42+X(p)*8)))
    sc=join(.04,ring((0,1.36,.45),.23,.085,rot(12,0,0)),tube([(.16,1.3,.62),(.2,1.05,.74),(.2,.82,.72)],[.075,.08,.085]));h=llamahead(F,M((214,222,236),(255,255,255)),(0,1.82,.52),False)
    hat=join(.02,lathe([(0,0),(.25,0),(.22,.16),(.1,.29),(0,.3)],.04,(0,1.94,.48),rot(-8,0,0)));return o+h+[(sc,st),(hat,st),(join(.0,ring((0,1.97,.48),.23,.055,rot(-8,0,0)),ell((0,2.27,.44),.095)),woolly((210,220,240),(255,255,255),26))]
def cactuspaint(a=(24,104,40),b=(110,206,86),cx=0,cz=0,n_=14):
    B_=M(a,b,5);return lambda p,n:B_(p,n)*(.72+.36*step(-.7,.7,cos(np.arctan2(X(p)-cx,Z(p)-cz)*n_)))[...,None]
def spines(f,pts,L=.055,r=.009): 
    o=[]
    for q in pts:
        u=nor(f,q);o.append(cone(V(*q)-u*.01,V(*q)+u*L,r,.003))
    return (join(0,*o),flat((250,244,214)))
def scatter(f,n,c,R,lo=-1,hi=1,seed=1): # dots spread over a shape
    g=np.random.default_rng(seed);o=[];c=V(*c)
    while len(o)<n:
        d=g.normal(size=3);d/=np.linalg.norm(d)
        if not lo<d[1]<hi: continue
        q=V(*hit(f,*(c+d*R),tuple(-d)))
        if abs(float(f(q[None])[0]))<.01: o.append(q)
    return o
def flower(c,s=1.,col=((226,50,130),(255,150,200))): 
    c=V(*c);return [(join(.01,*[ell(c+V(sin(a)*.07*s,.02,cos(a)*.07*s),(.055*s,.03*s,.055*s)) for a in np.arange(5)*2*pi/5]),M(*col)),(ell(c+V(0,.035*s,0),.035*s),gold())]
def cactusllama(): # cactus
    G=cactuspaint(n_=13);GZ=lambda p,n:M((24,104,40),(110,206,86),5)(p,n)*(.74+.34*step(-.7,.7,sin(np.arctan2(Y(p)-.72,X(p))*13)))[...,None]
    o,b=quad(GZ,.45,(.34,.35,.56),[(0,.8,.34),(0,1.25,.44),(0,1.6,.46)],[.26,.2,.18],legr=.115,lx=.2);nk=join(.09,tube([(0,.95,.36),(0,1.3,.44),(0,1.62,.46)],[.215,.2,.185],8),ell((0,1.74,.52),(.2,.19,.21)),ell((0,1.68,.72),(.115,.1,.12)),*[tube([(s*.1,1.86,.46),(s*.14,2.1,.46)],[.06,.045]) for s in(-1,1)])
    arm_=tube([(.18,1.15,.4),(.42,1.18,.36),(.44,1.42,.36)],[.085,.09,.07]);o+=[(nk,cactuspaint(cz=.45,n_=11)),(arm_,cactuspaint(cx=.44,cz=.36,n_=9)),(ell(on(nk,0,1.71,.0),(.04,.028,.025)),dark)]+smile(nk,0,1.63,.05,.02,.011)
    for s in(-1,1): o+=eye(on(nk,s*.115,1.79)-V(0,0,.03),.06,(s*.5,.05,1),(30,60,20),1.)
    al=join(0,b,nk,arm_);return o+[spines(al,scatter(b,70,(0,.75,0),1.6,-.3)+scatter(nk,34,(0,1.4,.45),1.4,-.6,.9,3))]+flower((.06,1.93,.52),1.25)+flower((.44,1.5,.36),.9)
def elephanthead(F,inn,tusk=True,up=0,ears=1.):
    h=join(.12,ell((0,0,0),(.36,.38,.35)),ell((0,.18,.02),(.29,.25,.28)));T=[(0,-.08,.3),(0,-.36,.47),(0,-.66,.5),(0,-.86,.62)] if not up else [(0,-.08,.3),(0,-.26,.56),(0,-.1,.8),(0,.2,.86)]
    h=join(.08,h,tube(T,[.17,.125,.095,.075]));o=[(h,lambda p,n:F(p,n)*(1-.22*step(.5,1,sin(np.where(Z(p)>.32,Y(p)*34,0)))[...,None]))]
    ER=[]
    for s in(-1,1):
        R=rot(0,s*-28,s*6);f=lathe([(0,-.035),(.34*ears,-.03),(.36*ears,0),(.34*ears,.03),(0,.035)],.015,(s*.55,.02,-.12),R@rot(90,0,0),1.,1.18);ER.append(f)
    o.append((join(.03,*ER),over(F,lambda p,n:step(.3,.5,n[...,2])*step(.36,.42,np.abs(X(p)))*step(.3*ears+.05,.24*ears,np.hypot(np.abs(X(p))-.55,Y(p)-.0)),inn)))
    if tusk: o.append((join(0,*[tube([(s*.17,-.22,.28),(s*.23,-.42,.46),(s*.22,-.42,.66)],[.055,.045,.012]) for s in(-1,1)]),M((226,206,164),(255,250,232))))
    for s in(-1,1): o+=eye(on(h,s*.2,.07)-V(0,0,.035),.065,(s*.55,.02,1),(60,34,18),.95,lid=F,cover=.25)
    return o
def elephant(): # dodo
    F=lambda p,n:mix(rgb(84,86,98),rgb(164,168,182),step(-.6,.9,n[...,1])+.35*(fbm(p*6)-.4))*(1-.2*step(.62,.7,noise(p*V(5,26,5))))[...,None]
    o,b=quad(F,.56,(.46,.46,.62),legr=.15,shoes=((250,250,252),(240,96,40)),zz=(.32,-.44),lx=.28,tail=([(0,1.0,-.64),(0,.75,-.8),(0,.55,-.8)],[.045,.03,.05]));return o+place(elephanthead(F,M((190,130,138),(236,184,188))),(0,1.36,.5))
def cactusphant(): # mammoth
    G=lambda p,n:M((22,96,36),(104,196,78),5)(p,n)*(.7+.38*step(-.7,.7,sin(np.arctan2(Y(p)-.95,X(p))*15)))[...,None];o,b=quad(G,.55,(.48,.48,.66),legr=.17,zz=(.32,-.46),lx=.28)
    F=lambda p,n:mix(rgb(128,92,60),rgb(206,166,122),step(-.6,.9,n[...,1])+.35*(fbm(p*6)-.4));o.append((join(0,*[ell((s*.29,.05,z+.06),(.19,.055,.21)) for s in(-1,1) for z in(.32,-.46)]),F));cz=join(.05,tube([(.2,1.2,-.3),(.26,1.55,-.3),(.24,1.75,-.3)],[.13,.13,.1]),tube([(-.22,1.2,-.1),(-.28,1.45,-.12)],[.11,.1]));o.append((cz,cactuspaint(cx=.0,n_=12)))
    return o+[spines(b,scatter(b,120,(0,.9,-.05),1.7,-.35),.07,.011)]+place(elephanthead(F,M((214,150,130),(246,200,180))),(0,1.36,.52))+flower((.24,1.86,-.3),1.5)+flower((-.28,1.56,-.12),1.3)+flower((.02,1.42,-.05),1.3)
def holo(a=(150,232,255),b=(16,84,226)): return lambda p,n:mix(mix(rgb(*a),rgb(*b),step(.05,.85,np.abs(n[...,2])*.8+np.abs(n[...,1])*.2)),rgb(*a),step(.86,.95,sin(Y(p)*64))*.45)
def holophant(): # vacuum
    F=holo();o,b=quad(F,.5,(.46,.46,.62),legr=.16,zz=(.32,-.44),lx=.28);h=elephanthead(F,holo((190,244,255),(60,130,250)),up=1);h=[(f,(holo((230,250,255),(120,200,255)) if i==2 else c)) for i,(f,c) in enumerate(h)]
    base=lathe([(0,0),(.86,0),(.8,.08),(0,.08)],.02);return [(f,c) for f,c in place(o,(0,.1,0))]+place(h,(0,1.4,.5))+[(base,metal((40,48,72),(150,170,206))),(join(0,ring((0,.09,0),.74,.025),ring((0,.09,0),.5,.018)),flat((120,236,255)))]
def melon(p,c=(0,0),k=9): 
    a=np.arctan2(X(p)-c[0],Z(p)-c[1]);w=sin(a*k+1.6*fbm(p*4)*2);return step(-.1,.35,w)
def trex(): # half watermelon
    body=join(.16,ell((0,.95,-.12),(.4,.44,.5)),tube([(0,.85,-.4),(0,.72,-.85),(.05,.86,-1.25)],[.3,.17,.04]),tube([(0,1.1,.1),(0,1.42,.24)],[.3,.24]))
    skin=lambda p,n:mix(M((20,110,40),(70,190,70))(p,n),rgb(8,56,26),step(-.1,.4,sin(Z(p)*13+2.4*noise(p*4)+Y(p)*2))*.95)
    red=M((214,24,40),(255,96,88));col=over(over(skin,lambda p,n:step(.03,-.02,np.abs(X(p))-.29+.2*(Y(p)-.95)**2)*step(.1,.35,n[...,2]),M((222,250,200),(250,255,236))),lambda p,n:step(.03,-.02,np.abs(X(p))-.24+.2*(Y(p)-.95)**2)*step(.1,.35,n[...,2]),red)
    hd=join(.1,ell((0,1.66,.26),(.29,.24,.32)),box((0,1.68,.62),(.2,.13,.26),.09,rot(-6,0,0)));jaw=join(.04,box((0,1.4,.52),(.17,.055,.28),.045,rot(14,0,0)),ell((0,1.48,.24),(.2,.13,.2)))
    o=[(join(.1,body),col),(join(.03,hd,jaw),over(over(skin,lambda p,n:step(.06,-.02,Y(p)-1.62-.18*(Z(p)-.3)+.0)*step(.1,.25,Z(p)),red),lambda p,n:step(1.4,1.3,Y(p))*0,(0,0,0)))]
    q=join(0,hd,jaw);T=[]
    for z in np.linspace(.42,.84,6):
        for s in(-1,1): T.append(cone((s*(.165-.0*z),1.575+.1*(z-.6),z),(s*.16,1.485+.1*(z-.6),z),.03,.004))
    for x in(-.09,0,.09): T.append(cone((x,1.58,.85),(x,1.49,.86),.03,.004))
    for z in np.linspace(.4,.74,5):
        for s in(-1,1): T.append(cone((s*.14,1.43-.24*(z-.55),z),(s*.14,1.51-.24*(z-.55),z),.026,.004))
    o.append((join(0,*T),white));o.append((ell((0,1.45,.5),(.1,.035,.22),rot(12,0,0)),M((160,16,40),(236,80,100))))
    for s in(-1,1): o+=eye(hit(hd,s*2,1.78,.34,(-s,0,0),-.045),.075,(s,.05,.6),(250,180,20),.55)
    o.append((join(0,*[ell((x,y,.0),(.02,.03,.012)) for x,y in()] or [ell(on(body,x,y),(.02,.032,.012)) for x,y in((-.1,1.1),(.09,1.02),(-.05,.86),(.12,.8),(-.13,.72),(.02,.66),(.0,1.2))]),flat((30,14,14))))
    o.append((join(0,*[join(.02,tube([(s*.3,1.16,.22),(s*.42,1.02,.4),(s*.36,1.04,.54)],[.075,.055,.045]),*[cone((s*.36+t*.035,1.04,.55),(s*.36+t*.05,1.0,.64),.022,.005) for t in(-1,1)]) for s in(-1,1)]),skin))
    return o+legs(.24,.72,skin,((220,24,34),(250,250,252)),.12,8,-.05,.06,1.4,wide=1.2)
def dragon(): # baby: the rarest beast
    S=M((60,14,16),(150,44,40),7);sc=lambda p,n:S(p,n)*(.75+.32*step(.2,.6,np.abs(sin(Y(p)*22+sin(X(p)*24)*1.))))[...,None];GB=over(M((210,110,20),(255,206,90)),lambda p,n:step(.3,.9,sin(Y(p)*44))*.4,(130,54,10))
    b=join(.16,ell((0,.85,-.02),(.42,.52,.4)),tube([(0,1.15,.05),(0,1.45,.1),(0,1.66,.2)],[.27,.2,.18]),*[ell((s*.36,.45,.04),(.22,.33,.3)) for s in(-1,1)],tube([(0,.5,-.3),(.3,.24,-.75),(.8,.18,-.72),(1.06,.4,-.45)],[.26,.17,.1,.03]));b=join(.05,b,*[tube([(s*.36,1.1,.14),(s*.58,.92,.34),(s*.46,.84,.52)],[.12,.09,.075]) for s in(-1,1)],*[ell((s*.42,.08,.24),(.17,.085,.24)) for s in(-1,1)])
    hd=join(.09,ell((0,1.74,.26),(.24,.21,.26)),box((0,1.7,.56),(.145,.085,.2),.07,rot(4,0,0)));jw=box((0,1.55,.5),(.12,.035,.2),.03,rot(14,0,0))
    o=[(b,over(sc,lambda p,n:step(.03,-.02,np.abs(X(p))-.24+.12*(Y(p)-.9)**2)*step(.15,.4,n[...,2])*step(.25,.35,Y(p)),GB)),(join(.05,hd,jw),sc)]
    HN=M((40,30,34),(180,160,140));o.append((join(0,*[tube([(s*.14,1.88,.16),(s*.26,2.1,.02),(s*.24,2.34,-.02)],[.065,.05,.01]) for s in(-1,1)],*[cone((s*.2,1.68,.12),(s*.36,1.72,-.08),.05,.008) for s in(-1,1)],*[cone((0,y,z),(0,y+.12,z-.13),.06,.008) for y,z in((1.9,.1),(1.72,-.02),(1.5,-.12),(1.26,-.26),(1.0,-.36),(.72,-.44))],*[cone((s*.42+t*.08,.06,.44),(s*.42+t*.09,.03,.56),.035,.006) for s in(-1,1) for t in(-1,0,1)]),HN))
    wm=M((170,16,20),(255,86,50));W=[];BN=[]
    for s in(-1,1):
        P0=[(0,0),(.5,.52),(.98,.56),(1.22,.3),(1.04,.12),(.94,-.12),(.74,-.06),(.58,-.32),(.4,-.2),(.2,-.36)];R=rot(6,s*24,0);c=(s*.2,1.22,-.26)
        W.append(poly([(s*x,y) for x,y in P0][::-s],-.018,.018,.014,R,c));to=lambda x,y:tuple(V(*c)+R@V(s*x,y,.0))
        BN.append(join(.02,tube([to(0,0),to(.28,.34),to(.5,.54)],[.075,.06,.05]),tube([to(.5,.54),to(.8,.6),to(1.22,.3)],[.05,.035,.015]),tube([to(.5,.54),to(.8,.26),to(.94,-.12)],[.04,.03,.012]),tube([to(.5,.54),to(.58,.1),to(.58,-.32)],[.04,.03,.012]),cone(to(.5,.54),to(.52,.72),.04,.006)))
    o+=[(join(0,*W),over(wm,lambda p,n:step(.6,.75,fbm(p*6))*.5,(110,8,16))),(join(0,*BN),S)]
    o.append((join(0,*[cone((s*x,1.63,z),(s*x,1.56,z),.02,.003) for s in(-1,1) for x,z in((.12,.5),(.12,.62),(.07,.74))]),white));o.append((join(0,*[ell(on(hd,s*.06,1.74,.0),(.025,.02,.02)) for s in(-1,1)]),flat((255,150,30))))
    o+=eyes(hd,.125,1.81,.07,.45,iris=(255,170,20),pr=.8,lid=sc,cover=.42);fl=join(.05,ell((0,1.6,.78),(.05,.04,.08)),cone((0,1.6,.84),(0,1.66,1.2),.075,.02),cone((.03,1.62,.92),(.1,1.72,1.08),.045,.01),cone((-.03,1.6,.92),(-.09,1.62,1.12),.04,.01));o.append((fl,lambda p,n:mix(rgb(255,244,170),rgb(255,92,12),step(.8,1.08,Z(p)))));return o
def crocskin(a=(40,74,26),b=(130,170,66)): B_=M(a,b,6);return lambda p,n:B_(p,n)*(.76+.34*step(.35,.65,noise(p*V(13,15,15))))[...,None]
def crochead(F,belly,open_=.0):
    up=join(.09,ell((0,.1,.0),(.26,.18,.26)),box((0,.05,.5),(.155,.075,.42),.07),ell((0,.09,.86),(.13,.075,.09)),*[ell((s*.15,.25,.08),(.09,.09,.1)) for s in(-1,1)]);lo=join(.06,box((0,-.1-.12*open_,.44),(.14,.05,.42),.045,rot(10*open_,0,0)),ell((0,-.06,.0),(.24,.13,.24)));o=[(up,F),(lo,over(F,lambda p,n:step(-.08,-.13,Y(p)),belly))]
    T=[cone((s*(.15-.02*(z>.8)),.0,z),(s*.155,-.085,z),.028,.004) for s in(-1,1) for z in np.linspace(.18,.84,8)]+[cone((x,.02,.93),(x,-.06,.935),.025,.004) for x in(-.07,.07)];o.append((join(0,*T),white));o.append((join(0,*[ell((s*.055,.155,.89),(.025,.02,.025)) for s in(-1,1)]),dark))
    for s in(-1,1): o+=eye((s*.155,.27,.115),.072,(s*.5,.1,1),(240,190,20),.6,lid=F,cover=.4)
    return o
def cowcroc(): # snake
    F=crocskin();Be=M((196,190,110),(244,240,176));t=join(.16,ell((0,.72,-.05),(.42,.56,.38)),ell((0,1.12,.0),(.35,.3,.3)),tube([(0,.4,-.3),(.1,.2,-.75),(.5,.14,-1.0)],[.25,.16,.04]));A=join(.02,arm([(-.34,1.1,0),(-.62,.86,.12),(-.42,.72,.4)],.085,1,'fist',1.1),arm([(.34,1.1,0),(.64,.9,.1),(.7,1.18,.3)],.085,-1,'fist',1.1))
    o=[(join(.05,t,A),over(F,lambda p,n:step(.26,.2,np.abs(X(p)))*step(.2,.5,n[...,2])*step(1.3,1.2,Y(p)),over(Be,lambda p,n:step(.7,.95,sin(Y(p)*36))*.5,(130,124,60))))]+place(crochead(F,Be),(0,1.46,.08),rot(4,0,0),1.05)+cowboy((0,1.76,.02),.32,.95,(-10,3))
    vest=cut(join(.1,ell((0,.88,-.04),(.45,.42,.41))),lambda p:np.maximum(np.abs(X(p))-.24,-Z(p)),.03);o.append((lambda p:np.maximum(vest(p),.58-Y(p)),M((96,46,20),(168,96,48),12)));star=[(sin(i*pi/5)*(.1 if i%2==0 else .045),cos(i*pi/5)*(.1 if i%2==0 else .045)) for i in range(10)]
    o.append((poly(star,-.02,.02,.012,rot(-6,26,0),tuple(on(vest,.33,.98)+V(0,0,.01))),gold()));return o+legs(.22,.4,F,None,.12,14,.0,.03,1,'boot')
def crocplane(): # whale
    F=over(crocskin((52,72,66),(150,176,160)),lambda p,n:step(-.1,-.25,Z(p)),over(metal((86,96,104),(196,210,206)),lambda p,n:np.maximum(step(.012,.004,np.abs(((Z(p)*4)%1)-.5)/4),step(.012,.004,np.abs(Y(p)-1.0))),(44,54,60)));Be=M((196,200,160),(244,246,214));b=join(.12,tube([(0,1.0,-1.15),(0,1.0,-.6),(0,1.0,.2),(0,1.05,.5)],[.12,.27,.32,.27]))
    S=over(metal((86,96,104),(200,212,208)),lambda p,n:step(.014,.005,np.abs(np.abs(X(p))-.62)),(44,54,60));w=join(.03,*[poly([(0,.26),(s*1.18,-.06),(s*1.24,-.26),(s*1.1,-.28),(0,-.2)][::s],-.035,.035,.03,rot(-90,0,0),(0,.96,-.05)) for s in(-1,1)],*[poly([(0,.12),(s*.5,-.06),(s*.52,-.18),(0,-.14)][::s],-.028,.028,.024,rot(-90,0,0),(0,1.05,-1.0)) for s in(-1,1)]);tl=fin([(.16,0),(-.1,.5),(-.26,.5),(-.18,0)],(0,1.1,-.95),.03,None,.026)
    st=over(S,lambda p,n:np.maximum(step(.012,.004,np.abs(np.hypot(np.abs(X(p))-.84,Z(p)+.14)-.1)),step(.09,.08,np.hypot(np.abs(X(p))-.84,Z(p)+.14))*.9)*step(.3,.6,np.abs(n[...,1])),(230,120,30))
    o=[(b,F),(w,st),(tl,over(S,lambda p,n:step(1.38,1.42,Y(p)),(230,120,30)))]+place(crochead(crocskin((52,72,66),(150,176,160)),Be,1.),(0,1.1,.55),None,1.)
    P=[]
    for s in(-1,1):
        c=V(s*.62,.86,.12);o.append((lathe([(0,-.22),(.1,-.18),(.13,.0),(.12,.2),(0,.24)],.03,c,rot(90,0,0)),metal()));o.append((join(.01,ell(c+V(0,0,.27),(.05,.05,.07)),*[ell(c+rot(0,0,a)@V(0,.17,.27),(.035,.17,.012),rot(0,28,a)) for a in(20,140,260)]),M((130,60,20),(236,150,60))))
    o.append((ell((0,1.29,-.12),(.17,.15,.28)),lambda p,n:mix(rgb(30,90,150),rgb(190,236,255),step(-.1,.8,n[...,1]))));o+=[(join(0,*[tube([(x,.75,z),(x*1.2,.2,z)],[.045,.04],1) for x,z in((.2,-.2),(-.2,-.2),(0,.42))]),metal()),(join(0,*[lathe([(0,-.05),(.13,-.05),(.13,.05),(0,.05)],.03,(x*1.2,.14,z),rot(0,0,90)) for x,z in((.2,-.2),(-.2,-.2),(0,.42))]),M((16,16,20),(70,70,82)))];return o
B=dict(camel=giraffe_,unicorn=horse,popsicle=alpaca,yeti=llama,cactus=cactusllama,dodo=elephant,mammoth=cactusphant,vacuum=holophant,trex=trex,baby=dragon,snake=cowcroc,whale=crocplane)
