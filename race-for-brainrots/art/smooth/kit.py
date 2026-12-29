# Pieces that many brainrots share: eyes, shoes, hats, chains, heads. Front is +z, feet stand on y=0.
from sculpt import *
import sculpt
sin,cos,pi=np.sin,np.cos,np.pi
X=lambda p:p[...,0]
Y=lambda p:p[...,1]
Z=lambda p:p[...,2]
def unit(v): v=V(*v);return v/np.linalg.norm(v)
# ---- paint
def M(a,b,s=5,amt=.5): # soft light from above, a little uneven
    a,b=rgb(*a),rgb(*b);return lambda p,n:mix(a,b,step(-.7,.95,n[...,1])*.75+amt*(fbm(p*s)-.35))
def over(base,mask,c): # paint on top
    c=c if callable(c) else (lambda q:lambda p,n:np.broadcast_to(q,p.shape))(rgb(*c))
    return lambda p,n:mix(base(p,n),c(p,n),mask(p,n))
def fur(a,b,d=(0,-.5,-1),k=1.,dark=None):
    d=unit(d);u=unit(np.cross(d,(0,1,.01) if abs(d[1])<.9 else (1,0,0)));w=np.cross(d,u);a,b=rgb(*a),rgb(*b)
    def f(p,n):
        q=np.stack([p@u*46*k,p@w*46*k,p@d*6*k],-1);r=np.stack([p@u*105*k,p@w*105*k,p@d*12*k],-1)
        h=fbm(q,2)*.55+noise(r)*.35+fbm(p*3)*.3;o=mix(a,b,step(.25,.95,h));return o*(.93+.12*step(-.3,1,n[...,1]))[...,None]
    return f
def wood(a=(150,82,34),b=(222,150,78),k=1.):
    def f(p,n):
        w=fbm(p*V(2,.5,2)+3)*2.6;g=fbm(np.stack([X(p)*26*k,Y(p)*1.5*k,Z(p)*26*k],-1),3);r=.5+.5*sin((np.hypot(X(p),Z(p))*18+w*5+Y(p)*.8))
        return mix(rgb(*a),rgb(*b),g*.75+.3*r)*(.94+.1*n[...,1:2])
    return f
def stone(a=(84,88,96),b=(164,168,174)):
    return lambda p,n:mix(rgb(*a),rgb(*b),fbm(p*7)*.8+.35*step(-.4,1,n[...,1])-.45*step(.62,.8,noise(p*17))-.12+.18*noise(p*42))
def gold(a=(186,108,8),b=(255,222,92)): return lambda p,n:mix(rgb(*a),rgb(*b),step(-.7,.95,n[...,1]*.6+n[...,2]*.35+.3*fbm(p*4)))
def metal(a=(70,76,92),b=(214,222,236)): return lambda p,n:mix(rgb(*a),rgb(*b),.5+.42*sin(n[...,1]*4.2+n[...,0]*1.4)*.9+.1*noise(p*30))
def glow(a,b): return lambda p,n:mix(rgb(*b),rgb(*a),step(.05,.95,n[...,2])) # brighter at the edges, like a hologram
def spots(k,lo,hi,off=0): return lambda p,n:step(lo,hi,noise(p*k+off))
dark=flat((26,18,20))
white=flat((250,250,250),.02)
# ---- shapes
def place(parts,t=(0,0,0),R=None,s=1.):
    t=V(*t);R=np.eye(3) if R is None else R
    return [((lambda f:lambda p:f(((p-t)@R)/s)*s)(f),(lambda c:lambda p,n:c(((p-t)@R)/s,n@R))(c)) for f,c in parts]
def at(f,t=(0,0,0),R=None,s=1.): return place([(f,None)],t,R,s)[0][0]
def lathe(pts,rd=.02,c=(0,0,0),R=None,sx=1.,sz=1.): # an outline (radius, height) turned around
    P=[(x,y) for x,y in pts];A=sum(P[i-1][0]*P[i][1]-P[i][0]*P[i-1][1] for i in range(len(P)));P=P if A>0 else P[::-1]
    f2=poly(P,-9,9,rd);c=V(*c);R=np.eye(3) if R is None else R;k=min(1,sx,sz)
    def f(p):
        q=(p-c)@R;r=np.hypot(X(q)/sx,Z(q)/sz);return f2(np.stack([r,Y(q),0*r],-1))*k
    return f
def ring(c,Rr,t,R=None,flat=1.): # lies flat around y
    c=V(*c);R=np.eye(3) if R is None else R
    def f(p): q=(p-c)@R;return ln(np.stack([np.hypot(X(q),Z(q))-Rr,Y(q)*flat],-1))/max(flat,1)-t
    return f
def cone(a,b,r0,r1): return tube([a,b],[r0,r1],1)
def sheet(g,t,b): # a bent sheet: z=g(x,y), limited by the shape b
    return lambda p:np.maximum((np.abs(Z(p)-g(X(p),Y(p)))-t)*.6,b(p))
def on(f,x,y,back=0.,z=3.): return V(*hit(f,x,y,z,back=back))
def nor(f,q): return grad(f,V(*q)[None],.02)[0]
# ---- faces
def eye(c,r,look=(0,0,1),iris=(70,40,20),pr=.62,lid=None,cover=.35,low=0,sleepy=0,wh=(250,250,245)):
    c=V(*c);l=unit(look);iris=rgb(*iris)
    def col(p,n):
        q=(p-c)/np.maximum(ln(p-c)[...,None],1e-6);a=np.arccos(np.clip(q@l,-1,1))
        o=mix(rgb(*wh),iris*.55,step(pr+.06,pr,a));o=mix(o,np.clip(iris*1.35,0,1),step(pr*.95,pr*.6,a)*step(.25,-.5,(q-l)[...,1])*.9);o=mix(o,rgb(6,6,9),step(pr*.62,pr*.54,a))
        for dx,dy,s in((-.26,.32,.2),(.22,-.2,.08)): o=mix(o,rgb(255,255,255),step(s+.04,s-.02,np.arccos(np.clip(q@unit(l+V(dx,dy,0)),-1,1))))
        return o
    out=[(ell(c,r),col)]
    if lid is not None:
        up=unit(np.cross(l,np.cross((0,1,0),l)));t=V(0,0,0)
        def cap(sg,cv):
            nn=unit(up*sg+l*(3*cv-1.6));return lambda p:np.maximum(ln(p-c)-r*1.13,-((p-c)@nn)+r*.0)
        out.append((join(.0,cap(1,cover),*([cap(-1,low)] if low else [])),lid))
    return out
def eyes(f,x,y,r,back=.45,look=(0,0,1),turn=.25,**k): # a pair, sunk into the shape
    o=[]
    for s in(-1,1): q=on(f,s*x,y)-V(0,0,r*back);o+=eye(q,r,(look[0]+s*turn,look[1],look[2]),**k)
    return o
def curveon(f,xs,ys,back=-.004,z=3.): return [tuple(on(f,x,y,back,z)) for x,y in zip(xs,ys)]
def smile(f,x,y,w,up=.06,r=.02,col=(60,18,16),skew=0): # a line of a mouth
    t=np.linspace(-1,1,9);return [(tube(curveon(f,x+t*w,y+up*t*t+skew*t),[r*(.45+.65*(1-u*u)) for u in t],4),flat(col))]
def laugh(f,x,y,w,h,deep=.12,teeth=True,tongue=True,flatd=.09): # an open mouth, set into the shape. Returns the hole and the parts
    q=on(f,x,y);t=np.linspace(0,1,13)
    P=[(-w+2*w*u,.12*h*(1-(2*u-1)**2)*-1+.0) for u in t]+[(w*cos(a),-h*sin(a)) for a in np.linspace(0,pi,13)[1:-1]]
    hole=poly(P[::-1],-deep,.5,.02,None,q)
    parts=[(poly([(a*1.0,b*1.0) for a,b in P[::-1]],-deep-.03,-deep+.015,.01,None,q),flat((92,14,20)))]
    if teeth: parts.append((lambda p,g=poly(P[::-1],-deep*.9,flatd*-.2,.015,None,q):np.maximum(g(p),-(Y(p)-q[1]+h*.28)),white))
    if tongue: parts.append((ell(q+V(0,-h*.82,-deep*.55),(w*.5,h*.34,deep*.5)),M((206,60,72),(250,120,126))))
    return hole,parts
def brows(f,x,y,w,r,tilt=0,col=(40,24,16),back=-.01):
    return [(join(0,*[tube(curveon(f,[s*(x-w),s*x,s*(x+w)],[y-tilt,y+.02,y+tilt],back),[r*.8,r,r*.5]) for s in(-1,1)]),flat(col))]
def stache(f,y,w,h,col=(36,20,14),r=.045):
    m=on(f,0,y);return [(join(.03,*[tube([m+V(0,.02,.02),on(f,s*w*.4,y+.025)+V(0,0,.025),on(f,s*w*.8,y-h)+V(0,0,.01),on(f,s*w,y-h*.4)+V(0,0,.0)],[r*.8,r,r*.65,r*.2]) for s in(-1,1)]),flat(col))]
# ---- clothes
def shoe(o,yaw=0,main=(48,110,226),trim=(248,248,252),s=1.,pitch=0,tongue=None):
    main,trim=rgb(*main),rgb(*trim);out=[]
    up=join(.08,ell((0,.14,.12),(.125,.105,.2)),ell((0,.2,-.06),(.115,.15,.13)),ell((0,.12,-.08),(.12,.11,.12)));up=cut(up,box((0,.42,-.06),(.2,.1,.2),.02),.02)
    out.append((up,lambda p,n:mix(mix(mix(main*.72,main*1.12,step(-.5,.9,n[...,1])),trim,step(.2,.215,Z(p)+.35*Y(p))),trim,step(.024,.014,np.abs(Z(p)*.8+Y(p)*.55-.05))*step(.5,.75,np.abs(X(n))))))
    prof=[(.085*cos(a),-.12+.09*sin(a)) for a in np.linspace(pi,2*pi,7)]+[(.13,.08),(.125,.2),(.08,.3),(0,.33),(-.08,.3),(-.125,.2),(-.13,.08)]
    sole=at(poly(prof,-.07,.0,.03),(0,0,0),rot(90,0,0));sole=at(poly([(x*1.05,y*1.03) for x,y in prof],0,.085,.03),(0,0,0),np.array([[1,0,0],[0,0,1],[0,1,0]],float))
    out.append((sole,lambda p,n:mix(rgb(250,250,252),main*.9,step(.012,.004,np.abs(Y(p)-.05))*.8)))
    out.append((join(0,*[tube([(-.055,.215-.03*i,.06+i*.05),(0,.268-.036*i,.06+i*.05),(.055,.215-.03*i,.06+i*.05)],[.013]*3,4) for i in range(4)],tube([(-.115,.31,-.06),(0,.33,.05),(.115,.31,-.06),(0,.33,-.17),(-.115,.31,-.06)],[.02]*5,5)),flat(tuple(trim*255),.02)))
    return place(out,o,rot(pitch,yaw,0),s)
def boot(o,yaw=0,c=((70,38,20),(140,82,44)),s=1.): return place([(join(.07,ell((0,.12,.12),(.12,.1,.2)),tube([(0,.14,-.05),(0,.4,-.05)],[.12,.12],1)),M(*c)),(box((0,.03,.05),(.13,.035,.26),.03),dark)],o,rot(0,yaw,0),s)
def hand(w,d,s,k=1.,up=(0,0,1)): # wrist, pointing direction, side of the thumb
    w=V(*w);d=unit(d);u=V(*up);sd=unit(np.cross(d,u));u=np.cross(sd,d)
    return join(.035*k,ell(w+d*.06*k,.09*k),*[tube([w+d*.09*k+sd*o*k,w+d*.19*k+sd*o*1.4*k,w+d*.25*k+sd*o*1.25*k+u*.05*k],[.04*k,.037*k,.032*k],4) for o in(-.06,0,.06)],tube([w+d*.03*k+sd*s*.05*k,w+d*.1*k+sd*s*.13*k+u*.04*k],[.04*k,.034*k],4))
def fist(w,k=1.,s=1): w=V(*w);return join(.03*k,ell(w,(.1*k,.095*k,.09*k)),*[ell(w+V((i-1)*.05*k,.0,.075*k),(.03*k,.055*k,.035*k)) for i in range(3)],ell(w+V(-s*.07*k,.05*k,.05*k),(.045*k,.035*k,.05*k)))
def arm(pts,r=.07,side=1,h='open',k=1.,up=(0,0,1)): # shoulder .. wrist
    P=[V(*q) for q in pts];n=len(P);d=P[-1]-P[-2];return join(.045,tube(P,[r*(1.08-.24*i/(n-1)) for i in range(n)]),hand(P[-1],d,side,k,up) if h=='open' else fist(P[-1]+unit(d)*.05,k,side))
def legs(x,y,mat,shoes=None,r=.075,yaw=14,z=0,bend=.05,sh=1.,foot='shoe',wide=1.15):
    o=[(join(0,*[tube([(s*x,y,z),(s*(x*1.08+bend),y*.6+.06,z+.04),(s*x*wide,.2*sh,z)],[r*1.1,r,r*.92]) for s in(-1,1)]),mat)]
    for s in(-1,1):
        if foot=='shoe': o+=shoe((s*x*wide,0,z+.02),s*yaw,*(shoes or ()),s=sh)
        elif foot=='boot': o+=boot((s*x*wide,0,z+.02),s*yaw,s=sh)
        else: o.append((join(.06,ell((s*x*wide,.07,z+.08),(.11,.07,.18),rot(0,s*yaw,0)),*[ell((s*x*wide+t*.06+s*.04,.05,z+.24),(.035,.045,.05)) for t in(-1,0,1)]),mat))
    return o
def crown(c,R=.4,s=1.,tilt=(0,0),n=7,gem=((190,20,50),(255,130,150)),mat=None):
    N=n;tr=rot(tilt[0],0,tilt[1])
    def band(p):
        a=np.arctan2(X(p),Z(p));r=np.hypot(X(p),Z(p));k=np.abs(((a/(2*pi)*N)%1)-.5)*2;top=.2+.26*k**1.15
        return np.maximum(np.maximum(np.abs(r-R-.13*np.clip(Y(p),0,.5))-.026,-Y(p)-.02),(Y(p)-top)*.7)*.8-.012
    b=[];g=[]
    for i in range(N):
        a=(i+.5)*2*pi/N;a=i*2*pi/N+pi/N*(0 if True else 1);h=.2+.26+.03
        ap=(i+.5)*2*pi/N if False else (i)*2*pi/N
        b.append(ell((sin(ap)*(R+.13*h),h,cos(ap)*(R+.13*h)),.05));g.append(ell((sin(ap)*(R+.045),.12,cos(ap)*(R+.045)),(.05,.06,.05)))
    return place([(join(.02,band,ring((0,0,0),R+.005,.045),ring((0,.21,0),R+.03,.018),*b),mat or gold()),(join(0,*g),M(*gem)),(ell((0,.02,0),(R,.13,R)),M((120,10,30),(190,30,60)))],c,tr,s)
def cowboy(c,R=.42,s=1.,tilt=(-6,0),a=(78,40,18),b=(160,94,48),band=(40,20,12)):
    def f(p):
        r=np.hypot(X(p)*.86,Z(p));br=.17*np.clip(np.abs(X(p))/(R*1.9),0,1)**2.2*1.9;return np.maximum(np.abs(Y(p)-br)-.028,r-R*1.85)*.75-.01
    top=cut(lathe([(0,0),(R*1.0,0),(R*.93,.25),(R*.8,.46),(R*.5,.52),(0,.52)],.05,sx=.9),ell((0,.62,0),(.09,.2,R*1.1)),.12);top=cut(top,ell((-R*.75,.5,R*.72),(.14,.16,.18)),.08);top=cut(top,ell((R*.75,.5,R*.72),(.14,.16,.18)),.08)
    return place([(join(.06,f,top),M(a,b,8)),(lambda p,g=lathe([(0,.03),(R*1.04,.03),(R*1.015,.13),(0,.13)],.015,sx=.9):g(p),flat(band)),(box((0,.09,R*1.0),(.06,.05,.03),.015),gold())],c,rot(tilt[0],0,tilt[1]),s)
def tophat(c,R=.33,h=.5,s=1.,tilt=(-4,0),a=(16,16,22),b=(62,62,78),band=(150,20,30),round_=False):
    prof=[(0,0),(R,0),(R*.98,h*.5),(R*(.8 if round_ else 1.06),h*.88),(R*(.4 if round_ else 1.04),h),(0,h)]
    brim=lathe([(0,-.02),(R*1.72,.035),(R*1.75,.075),(R*1.2,.03),(0,.03)],.015)
    return place([(join(.03,brim,lathe(prof,.05 if round_ else .025)),M(a,b,8,.3)),(lathe([(0,.04),(R*1.03,.04),(R*1.03,.13),(0,.13)],.01),flat(band))],c,rot(tilt[0],0,tilt[1]),s)
def chain(f,pts,k=1.,pend=None,mat=None): # gold links lying on the shape f, pts = (x,y)
    def safe(x,y): # slides inwards until it touches the shape
        for _ in range(30):
            q=on(f,x,y,.012*k)
            if q[2]>-2 and abs(float(f(q[None])[0]))<.1: return q
            x*=.95
        raise ValueError('the chain hangs in the air')
    q=curve([safe(x,y) for x,y in pts],20);d=np.r_[0,np.cumsum(ln(np.diff(q,axis=0)))];n=max(3,int(d[-1]/(.092*k)));o=[]
    c=np.stack([np.interp(np.linspace(0,d[-1],n),d,q[:,i]) for i in range(3)],-1)
    for i in range(n):
        t=unit(c[min(i+1,n-1)]-c[max(i-1,0)]);u=nor(f,c[i]);u=unit(u-t*(u@t));w=np.cross(t,u)
        if i%2: u,w=w,-u
        a=.055*k;o.append(tube([c[i]+t*a,c[i]+t*a*.5+w*a*.62,c[i]-t*a*.5+w*a*.62,c[i]-t*a,c[i]-t*a*.5-w*a*.62,c[i]+t*a*.5-w*a*.62,c[i]+t*a],[.02*k]*7,2))
    g=mat or gold();r=[(join(0,*o),g)]
    if pend:
        m=q[len(q)//2]+V(0,-.1*k,.03);r.append((lathe([(0,-.022),(.11*k,-.022),(.11*k,.022),(0,.022)],.015,m,rot(90,0,0)),over(g,lambda p,n:step(.012,.004,np.abs(np.hypot(X(p)-m[0],Y(p)-m[1])-.075*k)),(150,84,8))))
    return r
def bat(a,b,k=1.): # held at a, thick end at b
    a,b=V(*a),V(*b);d=b-a;return [(join(.0,tube([a-d*.12,a+d*.25,a+d*.6,b],[.035*k,.04*k,.085*k,.1*k]),ell(a-d*.13,.055*k)),wood((150,86,36),(226,158,84))),(tube([a-d*.08,a+d*.12],[.044*k,.046*k],2),flat((60,34,24)))]
def rocket(o,s=1.,R=None,a=(150,158,176),b=(236,240,248),nose=((180,24,30),(250,80,70)),flame=True):
    P=[(lathe([(0,0),(.13,0),(.155,.2),(.155,.62),(0,.62)],.03),metal()),(lathe([(0,.62),(.155,.62),(.12,.78),(.03,.92),(0,.92)],.02),M(*nose)),(lathe([(0,-.1),(.13,-.1),(.085,.02),(0,.02)],.01),flat((44,46,56))),(join(0,ring((0,.2,0),.155,.018),ring((0,.55,0),.155,.018)),M((110,20,24),(210,50,50)))]
    if flame: P+=[(join(.05,ell((0,-.24,0),(.115,.2,.115)),cone((0,-.3,0),(0,-.66,0),.085,.01)),lambda p,n:mix(mix(rgb(255,244,190),rgb(255,176,30),step(-.12,-.3,Y(p))),rgb(255,74,14),step(-.3,-.6,Y(p))))]
    return place(P,o,R,s)
def suit(f,neck,cut_=.5,c=((16,18,34),(52,56,86)),tie=((130,14,24),(214,44,50)),w=.2,shirt=(246,246,250)): # paints a jacket on a body
    base=M(*c,9,.3);T=M(*tie)
    def col(p,n):
        t=(neck-Y(p));x=np.abs(X(p));v=(w*(1-t/cut_));fr=step(-.05,.1,n[...,2]);o=base(p,n)
        o=mix(o,rgb(*shirt),step(-.0,.012,v-x)*fr*(t>-.2));o=mix(o,rgb(*c[1])*1.25,step(.016,.006,np.abs(x-v-.065-.02*sin(t*9)))*fr*(t<cut_*.98)*(t>0))
        o=mix(o,rgb(*c[0])*.35,step(.007,.002,np.abs(X(p)))*fr*(t>cut_*.95));return o
    tw=lambda t:.03+.055*np.clip(t/cut_,0,1)
    ts=[]
    for t in np.linspace(.03,cut_*.9,8): q=on(f,0,neck-t);ts.append(q)
    tieP=lambda p:np.maximum(np.abs(X(p))-tw(neck-Y(p)),tube(ts,[.045]*8,3)(p)-.045)*.7
    kn=on(f,0,neck-.02);btn=[ell(on(f,0,neck-cut_-.1-i*.16),(.028,.028,.02)) for i in range(2)]
    return [(f,col),(join(.01,lambda p:np.maximum(tieP(p),ln((p-on(f,0,neck-cut_*.5))*V(1,1,1))-cut_*.62),ell(kn+V(0,-.02,.02),(.055,.05,.045))),over(T,lambda p,n:step(.3,.5,sin((Y(p)+X(p))*46))*.35,(255,190,120))),(join(0,*btn),gold())]
def collar(c,R,k=1.,col=(250,250,252)): return [(join(.0,*[poly([(0,0),(s*.02,.09*k),(s*.17*k,.12*k),(s*.13*k,-.07*k)][::s],-.02,.02,.012,rot(-18,s*24,0),V(*c)+V(s*.02,0,R)) for s in(-1,1)]),flat(col,.02))]
def tutu(c,R=.72,mat=None,tilt=0,layers=3):
    o=[]
    for i in range(layers):
        r=R*(1-.13*i);y=.05*i-.03
        def f(p,r=r,y=y,i=i):
            a=np.arctan2(X(p),Z(p));q=np.hypot(X(p),Z(p));w=.045*sin(a*17+i*2)*np.clip(q/r,0,1)**2+.05*np.clip(q/r,0,1)**2*(-1 if i==0 else 1)
            return np.maximum(np.abs(Y(p)-y-w)-.013,q-r*(1+.03*sin(a*17+i*2+1)))*.55
        o.append(f)
    col=lambda p,n:mix(rgb(240,110,170),rgb(255,214,234),step(.1,.75,np.hypot(X(p),Z(p))/R)*.8+.3*(.5+.5*sin(np.arctan2(X(p),Z(p))*51))*.6)
    return place([(join(0,*o),mat or col)],c,rot(tilt,0,0))
def tee(f,x0,y0,y1,n,r,s=1,yy=None): # a row of teeth
    return [ell(on(f,x,y0),(r,r*1.5,r)) for x in np.linspace(-x0,x0,n)]
# ---- heads, made around (0,0,0), about one unit wide
def cathead(fm,inner=(232,150,150),muz=None,iris=(120,170,40),ears='cat',nose=(210,96,100),glass=False,lids=True,mouth=True,cheeks=1.,angry=0,whisk=True):
    h=join(.14,ell((0,0,0),(.52,.45,.44)),ell((0,-.12,.12),(.47*cheeks,.3,.36)))
    E=[];I=[]
    for s in(-1,1):
        if ears=='cat': a,b=(s*.31,.26,.0),(s*.43,.64,.0);e=join(.03,cone(a,b,.19,.02));e=(lambda g,s=s:lambda p:np.maximum(g(p),-(Z(p)+.09)))(e);e=cut(e,cone((s*.32,.3,.17),(s*.425,.58,.1),.13,.01),.02);I.append((lambda g:lambda p:g(p))(poly([(s*.18,.3),(s*.45,.28),(s*.42,.56)][::s],-.05,.0,.02)))
        elif ears=='dog': e=join(.03,cone((s*.3,.28,0),(s*.4,.6,.02),.17,.05));e=cut(e,cone((s*.31,.32,.16),(s*.4,.55,.12),.1,.02),.02);I.append(cone((s*.31,.32,.06),(s*.4,.54,.06),.1,.02))
        elif ears=='bear': e=ell((s*.4,.36,0),(.17,.17,.1));e=cut(e,ell((s*.41,.36,.1),(.11,.11,.08)),.03);I.append(ell((s*.405,.36,.02),(.115,.115,.06)))
        E.append(e)
    h=join(.07,h,*E)
    mz=join(.05,*[ell((s*.105,-.17,.4),(.145,.115,.13)) for s in(-1,1)],ell((0,-.27,.36),(.12,.09,.1)));f=join(.04,h,mz)
    o=[(h,fm),(mz,muz or white)]
    if I: o.append((join(0,*I),M(tuple(np.array(inner)*.8),inner)))
    o.append((join(.03,ell((0,-.075,.53),(.065,.042,.04)),ell((0,-.1,.52),(.03,.03,.035))),M(tuple(np.array(nose)*.7),nose)))
    if mouth: o+=[(join(0,tube(curveon(f,[0,s*.07,s*.15,s*.19],[-.17,-.225,-.215,-.18]),[.013,.014,.013,.006],4),tube(curveon(f,[0,0],[-.11,-.17]),[.011,.012],2)),dark) for s in(-1,1)]
    if whisk: o.append((join(0,*[tube([(s*.2,-.16+i*.04,.44),(s*.42,-.15+i*.07,.42),(s*.62,-.19+i*.1,.34)],[.008,.007,.004],4) for s in(-1,1) for i in(-1,0,1)]),white))
    if not glass:
        o+=eyes(h,.2,.055,.125,.42,iris=iris,pr=.66,lid=fm if lids else None,cover=.27+angry*.12)
        if angry: o+=brows(h,.2,.2,.1,.035,-.05*angry,(30,20,20))
    else: o+=glasses(h,0,.05,.32,.25,.1,ear=.5)
    return o,f
def cowhead(patch=True,glass=False,open_=False,base=None):
    h=join(.16,ell((0,.08,0),(.38,.4,.36)),ell((0,-.2,.24),(.27,.24,.3)))
    ears=join(.0,*[ell((s*.5,.12,-.02),(.2,.085,.06),rot(0,0,s*-14)) for s in(-1,1)]);h2=join(.06,h,ears)
    W=base or M((214,206,202),(255,252,248))
    col=over(over(W,lambda p,n:step(.0,.05,noise(p*V(3.1,2.4,3)+V(4.2,1,2))-.5+np.where(X(p)>0,.13,-.02)-.6*step(.14,.04,np.abs(X(p))))*step(-.12,.0,Y(p)) if patch else 0*X(p),(34,28,32)),lambda p,n:step(.012,-.03,Y(p)+.10+.35*X(p)**2-.0)*step(.08,.2,Z(p)),M((222,130,132),(255,190,188)))
    horn=join(0,*[tube([(s*.2,.4,0),(s*.36,.52,.02),(s*.38,.72,.06)],[.075,.06,.015]) for s in(-1,1)])
    o=[(h2,col),(horn,lambda p,n:mix(rgb(238,222,188),rgb(120,96,76),step(.55,.72,Y(p)))),(join(0,*[ell(on(h,s*.11,-.17,.01),(.045,.055,.04),rot(0,0,s*20)) for s in(-1,1)]),flat((120,50,56))),(join(.05,ell((0,.47,.12),(.14,.09,.13)),ell((.05,.4,.27),(.07,.09,.06)),ell((-.05,.41,.27),(.06,.08,.06))),fur((30,24,26),(80,66,66)))]
    o+=smile(h,0,-.33,.16,.04,.016)
    if glass: o+=glasses(h,0,.12,.3,.24,.1,ear=.4)
    else: o+=eyes(h,.2,.12,.105,.4,iris=(50,28,16),pr=.85,lid=M((60,48,50),(110,92,92)),cover=.24,turn=.5)
    return o,h
def apehead(fm,face=((150,104,78),(226,176,138)),glass=False,frown=.0,long_=0,iris=(110,62,24)):
    h=join(.12,ell((0,.08,-.04),(.44,.45,.42)),ell((0,-.12,.02),(.42,.33,.38)));earr=join(0,*[ell((s*.47,.0,-.02),(.12,.16,.06),rot(0,s*20,0)) for s in(-1,1)])
    fc=join(.07,*[ell((s*.15,.09,.3),(.19,.17,.12)) for s in(-1,1)],ell((0,-.2-long_*.2,.3),(.27,.2+long_*.2,.2)));br=join(.05,*[tube([(s*.02,.2,.4),(s*.17,.24,.37),(s*.32,.16,.25)],[.06,.065,.045]) for s in(-1,1)])
    F=M(*face,7);fc2=join(.05,fc,br);o=[(h,fm),(join(.02,fc2,earr),F)]
    o.append((join(.03,ell((0,-.03-long_*.25,.46),(.075,.05,.05)),*[ell((s*.05,-.06-long_*.27,.46),(.05,.04,.045)) for s in(-1,1)]),F));o.append((join(0,*[ell((s*.04,-.075-long_*.29,.495),(.022,.018,.02)) for s in(-1,1)]),dark))
    if long_: o.append((join(.03,tube([(0,.05,.42),(0,-.1,.52),(0,-.22,.54)],[.05,.075,.1])),F))
    o+=smile(fc2,0,-.26-long_*.22,.17,-.03 if frown else .03,.018)
    if glass: o+=glasses(fc2,0,.08,.3,.23,.09,ear=.45)
    else: o+=eyes(fc2,.155,.075,.085,.5,iris=iris,pr=.75,lid=F,cover=.25,turn=.12)
    return o,join(0,h,fc2)
def goosehead(col=None,bill=((226,106,10),(255,176,50)),glass=False,neck=.7,tilt=0): # base of the neck is the origin
    N=tube([(0,-.05,0),(0,neck*.45,-.03),(0,neck*.8,.0),(0,neck,.05)],[.2,.135,.125,.13]);hd=join(.08,N,ell((0,neck+.09,.09),(.17,.175,.21)))
    b=join(.03,ell((0,neck+.05,.34),(.09,.05,.17)),ell((0,neck+.02,.33),(.08,.035,.14)),ell((0,neck+.1,.27),(.07,.06,.07)))
    o=[(hd,col or M((206,210,222),(255,255,255))),(b,over(M(*bill),lambda p,n:step(.012,.004,np.abs(Y(p)-neck-.03))*step(.24,.3,Z(p)),(120,46,6)))]
    if glass: o+=glasses(hd,0,neck+.13,.2,.16,.07,z=.27,ear=.26)
    else:
        for s in(-1,1): q=hit(hd,s*2,neck+.13,.16,(-s,0,0),-.035);o+=eye(q,.055,(s,.05,.35),(30,22,20),1.2)
    return o,hd
def sharkhead(): pass
