from sculpt import *
import sys
def eye(c,r,look=(0,0,1),iris=None,pr=.62):
    c=V(*c);l=V(*look)/np.linalg.norm(look)
    def col(p,n):
        q=(p-c)/np.maximum(ln(p-c)[...,None],1e-6);a=np.arccos(np.clip(q@l,-1,1))
        o=mix(rgb(250,250,245),rgb(*(iris or(30,22,20))),step(pr+.06,pr,a));o=mix(o,rgb(8,7,10),step(pr*.8,pr*.72,a))
        for dx,dy,s in((-.28,.34,.2),(.2,-.2,.09)):
            k=l+V(dx,dy,0);k=k/np.linalg.norm(k);o=mix(o,rgb(255,255,255),step(s+.04,s-.02,np.arccos(np.clip(q@k,-1,1))))
        return o
    return (ell(c,r),col)
def frog():
    skin=join(.22,ell((0,1.12,.02),(.72,.52,.58)),ell((0,.5,-.1),(.72,.58,.6)),ell((0,.93,.3),(.62,.3,.4)))
    skin=join(.1,skin,*[ell((s*.36,1.47,.26),(.25,.24,.24)) for s in(-1,1)],*[ell((s*.62,.36,.05),(.3,.36,.42),rot(0,s*20,0)) for s in(-1,1)])
    skin=join(.07,skin,*[tube([(s*.42,.62,.42),(s*.46,.35,.6),(s*.42,.1,.66)],[.15,.12,.1]) for s in(-1,1)],*[tube([(s*.42,.08,.62),(s*(.42+o),.05,.88)],[.07,.055]) for s in(-1,1) for o in(-.14,0,.14)],*[tube([(s*.72,.08,.25),(s*(.76+o),.05,.62)],[.09,.06]) for s in(-1,1) for o in(-.1,.06,.2)])
    line=[hit(skin,x,1.05-.10*x*x*2+.03*np.cos(x*7),back=-.005) for x in np.linspace(-.56,.56,9)]
    def green(p,n):
        t=fbm(p*3.2);o=mix(rgb(44,140,30),rgb(104,206,54),step(-.5,.9,n[...,1])+.35*(t-.5))
        o=mix(o,rgb(186,226,120),step(.3,.95,n[...,2])*step(.75,.45,p[...,1])*step(.42,.2,np.abs(p[...,0]))*.8)
        return mix(o,rgb(38,118,32),step(.66,.72,noise(p*6+5))*step(0,.6,n[...,1])*.6)
    lips=(join(0,tube(line,[.02,.045,.052,.055,.055,.055,.052,.045,.02]),),lambda p,n:mix(rgb(204,132,46),rgb(120,66,26),step(.012,.0,np.abs(p[...,1]-np.interp(p[...,0],[l[0] for l in line],[l[1] for l in line])))))
    c0=V(0,1.66,.0)
    def crown(p):
        q=(p-c0)@rot(-4,0,0);a=np.arctan2(q[...,0],q[...,2]);r=np.hypot(q[...,0],q[...,2])
        k=np.abs(((a/(2*np.pi)*8+.0)%1)-.5)*2;top=.2+.24*k**1.1*(1+.25*np.cos(a*4))
        R=.42+.13*np.clip(q[...,1],0,.5);return np.maximum(np.maximum(np.abs(r-R)-.028,-q[...,1]-.02),(q[...,1]-top)*.7)*.8-.012
    def ring(y,rr,t): return lambda p:np.hypot(np.hypot(((p-c0)@rot(-4,0,0))[...,0],((p-c0)@rot(-4,0,0))[...,2])-rr,((p-c0)@rot(-4,0,0))[...,1]-y)-t
    balls=[];gems=[]
    for i in range(8):
        a=i*np.pi/4;h=.2+.24*(1+.25*np.cos(a*4))+.03;R=.42+.13*h;balls.append(ell(c0+rot(-4,0,0)@V(np.sin(a)*R,h,np.cos(a)*R),.055));R2=.42+.018+.03;gems.append(ell(c0+rot(-4,0,0)@V(np.sin(a)*R2,.13,np.cos(a)*R2),(.05,.06,.05)))
    gold=lambda p,n:mix(rgb(196,112,10),rgb(255,214,74),step(-.6,.9,n[...,1]*.6+n[...,2]*.3+.5*fbm(p*4)))
    gem=lambda p,n:mix(rgb(190,20,50),rgb(255,130,150),step(.3,.9,n[...,1]))
    ey=[eye(hit(skin,s*.37,1.5,back=-.1),.17,(s*.12,.02,1),(40,26,14),.86) for s in(-1,1)]
    return [(skin,green),lips,(join(.02,crown,ring(.0,.43,.05),*balls),gold),(join(0,*gems),gem)]+ey
def octo():
    head=join(.25,ell((0,1.5,0),(.6,.6,.56)),ell((0,.98,.02),(.42,.4,.4)))
    legs=[]
    for i in range(8):
        a=(i+.5)*np.pi/4;d=V(np.sin(a),0,np.cos(a));s=np.sign(d[0]);up=.18 if abs(d[0])>.8 else 0
        e=d*1.0;pts=[d*.2+V(0,.85,0),d*.52+V(0,.62,0),d*.72+V(0,.24+up,0),d*.98+V(0,.12+up,0),d*1.16+V(0,.28+up,0),d*1.1+V(0,.46+up,0),d*.98+V(0,.42+up,0)]
        legs.append(tube(pts,[.2,.17,.145,.125,.1,.08,.05]))
    body=join(.12,head,*legs)
    def red(p,n):
        o=mix(rgb(214,40,8),rgb(255,112,36),step(-.6,.9,n[...,1])+.5*(fbm(p*3)-.5));o=mix(o,rgb(255,176,120),step(-.2,-.8,n[...,1])*step(.9,.6,p[...,1])*.8)
        return mix(o,rgb(255,140,74),step(.68,.74,noise(p*7))*step(1.6,2,p[...,1])*.7)
    g=glasses(body,0,1.5,.36,.27,.12,ear=.55)
    m=hit(body,0,1.15);mo=join(.03,*[tube([(0,1.2,m[2]+.03),(s*.09,1.215,m[2]+.035),(s*.2,1.16,m[2]-.0),(s*.25,1.2,m[2]-.05)],[.035,.045,.028,.01]) for s in(-1,1)])
    nose=join(.06,ell((0,1.32,hit(body,0,1.32)[2]),(.075,.1,.08)))
    lip=join(.015,ell((0,1.11,m[2]-.0),(.13,.032,.05)),ell((0,1.065,m[2]-.01),(.11,.035,.05)))
    return [(join(.05,body,nose),red),(mo,flat((40,18,12))),(lip,lambda p,n:mix(rgb(226,70,44),rgb(120,16,12),step(.014,.004,np.abs(p[...,1]-1.088))))]+g
def capy():
    b=join(.3,ell((0,.84,-.36),(.6,.58,.8)),ell((0,.92,.15),(.52,.54,.52)))
    head=join(.14,ell((0,1.42,.5),(.33,.32,.42),rot(8,0,0)),box((0,1.3,.86),(.235,.215,.26),.13,rot(6,0,0)))
    b=join(.2,b,ell((0,1.18,.36),(.36,.42,.36)),head)
    b=join(.1,b,*[tube([(s*.3,.6,z),(s*.31,.3,z+.02),(s*.31,.1,z+.05)],[.23,.16,.135]) for s in(-1,1) for z in(.28,-.72)])
    b=join(.05,b,*[ell((s*.31,.07,z+.12),(.13,.075,.17)) for s in(-1,1) for z in(.28,-.72)])
    ears=[cut(ell((s*.25,1.7,.3),(.1,.12,.07),rot(0,s*25,-s*20)),ell((s*.265,1.71,.37),(.06,.08,.05),rot(0,s*25,-s*20)),.02) for s in(-1,1)]
    b=join(.05,b,*ears)
    def fur(p,n):
        # hair lies towards the back and down
        d=V(0,-.45,-1);q=np.stack([p[...,0]*46,(p[...,1]+p[...,2]*-.4)*46,(p[...,2]-p[...,1]*-.4)*5],-1);h=fbm(q,2)*1.25
        q2=np.stack([p[...,0]*100,(p[...,1]+p[...,2]*-.4)*100,(p[...,2]+p[...,1]*.4)*9],-1);h=h*.45+noise(q2)*.3+fbm(p*3)*.25
        o=mix(rgb(152,82,34),rgb(214,130,62),step(.2,.8,h));o=mix(o,o*1.15,step(-.2,1,n[...,1]))
        o=mix(o,rgb(74,42,30),step(.96,1.12,p[...,2])*step(1.62,1.35,p[...,1])*.75);o=mix(o,rgb(66,36,24),step(.2,.05,p[...,1])*.8)
        return mix(o,rgb(150,84,66),step(.55,.9,n[...,2])*step(1.6,1.66,p[...,1])*step(.32,.36,p[...,2])*step(.45,.4,p[...,2])*.7)
    tip=hit(b,0,1.42)[2]
    dark=flat((34,20,18))
    nos=join(0,*[ell(hit(b,s*.09,1.4,back=-.005),(.045,.032,.03),rot(0,0,s*25)) for s in(-1,1)])
    ml=[hit(b,x,1.19+.35*x*x,back=-.004) for x in np.linspace(-.2,.2,7)];mouth=join(.0,tube(ml,[.01,.016,.018,.018,.018,.016,.01]),tube([hit(b,0,y,back=-.004) for y in(1.2,1.27,1.34)],[.014,.012,.01]))
    ey=[]
    for s in(-1,1):
        e=hit(b,s*2,1.5,.66,(-s,0,0),-.045);ey.append(eye(e,.085,(s*.75,.12,.75),(60,30,14),1.2))
        ey.append((join(0,tube([V(*e)+V(s*.045,.05,-.07),V(*e)+V(s*.055,.078,0),V(*e)+V(s*.03,.05,.075)],[.02,.026,.02])),flat((92,46,20))))
    o=V(0,hit(b,0,3,.46,(0,-1,0))[1]+.215,.46)
    orange=lambda p,n:mix(rgb(238,120,8),rgb(255,178,40),step(-.7,.9,n[...,1])+.4*(noise(p*40)-.5))
    fruit=ell(o,(.27,.235,.27));stem=tube([o+V(0,.2,0),o+V(.01,.3,0)],[.025,.02])
    leaf=join(0,*[ell(o+V(s*.15,.31+(.03 if s<0 else 0),.02),(.15,.018,.07),rot(0,20*s,s*(16))) for s in(-1,1)])
    return [(b,fur),(nos,dark),(mouth,dark),(fruit,orange),(stem,flat((90,70,30))),(leaf,lambda p,n:mix(rgb(50,120,30),rgb(130,200,60),step(.012,.0,np.abs(p[...,2]-o[2]-.02))*.6+.4*step(0,1,n[...,1])))]+ey
def pizza():
    R=rot(0,0,-6)
    c=(0,1.25,0);wide=.72
    sl=poly([(-wide,.62),(wide,.62),(.05,-.86),(-.05,-.86)],-.1,.06,.05,R,c);top=poly([(-wide+.09,.6),(wide-.09,.6),(.0,-.72)],0,.105,.045,R,c)
    drip=join(.06,top,*[ell(V(*c)+R@V(x,y,.06),(r,r,.05)) for x,y,r in((-.42,.12,.08),(.4,.05,.09),(-.26,-.24,.07),(.22,-.32,.07))])
    cr=tube([V(*c)+R@V(-wide-.02,.6,0),V(*c)+R@V(-.35,.72,0),V(*c)+R@V(.35,.72,0),V(*c)+R@V(wide+.02,.6,0)],[.13,.15,.15,.13])
    def bread(p,n):
        t=fbm(p*6);o=mix(rgb(196,112,34),rgb(244,186,92),t*1.2+.2*n[...,1]);return mix(o,rgb(140,66,20),step(.62,.75,fbm(p*4+9))*.7)
    def cheese(p,n): t=fbm(p*5+3);o=mix(rgb(246,160,34),rgb(255,216,104),step(.3,.7,t));return mix(o,rgb(214,96,24),step(.66,.8,noise(p*9))*.6)
    front=.105
    spots=[(-.3,-.02,.13),(.33,-.03,.13),(.02,-.5,.105),(-.12,-.27,.1),(.17,-.24,.1),(.05,.5,.13),(-.46,.44,.11),(.48,.46,.1)]
    pep=join(0,*[(lambda cc,r:(lambda p:(lambda q:np.maximum(np.hypot(q[...,0],q[...,1])-r,np.abs(q[...,2])-.022)-.012)((p-cc)@R)))(V(*c)+R@V(x,y,front),r) for x,y,r in spots])
    def pcol(p,n):
        q=(p-V(*c))@R;e=np.min([np.abs(np.hypot(q[...,0]-x,q[...,1]-y)-r) for x,y,r in spots],0)
        o=mix(rgb(176,26,14),rgb(224,66,34),fbm(p*8));return mix(o,rgb(120,14,10),step(.03,0,e)*.8)
    g=glasses(top,V(*c)[0]+(R@V(0,.26,0))[0],1.25+.26,.34,.26,.11,z=.2,tilt=-6,ear=.3)
    m=V(*c)+R@V(.02,-.08,front+.015)
    mouth=(tube([m+V(-.16,.0,0),m+V(0,-.03,.01),m+V(.17,.05,0)],[.018,.03,.018]),flat((90,20,10)))
    lip=(join(.02,tube([m+V(-.12,-.05,0),m+V(0,-.085,.015),m+V(.12,-.02,0)],[.015,.032,.015])),flat((226,132,50)))
    nose=(ell(V(*c)+R@V(0,.07,front+.01),(.055,.075,.06)),cheese)
    def hand(w,d,s): 
        w=V(*w);d=V(*d);sd=np.cross(d,V(0,0,1));sd=sd/np.linalg.norm(sd)
        return join(.03,ell(w+d*.06,.085),*[tube([w+d*.1+sd*o,w+d*.2+sd*o*1.5,w+d*.27+sd*o*1.2+V(0,0,.05)],[.036,.033,.028]) for o in(-.055,0,.055)],tube([w+d*.03+sd*s*.05,w+d*.1+sd*s*.13+V(0,0,.05)],[.036,.03]))
    a1=join(.05,tube([(-.42,1.05,0),(-.72,.98,.04),(-.84,.7,.12)],[.07,.062,.055]),hand((-.84,.7,.12),(-.05,-1,.1),-1))
    a2=join(.05,tube([(.42,1.05,0),(.74,.92,.05),(.92,1.12,.12)],[.07,.062,.055]),hand((.92,1.12,.12),(.25,.95,.1),-1))
    lg=[tube([(s*.14,.72,-.02),(s*.24,.5,.03),(s*.26,.2,0)],[.075,.07,.065]) for s in(-1,1)]
    skin=lambda p,n:mix(rgb(176,92,26),rgb(236,156,66),step(-.6,.9,n[...,1])+.4*(fbm(p*6)-.5))
    out=[(sl,bread),(cr,bread),(drip,cheese),(pep,pcol),mouth,lip,nose,(join(.0,a1,a2,*lg),skin)]+g
    for s in(-1,1):
        T=rot(0,s*16,0);o=V(s*.3,0,.1)
        up=join(.07,ell(o+T@V(0,.13,.1),(.13,.115,.22),T),ell(o+T@V(0,.2,-.08),(.12,.15,.13),T))
        sole=box(o+T@V(0,.045,.05),(.155,.05,.3),.049,T)
        lace=join(0,*[tube([o+T@V(-.065,.2+.0-.012*i,.1+i*.055-.04),o+T@V(0,.255-.022*i,.1+i*.055-.04),o+T@V(.065,.2-.012*i,.1+i*.055-.04)],[.014]*3) for i in range(4)])
        def shoe(p,n,o=o,T=T):
            q=(p-o)@T;c=mix(rgb(60,120,226),rgb(108,168,255),step(-.3,.9,n[...,1]));c=mix(c,rgb(246,248,252),step(.2,.22,q[...,2]))
            return mix(c,rgb(246,248,252),step(.022,.012,np.abs((q[...,2]+q[...,1]*.5+.02)))*step(.4,.7,np.abs(n@T)[...,0]))
        out+=[(up,shoe),(sole,flat((244,244,248),.02)),(lace,flat((250,250,252),.02))]
    return out
B={'frog':(frog,{}),'octo':(octo,{'lo':(-1.35,-.05,-1.35),'hi':(1.35,2.2,1.35)}),'capy':(capy,{'lo':(-.75,-.05,-1.25),'hi':(.75,2.5,1.25)}),'pizza':(pizza,{'lo':(-1.2,-.05,-.5),'hi':(1.25,2.2,.6),'res':190})}
if __name__=='__main__':
    for k in sys.argv[1:] or B: f,o=B[k];build(k,f(),**o)
