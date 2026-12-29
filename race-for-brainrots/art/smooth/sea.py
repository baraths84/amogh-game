from kit import *
SIDE=np.array([[0,0,-1],[0,1,0],[1,0,0]],float) # a flat outline seen from the side: x of the outline is z
def fin(pts,c,t=.05,R=None,rd=.045): 
    P=[(x,y) for x,y in pts];return poly(P,-t,t,rd,SIDE if R is None else R@SIDE,c)
def jawteeth(q,c,yu,yl,n=9,wide=1.25,r=.032,h=.075,inn=.02,slope=0): # teeth that stand on the edges of a mouth
    c=V(*c);t=[]
    for y,d,m in((yu,-1,n),(yl,1,n-1)):
        for a in np.linspace(-wide,wide,m):
            v=V(sin(a),0,cos(a));o=V(c[0],y,c[2])+v*2.2;p=V(*hit(q,o[0],o[1]+slope*cos(a),o[2],tuple(-v)))
            if np.hypot(p[0]-c[0],p[2]-c[2])>1.2: continue
            p=p-v*(inn+r*.6);k=1-.35*abs(a)/wide;t.append(cone(p+V(0,-.02*d,0),p+V(0,h*d*k,0)+v*.004,r*k,.004))
    return (join(0,*t),flat((252,250,240),.02))
def sharkbody(up=0,open_=1.,fat=1.):
    b=join(.25,ell((0,.98,.12),(.42*fat,.4*fat,.78)),ell((0,1.08,.74),(.31,.2,.52),rot(-5,0,0)),tube([(0,.98,-.3),(0,1.03,-.75),(0,1.1,-1.12)],[.34,.2,.09]))
    b=join(.06,b,ell((0,.76,.72),(.25,.1,.36),rot(-10,0,0)))
    b=join(.1,b,fin([(.26,0),(.02,.44),(-.12,.52),(-.24,.48),(-.2,.26),(-.34,0)],(0,1.28,-.04)),fin([(.12,0),(-.2,.62),(-.32,.64),(-.2,.2),(-.18,.0),(-.27,-.34),(-.36,-.36),(-.12,-.16)],(0,1.12,-1.08),.035,None,.035))
    b=join(.07,b,*[lathe([(0,-.5),(.1,-.42),(.18,-.1),(.17,.1),(0,.16)],.02,(s*.46,.8,.12),rot(-24,0,s*56),1,.2) for s in(-1,1)])
    hole=join(.03,ell((0,.865,.95),(.33,.07*open_,.5),rot(-7,0,0)));q=cut(b,hole,.02)
    return b,q,hole
def sharkpaint(a,b_,belly=((214,222,232),(250,252,255)),extra=None,hole=None):
    base=M(a,b_,4,.45)
    if extra: base=over(base,*extra)
    o=over(base,lambda p,n:step(.03,-.05,Y(p)-.93+.06*Z(p)-.1*step(.5,1.1,Z(p))+.02*sin(Z(p)*9))*step(-1.05,-.75,Z(p))*np.maximum(step(.45,.1,n[...,1]),step(.45,.4,np.abs(X(p)))),M(*belly))
    o=over(o,lambda p,n:np.maximum.reduce([step(.014,.006,np.abs(Z(p)-.27+i*.085+.25*(Y(p)-.95)**2))*step(.19,.14,np.abs(Y(p)-1.0)) for i in range(4)])*step(.3,.6,np.abs(X(n))),(60,72,92))
    return over(o,lambda p,n:step(.012,-.012,hole(p)),lambda p,n:mix(rgb(230,96,104),rgb(96,14,24),step(1.3,.75,Z(p))))
def sharkeyes(b,glass=False,iris=(20,24,34),angry=1,y=1.14,z=.72):
    o=[]
    for s in(-1,1): q=hit(b,s*2,y,z,(-s,0,0),-.045);o+=eye(q,.08,(s*.8,.05,.6),iris,1.05,lid=None)
    if angry: o.append((join(0,*[tube([hit(b,s*2,y+.03,z-.12,(-s,0,0),-.0),hit(b,s*2,y+.08,z,(-s,0,0),.02),hit(b,s*2,y+.045,z+.12,(-s,0,0),.0)],[.02,.035,.02]) for s in(-1,1)]),flat((44,54,72))))
    return o
def sharkwalk(a,b_,shoes,extra=None,belly=None,open_=1.,teeth=9,glass=False):
    b,q,h=sharkbody(0,open_);pa=sharkpaint(a,b_,belly or ((214,222,232),(250,252,255)),extra,h)
    o=[(q,pa),jawteeth(q,(0,0,.72),.985,.80,teeth+2,1.35,.036,.1)]+(sharkeyes(b) if not glass else [])
    for z,k in((.42,1),(-.42,1)): o+=legs(.2,.72,M(tuple(np.array(a)*.8),b_),shoes,.085,8,z,.0,1.15*k,wide=1.1)
    return o,b
def shark(): return sharkwalk((52,72,104),(116,146,184),((26,104,224),(250,250,252)))[0]
def anchor(): # tiger shark, green
    st=lambda p,n:step(.12,.3,sin(Z(p)*15+2.5*fbm(p*3)+2*Y(p)))*step(.95,1.1,Y(p)+.05*sin(Z(p)*15))
    return sharkwalk((24,116,52),(92,206,96),((26,96,226),(250,250,252)),(st,(10,58,34)))[0]
def parrot(): # the one with the sombrero
    o,b=sharkwalk((62,70,84),(140,152,170),((244,246,250),(240,104,24)));c=V(0,1.32,.56)
    def zig(p,n): 
        a=np.arctan2(X(p),Z(p));r=np.hypot(X(p),Z(p));k=np.abs(((a/(2*pi)*18)%1)-.5)*2
        return r,k
    base=M((214,150,60),(255,222,140),14)
    def col(p,n):
        r,k=zig(p,n);o=base(p,n);o=mix(o,rgb(214,30,34),step(.035,.02,np.abs(r-.74)));o=mix(o,rgb(20,140,74),step(.03,.018,np.abs(r-.6-.09*k)));o=mix(o,rgb(214,30,34),step(.02,.012,np.abs(Y(p)-.16))*step(.4,.3,r));return mix(o,rgb(250,250,240),step(.016,.01,np.abs(Y(p)-.24))*step(.4,.3,r))
    brim=lambda p:np.maximum(np.abs(Y(p)-.26*np.clip(np.hypot(X(p),Z(p))/.92,0,1)**3)-.035,np.hypot(X(p),Z(p))-.92)*.75-.012
    hat=join(.06,brim,lathe([(0,0),(.3,0),(.25,.25),(.14,.46),(0,.5)],.05));bob=join(0,*[ell((sin(i*pi/9)*.93,.23,cos(i*pi/9)*.93),.036) for i in range(18)])
    return o+place([(hat,col),(bob,M((190,20,30),(255,90,80)))],c,rot(-8,0,0))
def chest(): # king of the sea, golden belly
    o,b=sharkwalk((36,40,66),(92,104,158),((236,176,34),(255,250,236)),(lambda p,n:step(.62,.72,noise(p*7))*step(1,1.15,Y(p)),(150,160,220)),((236,190,90),(255,240,190)))
    return o+crown((0,1.3,.5),.27,.95,(-8,0))
def upright(a,b_,open_=True,belly=((222,228,236),(252,252,255)),extra=None): # a shark head on a standing body, seen from the front
    hd=join(.16,ell((0,1.62,.05),(.4,.36,.42)),ell((0,1.66,.52),(.27,.2,.44),rot(-8,0,0)),ell((0,1.42,.3),(.3,.16,.34)))
    return hd
def koi(): # stands up straight and laughs
    a,b_=(28,72,150),(92,164,236)
    body=join(.2,ell((0,.98,0),(.46,.6,.4)),ell((0,1.55,.05),(.42,.42,.42)),ell((0,1.72,.42),(.3,.23,.46),rot(-14,0,0)),tube([(0,.7,-.25),(0,.62,-.65),(0,.8,-1.0)],[.3,.17,.08]))
    body=join(.08,body,fin([(.16,0),(-.1,.5),(-.22,.52),(-.18,.2),(-.3,-.1)],(0,1.55,-.34)),fin([(.1,0),(-.14,.46),(-.26,.48),(-.18,.1),(-.3,-.26),(-.16,-.24)],(0,.8,-.95),.035,None,.035))
    body=join(.06,body,ell((0,1.27,.4),(.24,.09,.34),rot(8,0,0)));hole=ell((0,1.45,.62),(.34,.115,.44),rot(-4,0,0));q=cut(body,hole,.02)
    pt=over(over(M(a,b_,4),lambda p,n:step(.02,-.03,np.abs(X(p))-.3+.12*(Y(p)-1)**2)*step(0,.3,Z(n))*step(1.62,1.5,Y(p)-.05*Z(p)),M((214,224,238),(252,253,255))),lambda p,n:step(.012,-.012,hole(p)),lambda p,n:mix(rgb(240,100,108),rgb(90,12,22),step(1.0,.4,Z(p))))
    o=[(q,pt),jawteeth(q,(0,0,.38),1.6,1.33,10,1.3,.036,.1),(ell((0,1.36,.52),(.13,.045,.22)),M((206,60,72),(250,130,136)))]
    for s in(-1,1): e=hit(body,s*2,1.8,.34,(-s,0,0),-.05);o+=eye(e,.095,(s*.75,.05,.7),(24,60,110),.8,lid=M(a,b_),cover=.3)
    fins=join(.03,*[tube([(s*.4,1.15,0),(s*.72,1.12,.12),(s*.98,1.32,.2)],[.12,.12,.045]) for s in(-1,1)])
    return o+[(fins,M(a,b_))]+legs(.2,.5,M(a,b_),((24,96,224),(250,250,252)),.1,14,.02,.02,1.25)
def cannon(): # the boss shark in a suit
    t=join(.2,ell((0,.72,0),(.6,.72,.4)),ell((0,1.05,0),(.72,.3,.38)),ell((0,.2,0),(.5,.3,.36)));o=suit(t,1.2,.55,((12,14,30),(46,52,88)),((120,12,24),(208,40,50)))
    nk=join(.15,ell((0,1.5,.0),(.36,.36,.36)),ell((0,1.72,.05),(.37,.32,.42)),ell((0,1.74,.52),(.28,.19,.46),rot(-4,0,0)));nk=join(.08,nk,fin([(.15,0),(-.06,.4),(-.17,.42),(-.2,.0)],(0,1.92,-.12)))
    nk=join(.05,nk,ell((0,1.46,.36),(.24,.08,.34)));hole=ell((0,1.56,.6),(.33,.045,.44),rot(-2,0,0));q=cut(nk,hole,.02)
    pt=over(over(M((66,78,100),(142,156,182),4),lambda p,n:step(.03,-.03,Y(p)-1.66),M((206,214,226),(248,250,255))),lambda p,n:step(.012,-.012,hole(p)),(110,20,30))
    o+=[(q,pt),jawteeth(q,(0,0,.38),1.63,1.50,10,1.3,.034,.085)]+sharkeyes(nk,y=1.83,z=.42)
    J=M((12,14,30),(46,52,88),9,.3)
    A=join(.03,*[tube([(s*.6,1.12,0),(s*.86,.8,.1),(s*.8,.42,.3)],[.19,.165,.14]) for s in(-1,1)]);C=join(0,*[tube([(s*.8,.42,.3),(s*.79,.36,.33)],[.125,.125],1) for s in(-1,1)])
    H=join(0,*[hand((s*.785,.34,.34),(0,-1,.35),-s,1.25) for s in(-1,1)])
    return o+collar((0,1.18,.02),.4,1.5)+[(A,J),(C,white),(H,M((66,78,100),(142,156,182)))]+[(join(0,*[box((s*.24,.05,.1),(.19,.07,.3),.06) for s in(-1,1)]),M((8,8,12),(50,50,62)))]
def fishbody(a,b_,belly,sc=(0,0,0),up=1.05,L=1.,scale=True,lip=True,ey=(20,16,18)):
    c=V(0,up,0);b=join(.2,ell(c,(.3,.46,.78*L)),ell(c+V(0,-.03,.5*L),(.25,.33,.4)))
    base=M(a,b_,4)
    def col(p,n):
        q=p-c;o=mix(base(p,n),M(*belly)(p,n),step(-.02,-.34,Y(q)+.08*sin(Z(q)*3)))
        if scale:
            u=Z(q)*11;v=Y(q)*12;r=np.floor(v);u=u+.5*(r%2);d=np.hypot((u%1)-.5,(v%1)-.05)
            o=mix(o,o*.68,step(.42,.56,d)*step(.42,.3,Z(q))*step(.3,.6,np.abs(X(n)))*.85)
        return mix(o,o*.55,step(.016,.005,np.abs(np.hypot((Z(q)-.36*L)*1.0,Y(q)*.8)-.27)*1.)*step(.3*L,.24*L,Z(q))*step(.3,.6,np.abs(X(n))))
    F=join(.02,fin([(.38,0),(.22,.3),(-.1,.36),(-.42,.2),(-.5,.0)],c+V(0,.4,-.02),.03,None,.025),fin([(0,.08),(-.24,.42),(-.56,.56),(-.42,.0),(-.56,-.5),(-.24,-.38),(0,-.08)],c+V(0,0,-.72*L),.03,None,.025),fin([(.12,0),(-.05,-.26),(-.22,-.28),(-.16,.0)],c+V(0,-.4,-.2),.025,None,.02),*[at(fin([(.1,.08),(-.26,.14),(-.36,-.02),(-.22,-.14),(.08,-.06)],(0,0,0),.02,None,.018),c+V(s*.3,-.1,.16),rot(0,s*28,0)) for s in(-1,1)])
    fc=lambda p,n:mix(M(a,b_)(p,n)*1.06,rgb(*a)*.6,step(.2,.8,sin((np.arctan2(Y(p)-up,Z(p)+.05))*34))*.55)
    o=[(b,col),(join(.03,F),fc)]
    if lip: m=on(b,0,up-.08);o.append((join(.02,ring(m+V(0,0,-.02),.075,.032,rot(90,0,0))),M(tuple(np.array(a)*.9),b_)));o.append((ell(m+V(0,0,-.02),(.065,.065,.02)),flat((70,16,20))))
    for s in(-1,1): e=hit(b,s*2,up+.13,.46*L,(-s,0,0),-.06);o+=eye(e,.115,(s,.05,.42),ey,.62)
    return o,b
def jellyfish(): # goldfish in sneakers
    o,b=fishbody((206,78,10),(255,166,50),((250,170,70),(255,222,150)))
    for z in(.3,-.28): o+=legs(.14,.7,M((196,84,16),(250,160,60)),((40,60,120),(244,90,40)) if z>0 else ((40,60,120),(244,90,40)),.055,10,z,.05,1.1,wide=1.3)
    return o
def ring_(): # all gold
    G=((170,96,4),(255,220,80));o,b=fishbody(*G,((232,170,40),(255,240,160)),up=.98)
    o+=chain(b,[(-.25,1.1),(-.2,.8),(0,.66),(.2,.8),(.25,1.1)],.9) if False else []
    for z in(.28,): o+=legs(.2,.62,M(*G),((250,250,252),(236,170,30)),.07,14,z-.1,.05,1.25,wide=1.2)
    return o
def bee(): # a long fish that is really a sausage
    c=[(0,.95,-1.0),(0,1.02,-.5),(0,1.08,.1),(0,1.2,.7),(0,1.26,1.0)];b=join(.05,tube(c,[.12,.24,.29,.25,.15]))
    skin=over(M((116,34,10),(214,96,40),4),lambda p,n:step(.25,.6,sin(Z(p)*13+Y(p)*5))*step(.05,.3,Y(n))*.75,(250,176,96));skin=over(skin,lambda p,n:step(.65,.75,noise(p*13))*.5,(84,20,6))
    F=join(.02,fin([(.2,0),(.0,.26),(-.3,.2),(-.4,0)],(0,1.3,0),.03,None,.025),fin([(.05,.06),(-.32,.42),(-.44,.36),(-.26,0),(-.44,-.3),(-.32,-.36),(.05,-.06)],(0,.95,-.98),.03,None,.025),*[at(fin([(.1,.06),(-.3,.1),(-.34,-.04),(.05,-.08)],(0,0,0),.02,None,.018),(s*.27,1.03,.4),rot(0,s*30,0)) for s in(-1,1)])
    o=[(b,skin),(F,M((150,46,12),(238,120,50)))]
    for s in(-1,1): e=hit(b,s*2,1.3,.74,(-s,0,0),-.05);o+=eye(e,.09,(s,.1,.4),(50,20,10),.7,lid=M((116,34,10),(190,76,30)),cover=.32)
    m=[hit(b,x,1.17,3) for x in(-.1,0,.1)];o.append((tube([hit(b,-2,1.15,.86,(1,0,0),.0),m[0],m[1],m[2],hit(b,2,1.15,.86,(-1,0,0),.0)],[.012,.02,.022,.02,.012]),flat((60,14,10))))
    for z in(.42,-.4): o+=legs(.14,.8,M((130,44,14),(214,100,44)),((200,24,34),(250,250,252)),.055,8,z,.08,1.15,wide=1.4)
    return o
def crab(): # dolphin in sneakers
    a,b_=(36,84,164),(110,172,240)
    b=join(.2,ell((0,1.0,0),(.38,.4,.72)),ell((0,1.1,.55),(.31,.3,.34)),tube([(0,.98,-.4),(0,.95,-.85),(0,1.1,-1.15)],[.28,.15,.08]));b=join(.07,b,ell((0,1.0,.92),(.13,.085,.27),rot(4,0,0)))
    b=join(.08,b,fin([(.16,0),(-.1,.36),(-.28,.44),(-.22,.2),(-.26,0)],(0,1.34,-.08)),*[poly([(0,.12),(s*.36,.02),(s*.46,-.18),(s*.2,-.12),(0,-.12)][::s],-.03,.03,.028,rot(-90,0,0),(0,1.1,-1.12)) for s in(-1,1)],*[tube([(s*.32,.9,.25),(s*.56,.72,.2),(s*.66,.55,.05)],[.12,.09,.03]) for s in(-1,1)])
    col=over(M(a,b_,3),lambda p,n:step(.03,-.05,Y(p)-.94+.0*Z(p)-.06*step(.4,.9,Z(p)))*step(-1,-.6,Z(p)),M((210,224,240),(253,254,255)))
    o=[(b,col)]
    for s in(-1,1):
        e=hit(b,s*2,1.14,.64,(-s,0,0),-.045);o+=eye(e,.085,(s*.85,.05,.55),(24,30,50),1.);o.append((tube([hit(b,s*2,.99,.55,(-s,0,0)),hit(b,s*2,.95,.72,(-s,0,0)),hit(b,s*2,.985,.95,(-s,0,0)),hit(b,s*.06,.985,3)],[.008,.013,.013,.012]),flat((20,40,84))))
    return o+legs(.2,.66,M(a,b_),((244,247,252),(30,110,230)),.1,14,.1,.04,1.3)
B={k:v for k,v in dict(shark=shark,anchor=anchor,parrot=parrot,chest=chest,koi=koi,cannon=cannon,jellyfish=jellyfish,ring=ring_,bee=bee,crab=crab).items()}
