from kit import *
from sea import SIDE,fin
def tabby(a,b,s,k=1.):
    F=fur(a,b);return over(F,lambda p,n:step(.35,.75,sin(Y(p)*15*k+Z(p)*7*k+3.2*fbm(p*2.6)))*.75*step(.45,.1,n[...,2]*step(.2,-.2,Y(p)*0+0)+0),fur(s,tuple(np.array(s)*1.4)))
def tabbyhead(a,b,s):
    F=fur(a,b);S=fur(s,tuple(np.minimum(255,np.array(s)*1.4)))
    o=over(F,lambda p,n:step(.3,.7,sin(X(p)*32))*step(.14,.2,Y(p))*step(.2,.12,np.abs(X(p)))*step(-.05,.1,Z(p))*.9,S)
    return over(o,lambda p,n:step(.3,.7,sin(Y(p)*26+np.abs(X(p))*6))*step(.3,.38,np.abs(X(p)))*step(.18,.1,Y(p))*.85,S)
def sitbody(F,k=1.,tail=True): # sitting, front legs straight
    b=join(.16,ell((0,.52,-.12),(.44,.5,.42)),ell((0,.88,.0),(.32,.36,.3)),*[ell((s*.34,.26,-.02),(.2,.27,.32)) for s in(-1,1)])
    b=join(.07,b,*[tube([(s*.17,.8,.18),(s*.18,.4,.3),(s*.18,.1,.34)],[.13,.115,.11]) for s in(-1,1)],*[ell((s*.18,.075,.42),(.115,.075,.14)) for s in(-1,1)],*[ell((s*.4,.07,.24),(.11,.07,.17)) for s in(-1,1)])
    if tail: b=join(.06,b,tube([(0,.2,-.45),(.3,.14,-.62),(.62,.16,-.4),(.72,.3,-.2)],[.11,.1,.09,.06]))
    return b
def fly(F,belly,ph,arm_=1): # a body flying forwards and up, arms out
    b=join(.13,tube([(0,.55,-.42),(0,.85,-.1),(0,1.12,.12)],[.24,.29,.25]))
    b=join(.06,b,tube([(-.2,1.08,.12),(-.46,1.2,.34),(-.6,1.42,.58)],[.13,.1,.1]),tube([(.2,1.05,.12),(.5,.98,.2),(.74,1.1,.34)],[.13,.1,.1]),ell((-.62,1.46,.62),(.11,.12,.11)),ell((.78,1.13,.37),(.11,.11,.11)))
    b=join(.06,b,tube([(-.14,.6,-.4),(-.26,.36,-.52),(-.3,.2,-.72)],[.14,.11,.09]),tube([(.14,.6,-.4),(.3,.42,-.4),(.34,.18,-.5)],[.14,.11,.09]),ell((-.3,.17,-.72),(.1,.12,.12)),ell((.35,.15,-.48),(.1,.12,.12)),tube([(0,.55,-.62),(.0,.5,-.95),(.12,.78,-1.12)],[.08,.07,.05]))
    return [(b,over(F,lambda p,n:step(.17,.1,np.abs(X(p)))*step(.1,.45,n[...,2])*step(.55,.7,Y(p)),belly))]
def cape_(pts,w0,w1,mat): # a waving cape: a middle line and the width
    c=curve(pts,10);N=len(c)
    def f(p):
        d=np.full(p.shape[:-1],9.)
        for i in range(N-1):
            a,b=c[i],c[i+1];t=unit(b-a);sd=V(1,0,0);u=np.cross(sd,t);L=np.linalg.norm(b-a);q=p-(a+b)/2;x=q@sd;w=w0+(w1-w0)*i/N
            h=.05*sin(x*17+i*.25)*i/N;dd=np.stack([np.maximum(np.abs(x)-w,0),np.maximum(np.abs(q@t)-L*.55,0),q@u-h],-1);d=np.minimum(d,ln(dd)*.8)
        return d-.022
    return (f,mat)
GRAY=((112,98,86),(186,170,152),(58,46,40))
def herocat():
    T=tabby(*GRAY);W=fur((226,220,212),(255,255,252));o=fly(T,W,0);h,_=cathead(tabbyhead(*GRAY),muz=W,iris=(120,180,60),angry=1)
    o+=place(h,(0,1.5,.36),rot(4,0,-6),.98)
    o.append(cape_([(0,1.2,-.1),(0,1.2,-.5),(0,1.0,-.95),(0,1.12,-1.3)],.3,.62,M((130,8,18),(230,32,44))));o.append((join(.02,ring((0,1.2,.1),.27,.045,rot(28,0,0)),ell((0,1.08,.4),(.07,.07,.04))),over(M((130,8,18),(230,32,44)),lambda p,n:step(.34,.36,Z(p))*step(.1,.08,np.abs(X(p))),gold())))
    fl=[(join(.05,*[cone((x,y,z),(x*1.15,y-.16,z-.42),.085,.012) for x,y,z in((-.3,.14,-.8),(.35,.12,-.56))]),lambda p,n:mix(rgb(255,230,120),rgb(255,84,14),step(-.8,-1.1,Z(p))))]
    return o+fl
def jetcat():
    A=((176,92,34),(244,172,96),(116,52,18));T=tabby(*A);W=fur((232,214,190),(255,250,240));b=join(.12,ell((0,.95,0),(.3,.42,.27)),ell((0,.72,0),(.31,.28,.28)))
    b=join(.06,b,*[tube([(s*.22,1.12,.04),(s*.5,.95,.2),(s*.6,1.14,.38)],[.12,.1,.1]) for s in(-1,1)],*[tube([(s*.17,.62,.05),(s*.25,.42,.2),(s*.24,.2,.08)],[.15,.12,.1]) for s in(-1,1)],*[ell((s*.61,1.18,.4),(.11,.115,.11)) for s in(-1,1)],*[ell((s*.24,.17,.13),(.115,.09,.16)) for s in(-1,1)],tube([(0,.62,-.22),(-.2,.5,-.55),(-.42,.7,-.72)],[.08,.075,.05]))
    o=[(b,over(T,lambda p,n:step(.22,.16,np.abs(X(p)))*step(.2,.6,n[...,2]),W))];h,_=cathead(tabbyhead(*A),muz=W,iris=(230,150,30));o+=place(h,(0,1.6,.08),None,1.02)
    for s in(-1,1): o+=rocket((s*.25,.6,-.42),.92,rot(8,0,s*-6))
    st=join(0,*[tube([on(b,s*.2,1.2,.01),on(b,s*.21,1.0,.01),on(b,s*.2,.74,.01)],[.04]*3) for s in(-1,1)],tube([on(b,-.2,.92,.01),on(b,0,.92,.01),on(b,.2,.92,.01)],[.035]*3));return o+[(st,M((70,40,20),(140,86,46))),(ell(on(b,0,.92,.02),(.06,.06,.035)),metal())]
def cowcat():
    A=((186,150,112),(246,222,186),(148,92,48));T=tabby(*A);W=fur((236,226,212),(255,255,250));b=sitbody(T);o=[(b,over(T,lambda p,n:step(.2,.12,np.abs(X(p)))*step(.2,.5,n[...,2])*step(.3,.5,Y(p)),W))]
    h,_=cathead(tabbyhead(*A),muz=W,iris=(196,140,40),angry=.6);o+=place(h,(0,1.42,.12),None,1.05)+cowboy((0,1.76,.08),.36,.98,(-8,4))
    ban=over(M((150,16,20),(236,48,44)),lambda p,n:step(.09,.07,np.hypot(((X(p)*7)%1)-.5,((Y(p)*7)%1)-.5)*.5),(255,255,255));t=on(b,0,1.0)
    return o+[(join(.05,ring((0,1.08,.04),.31,.075,rot(14,0,0)),poly([(-.25,.12),(.25,.12),(0,-.26)],-.035,.035,.03,rot(-16,0,0),(0,1.0,.37))),ban)]
def ghostcat():
    G=lambda p,n:mix(mix(rgb(120,200,255),rgb(240,250,255),step(.1,.95,n[...,2])),rgb(70,130,255),step(.45,.0,Y(p))*.75);b=join(.15,ell((0,.95,0),(.4,.5,.36)),tube([(0,.62,-.02),(.1,.36,-.02),(-.08,.18,.02),(-.26,.03,.06)],[.36,.25,.14,.04]),*[tube([(s*.3,1.1,.05),(s*.56,.98,.2),(s*.66,1.16,.34)],[.13,.11,.07]) for s in(-1,1)])
    h,_=cathead(G,inner=(150,190,255),muz=G,iris=(60,140,255),nose=(110,150,240),whisk=True);return [(b,G)]+place(h,(0,1.62,.05),None,1.05)
def kingcat():
    K=fur((14,14,20),(66,64,82));b=sitbody(K);h,_=cathead(K,inner=(120,80,96),muz=fur((30,30,40),(86,84,102)),iris=(196,226,40),nose=(70,50,62),angry=1.2);o=[(b,K)]+place(h,(0,1.42,.12),None,1.08)+crown((0,1.8,.08),.3,.9,(-6,0),gem=((140,10,40),(255,90,120)))
    return o+chain(join(.0,b,at(ell((0,0,0),.3),(0,1.2,.16))),[(-.3,1.12),(-.24,.92),(0,.76),(.24,.92),(.3,1.12)],1.25,True)
def ufo(R=1.05,a=(96,104,130),b=(206,214,234),lights=((60,255,170),(210,255,235)),c=(0,.62,0),k=.36):
    o=[(lathe([(0,-.2),(R*.35,-.2),(R*.62,-.12),(R*.98,.02),(R,.06),(R*.72,.16),(k+.08,.24),(k,.24),(k*.9,.08),(0,.08)],.03,c),over(metal(a,b),lambda p,n:step(.02,.01,np.abs(np.hypot(X(p),Z(p))-R*.74))*.7,(50,56,80)))]
    o.append((join(0,*[ell(V(*c)+V(sin(i*pi/6)*R*.86,.115,cos(i*pi/6)*R*.86),(.07,.045,.07)) for i in range(12)]),M(*lights)));o.append((ring(V(*c)+V(0,.245,0),k+.05,.045),metal((80,86,110),(230,236,250))))
    o.append((lathe([(0,-.32),(R*.3,-.32),(R*.36,-.18),(0,-.18)],.03,c),M(*lights)));o.append((join(0,*[tube([V(*c)+V(sin(a_)*R*.45,-.12,cos(a_)*R*.45),V(*c)+V(sin(a_)*R*.62,-.5,cos(a_)*R*.62)],[.045,.035],1) for a_ in(pi/3,pi,5*pi/3)],*[ell(V(*c)+V(sin(a_)*R*.63,-.56,cos(a_)*R*.63),(.1,.055,.1)) for a_ in(pi/3,pi,5*pi/3)]),metal((60,66,86),(180,188,210))));return o
def glassrim(c,r,h): # the frame of a dome that is open in front, so the pilot stays easy to see
    c=V(*c);arc=lambda a:[tuple(c+V(sin(a)*r*cos(t),h*sin(t),cos(a)*r*cos(t))) for t in np.linspace(0,pi/2,7)]
    return [(join(0,*[tube(arc(a),[.028]*7,4) for a in(pi*.62,pi*1.38,pi)],ell(c+V(0,h,0),(.07,.05,.07))),metal((120,150,190),(236,248,255)))]
def ufocat():
    A=((150,96,56),(232,186,138),(92,50,28));T=tabbyhead(*A);W=fur((232,220,206),(255,252,246));h,_=cathead(T,muz=W,iris=(110,180,70));o=ufo(1.08)
    return o+[(ell((0,.86,-.02),(.3,.26,.26)),tabby(*A))]+place(h,(0,1.3,.02),None,.9)+[(join(0,*[ell((s*.24,.9,.32),(.1,.085,.11)) for s in(-1,1)]),W)]+glassrim((0,.88,0),.5,1.08)
def boscat():
    A=((196,116,52),(250,196,126),(140,70,26));T=tabby(*A);W=fur((236,226,212),(255,255,250));b=sitbody(T)
    cal=over(over(fur((230,220,206),(255,255,250)),lambda p,n:step(.02,.1,X(p)+.1*sin(Y(p)*9))*step(-.08,.05,Y(p)+0*X(p)),fur(*A[:2])),lambda p,n:step(-.06,-.14,X(p)+.06*sin(Y(p)*8))*step(.0,.1,Y(p)),fur((40,30,28),(96,76,66)))
    h,_=cathead(cal,muz=W,glass=True);o=[(b,over(T,lambda p,n:step(.24,.16,np.abs(X(p)))*step(.2,.5,n[...,2]),W))]+place(h,(0,1.42,.12),None,1.12)
    return o+chain(join(.0,b,at(ell((0,0,0),.3),(0,1.2,.16))),[(-.3,1.12),(-.26,.94),(-.1,.8),(.1,.8),(.26,.94),(.3,1.12)],1.5)
def neoncat():
    G=lambda p,n:mix(mix(rgb(120,210,255),rgb(26,70,240),step(.2,.9,n[...,2])),rgb(10,24,150),step(.6,.0,Y(p))*.6);H=lambda p,n:mix(rgb(120,214,255),rgb(24,74,240),step(.25,.92,n[...,2]))
    b=join(.14,ell((0,.6,0),(.46,.58,.38)),*[tube([(s*.36,.86,0),(s*.62,.62,.1),(s*.58,.34,.26)],[.15,.12,.11]) for s in(-1,1)],*[ell((s*.22,.09,.1),(.17,.1,.24)) for s in(-1,1)])
    h,f=cathead(H,inner=(150,230,255),muz=H,glass=True,mouth=False,whisk=False,nose=(150,220,255));m=[(tube(curveon(f,np.linspace(-.17,.17,7),[-.2,-.25,-.275,-.28,-.275,-.25,-.2]),[.012,.02,.024,.024,.024,.02,.012],4),flat((214,246,255)))]
    bolt=poly([(.05,.3),(-.16,-.03),(-.02,-.03),(-.06,-.3),(.17,.06),(.03,.06)],-.03,.03,.02,None,(0,.68,.38));return [(b,G)]+place(h+m,(0,1.4,.06),None,1.18)+[(bolt,M((190,240,255),(255,255,255)))]
def buff(F,belly,k=1.): # huge muscles
    mu=[ell((s*.24,1.18,.17),(.29,.21,.19),rot(0,0,s*-8)) for s in(-1,1)]
    b=join(.13,ell((0,.86,0),(.36,.42,.26)),ell((0,1.15,-.05),(.56,.32,.27)),ell((0,.56,0),(.34,.2,.25)));b=join(.05,b,*mu);b=join(.05,b,*[ell((s*.105,.98-.14*i,.225-.012*i),(.1,.07,.07)) for s in(-1,1) for i in range(3)])
    b=join(.07,b,*[ell((s*.66,1.27,-.02),(.24,.23,.23)) for s in(-1,1)],*[ell((s*.84,1.0,.03),(.19,.25,.2),rot(0,0,s*14)) for s in(-1,1)],*[join(.05,ell((s*.88,.66,.13),(.155,.25,.155),rot(-20,0,s*-6)),fist((s*.84,.41,.22),1.35,-s)) for s in(-1,1)])
    b=join(.07,b,*[ell((s*.23,.42,.02),(.2,.27,.22)) for s in(-1,1)],*[tube([(s*.25,.32,0),(s*.27,.1,0)],[.14,.115],1) for s in(-1,1)],*[ell((s*.29,.07,.11),(.14,.075,.21),rot(0,s*14,0)) for s in(-1,1)],*[tube([(s*.12,1.38,-.05),(s*.34,1.42,-.08),(s*.6,1.4,-.05)],[.16,.13,.1]) for s in(-1,1)])
    return b,over(F,lambda p,n:step(.42,.3,np.abs(X(p)))*step(.35,.7,n[...,2])*step(.4,.55,Y(p))*.7,belly)
def shiba(gold_=False):
    A=((196,108,42),(250,184,104)) if not gold_ else ((214,132,20),(255,218,96));F=fur(*A);W=fur((236,212,176),(255,248,232)) if not gold_ else fur((250,206,96),(255,246,190));b,col=buff(F,W)
    H=over(F,lambda p,n:np.maximum(step(.03,-.03,np.hypot((np.abs(X(p))-.27)/.23,(Y(p)+.12)/.2)-1),step(.03,-.03,np.hypot((np.abs(X(p))-.15)/.075,(Y(p)-.19)/.04)-1))*step(.1,.3,Z(p)),W)
    h,f=cathead(H,inner=(236,190,150),muz=W,ears='dog',nose=(40,28,28),iris=(70,36,14),whisk=False,mouth=not gold_,lids=False)
    if gold_: h+=smile(f,0,-.24,.13,.05,.016)
    o=[(b,col)]+place(h,(0,1.66,.1),None,.86)
    return o
def bearshiba(): return shiba()+[(join(.0,*[tube([(-.02,1.3,.0)]*2,[.0,.0],1)]),dark)][:0]
def gold_doge():
    o=shiba(True);body=o[0][0];o+=chain(body,[(-.32,1.4),(-.24,1.24),(0,1.1),(.24,1.24),(.32,1.4)],1.35,True);G=gold()
    belt=lathe([(0,.55),(.42,.55),(.42,.66),(0,.66)],.02,sz=.8);o+=[(belt,M((90,10,20),(190,30,44))),(lathe([(0,-.03),(.17,-.03),(.17,.03),(0,.03)],.02,(0,.61,.34),rot(90,0,0)),over(G,lambda p,n:step(.012,.004,np.abs(np.hypot(X(p),Y(p)-.61)-.125)),(150,84,8))),(ell((0,.61,.38),(.06,.07,.03)),M((20,110,220),(150,220,255)))]
    return o+crown((0,1.98,.06),.24,.85,(-6,0),gem=((20,110,220),(150,220,255)))
def raccoon():
    F=fur((70,68,76),(162,158,166));b=sitbody(F,tail=False);t=tube([(0,.2,-.4),(.36,.2,-.62),(.7,.5,-.5),(.74,.86,-.36)],[.14,.17,.17,.08]);tc=lambda p,n:mix(fur((150,146,152),(206,202,208))(p,n),fur((26,24,30),(66,62,70))(p,n),step(-.2,.2,sin(Y(p)*13+X(p)*9)))
    W=fur((206,204,210),(255,255,255));H=over(over(F,lambda p,n:step(.04,-.02,np.hypot(X(p)/.5,(Y(p)+.02)/.27)-1)*step(.05,.2,Z(p)),W),lambda p,n:step(.03,-.03,np.hypot((np.abs(X(p))-.23)/.22,(Y(p)-.0+.25*(np.abs(X(p))-.2))/.15)-1)*step(.05,.2,Z(p)),fur((18,16,22),(56,52,62)))
    h,f=cathead(H,inner=(210,206,214),muz=W,ears='bear',nose=(36,30,34),glass=True);o=[(b,over(F,lambda p,n:step(.24,.14,np.abs(X(p)))*step(.2,.5,n[...,2]),fur((140,136,144),(200,196,204)))),(t,tc)]
    sack=join(.05,ell((-.62,.32,.12),(.28,.32,.26)),cone((-.58,.6,.14),(-.52,.74,.16),.09,.13));o+=place(h,(0,1.4,.12),None,1.12)
    return o+[(sack,over(M((120,84,40),(204,158,92),14),lambda p,n:step(.025,.01,np.minimum(np.abs(np.hypot((X(p)+.62),(Y(p)-.3))-.12),np.where(np.abs(Y(p)-.3)<.17,np.abs(X(p)+.62),1)))*step(.3,.5,n[...,2]),(60,110,40))),(ring((-.565,.63,.145),.085,.022),M((90,60,30),(160,116,66)))]
def donCapy():
    F=fur((120,66,28),(214,136,68));b=sitbody(F,tail=False);b=join(.1,b,ell((0,.58,-.05),(.5,.54,.46)),ell((0,.98,.04),(.36,.36,.33)))
    hd=join(.14,ell((0,1.42,.12),(.34,.32,.38)),box((0,1.33,.46),(.235,.215,.24),.14,rot(6,0,0)));hd=join(.04,hd,*[ell((s*.27,1.69,-.02),(.1,.11,.06)) for s in(-1,1)]);tip=lambda p,n:step(.5,.66,Z(p))*step(1.62,1.4,Y(p))*.7
    o=[(b,F),(hd,over(F,tip,(70,40,28)))]+glasses(hd,0,1.53,.27,.22,.08,z=.52,ear=.42)
    o.append((join(0,*[ell(on(hd,s*.085,1.4,.0),(.045,.03,.03)) for s in(-1,1)],tube(curveon(hd,[-.17,-.08,0,.08,.17],[1.23,1.2,1.21,1.2,1.24]),[.01,.015,.016,.015,.01]),tube(curveon(hd,[0,0],[1.36,1.21]),[.012,.012],2)),dark))
    return o+chain(join(0,b,hd),[(-.36,1.12),(-.28,.9),(0,.74),(.28,.9),(.36,1.12)],1.6,True)+tophat((0,1.73,.06),.27,.24,.95,(-8,-6),(110,56,20),(196,122,60),(40,22,14),True)
B=dict(cloud=herocat,phoenix=jetcat,fox=cowcat,lantern=ghostcat,rabbit=kingcat,robocat=ufocat,lion=boscat,ghost=neoncat,bear=bearshiba,goldbat=gold_doge,mole=raccoon,dragon=donCapy)
