from kit import *
from cats import ufo,glassrim,cape_
from sea import fin,SIDE
COW=over(M((214,208,206),(255,253,250)),lambda p,n:step(.0,.045,noise(p*V(2.9,2.6,2.9)+V(1.5,4,2))-.56),(34,28,34))
HOOF=M((44,36,40),(110,96,98))
def cowufo(): # tornado
    P=ufo(1.12,(116,54,170),(236,190,255),((255,214,60),(255,250,200)));h,_=cowhead();return P+[(ell((0,.9,-.04),(.32,.3,.28)),COW)]+place(h,(0,1.42,.02),None,.98)+[(join(0,*[box((s*.3,.9,.3),(.085,.08,.09),.04) for s in(-1,1)]),HOOF)]+glassrim((0,.9,0),.56,1.35)
def ballet(torso,skin,armpts,leg,tut=None):
    pass
def cowballet(): # taxi: the cow in a pink tutu
    t=join(.1,ell((0,1.0,0),(.26,.34,.22)),ell((0,.8,0),(.27,.16,.23)));P=M((230,96,150),(255,190,220));o=[(t,over(COW,lambda p,n:step(1.14,1.1,Y(p)-.25*np.abs(X(p))),P))]+tutu((0,.82,0),.74)
    A=join(.0,*[tube([(s*.2,1.18,0),(s*.52,1.24,.12),(s*.66,1.56,.14),(s*.36,1.86+.0,.06)][:3]+[(s*.62,1.86,.16)],[.075,.065,.06,.06]) for s in(-1,1)]);o+=[(A,COW),(join(0,*[box((s*.61,1.93,.17),(.07,.075,.07),.035) for s in(-1,1)]),HOOF)]
    L=join(0,tube([(-.1,.74,0),(-.11,.4,.02),(-.1,.16,.02)],[.09,.08,.065]),tube([(.1,.74,0),(.36,.56,.12),(.16,.42,.1)],[.09,.08,.06]));o.append((L,over(COW,lambda p,n:step(.3,.27,Y(p))*step(0,-.02,X(p)),P)));o.append((join(.02,cone((-.1,.18,.02),(-.1,.03,.05),.068,.045),ell((.12,.42,.12),(.085,.055,.075))),P))
    h,_=cowhead();bow=[(join(.02,*[ell((s*.1+.2,.46,.16),(.1,.07,.05),rot(0,0,s*22)) for s in(-1,1)],ell((.2,.46,.19),(.045,.045,.045))),P)];return o+place(h+bow,(0,1.52,.05),None,.86)
def quadcow(k=1.,horn=False):
    b=join(.2,ell((0,.82,-.12),(.42,.38,.62)),ell((0,.9,.26),(.36,.36,.32)),ell((0,1.05,.44),(.24,.28,.24)));L=[(s*.25,z) for s in(-1,1) for z in(.28,-.5)]
    b=join(.08,b,*[tube([(x,.7,z),(x*1.04,.4,z+.02),(x*1.04,.14,z)],[.17,.11,.1]) for x,z in L]);o=[(b,COW),(join(0,*[lathe([(0,0),(.13,0),(.105,.16),(0,.16)],.03,(x*1.04,0,z)) for x,z in L]),HOOF),(join(.03,ell((0,.5,-.28),(.18,.13,.2)),*[ell((s*.07,.38,-.26+t*.08),(.028,.05,.028)) for s in(-1,1) for t in(-1,1)]),M((222,130,132),(255,190,188))),(join(.02,tube([(0,1.0,-.7),(.04,.9,-.86),(.02,.6,-.92)],[.045,.035,.03]),ell((.02,.5,-.92),(.07,.12,.07))),COW)];return o,b
def rocketcow(): # rhino
    o,b=quadcow();h,_=cowhead();o+=place(h,(0,1.44,.56),None,.86)
    for s in(-1,1): o+=rocket((s*.5,1.02,-.5),1.15,rot(90-12,0,0)@rot(0,0,0) if False else rot(98,0,0) @ np.diag([1,1,1]),nose=((190,22,30),(255,84,72)))
    return o+[(tube([(-.45,1.08,-.05),(0,1.3,-.06),(.45,1.08,-.05)],[.05,.055,.05]),M((60,64,80),(140,148,170)))]
def robocow(): # battery: half cow, half machine, rockets under its belly
    o,b=quadcow();S=metal((70,78,98),(220,228,244));pl=lambda p:np.maximum(b(p)-.028,-(Z(p)*-1-.02));o.append((lambda p:np.maximum(np.maximum(b(p)-.035,Z(p)+.02),.48-Y(p)),over(S,lambda p,n:np.maximum(step(.012,.005,np.abs(Z(p)+.3)),step(.012,.005,np.abs(Y(p)-.84))),(36,40,54))))
    o.append((join(0,*[ell((s*.44,y,z),(.03,.035,.035)) for s in(-1,1) for y in(.76,.98) for z in(-.12,-.46)]),gold()));o.append((lathe([(0,0),(.16,0),(.16,.05),(.1,.09),(0,.09)],.015,(0,1.22,-.3)),flat((40,44,58))));o.append((ell((0,1.32,-.3),(.09,.1,.09)),M((255,60,40),(255,170,140))))
    for s in(-1,1): o+=rocket((s*.62,.72,-.42),.95,rot(97,0,0),nose=((20,110,220),(130,210,255)))
    h,hs=cowhead();h=h[:-4]+eyes(hs,.2,.12,.105,.4,iris=(255,60,30),pr=.85,turn=.5)[0:1]+[x for x in eyes(hs,.2,.12,.105,.4,iris=(50,28,16),pr=.85,lid=M((60,48,50),(110,92,92)),cover=.24,turn=.5)[2:4]]
    h.append((join(.01,ring(tuple(on(hs,-.2,.12)+V(0,0,-.03)),.12,.035,rot(80,-20,0))),S));return o+place(h,(0,1.44,.56),None,.86)
def fridgecow(): # cow: a milk crate with a cow's head
    bx=box((0,.88,-.12),(.44,.36,.58),.07);W=M((206,214,226),(252,254,255));o=[(bx,over(over(W,lambda p,n:step(.0,.04,noise(p*V(2.4,2.4,2.4)+V(1,4,2.5))-.56),(34,30,38)),lambda p,n:step(.012,.006,np.abs(Y(p)-.98)),(120,130,150)))]
    o.append((join(0,*[tube([(s*.47,.7,.1),(s*.5,.7,.1),(s*.5,.88,.1),(s*.47,.88,.1)],[.022]*4) for s in(-1,1)]),metal()));o.append((lathe([(0,0),(.3,0),(.27,.12),(.15,.2),(0,.22)],.03,(0,1.24,-.2)),M((40,110,220),(150,206,255))));o.append((lathe([(0,.2),(.1,.2),(.1,.3),(0,.3)],.02,(0,1.24,-.2)),M((200,30,40),(255,100,90))))
    h,_=cowhead();o+=place(h,(0,1.22,.6),None,.9);return o+[(join(0,*[tube([(s*.3,.56,z),(s*.31,.16,z)],[.085,.075],1) for s in(-1,1) for z in(.26,-.5)]),COW),(join(0,*[lathe([(0,0),(.12,0),(.09,.16),(0,.16)],.03,(s*.31,0,z)) for s in(-1,1) for z in(.26,-.5)]),HOOF)]
B=dict(tornado=cowufo,taxi=cowballet,rhino=rocketcow,battery=robocow,cow=fridgecow)
