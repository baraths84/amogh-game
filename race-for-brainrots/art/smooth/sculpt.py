# Smooth sculpting: shapes that melt together, turned into a light mesh with a painted texture
import numpy as np, sys, io, json
from skimage import measure
import fast_simplification, xatlas, trimesh
from PIL import Image
from scipy.ndimage import distance_transform_edt
V=lambda *a: np.array(a,float)
def ln(p): return np.sqrt((p*p).sum(-1))
def rot(rx=0,ry=0,rz=0):
    rx,ry,rz=np.radians([rx,ry,rz]);c,s=np.cos,np.sin
    X=np.array([[1,0,0],[0,c(rx),-s(rx)],[0,s(rx),c(rx)]]);Y=np.array([[c(ry),0,s(ry)],[0,1,0],[-s(ry),0,c(ry)]]);Z=np.array([[c(rz),-s(rz),0],[s(rz),c(rz),0],[0,0,1]])
    return Y@X@Z
def ell(c,r,R=None):
    c,r=V(*c),V(*r) if np.ndim(r) else V(r,r,r)
    def f(p):
        q=p-c
        if R is not None: q=q@R
        k0=ln(q/r);k1=ln(q/(r*r));return k0*(k0-1)/np.maximum(k1,1e-6)
    return f
def box(c,h,rd,R=None):
    c,h=V(*c),V(*h)-rd
    def f(p):
        q=p-c
        if R is not None: q=q@R
        d=np.abs(q)-h;return ln(np.maximum(d,0))+np.minimum(d.max(-1),0)-rd
    return f
def smin(a,b,k):
    if k<=0: return np.minimum(a,b)
    h=np.maximum(k-np.abs(a-b),0)/k;return np.minimum(a,b)-h*h*h*k/6
def join(k,*fs):
    def f(p):
        d=fs[0](p)
        for g in fs[1:]: d=smin(d,g(p),k)
        return d
    return f
def cut(a,b,k=0.02): return lambda p:-smin(-a(p),b(p),k)
def curve(pts,n=14):
    pts=[V(*x) for x in pts];P=[2*pts[0]-pts[1]]+pts+[2*pts[-1]-pts[-2]];o=[]
    for i in range(1,len(P)-2):
        for t in np.linspace(0,1,n,endpoint=False):
            a,b,c,d=P[i-1:i+3];o.append(.5*((2*b)+(-a+c)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t**3))
    return np.array(o+[pts[-1]])
def tube(pts,rs,n=8,flat=None):
    c=curve([tuple(p)+(r,) for p,r in zip(pts,rs)],n)
    def f(p):
        d=np.full(p.shape[:-1],9.)
        for a,b in zip(c[:-1],c[1:]):
            ab=b[:3]-a[:3];t=np.clip(((p-a[:3])@ab)/max(ab@ab,1e-9),0,1)
            d=np.minimum(d,ln(p-a[:3]-t[...,None]*ab)-(a[3]+(b[3]-a[3])*t))
        return d
    return f
def poly(pts,z0,z1,rd=0.02,R=None,c=(0,0,0)): # a flat outline with thickness along z
    P=np.array(pts,float);c=V(*c)
    def f(p):
        q=p-c
        if R is not None: q=q@R
        x=q[...,:2];d=np.full(x.shape[:-1],1e9);s=np.ones(x.shape[:-1])
        for i in range(len(P)):
            a,b=P[i],P[i-1];e=b-a;w=x-a;t=np.clip((w@e)/(e@e),0,1);d=np.minimum(d,((w-t[...,None]*e)**2).sum(-1))
            c1=x[...,1]>=a[1];c2=x[...,1]<b[1];c3=e[0]*w[...,1]>e[1]*w[...,0]
            s=np.where((c1&c2&c3)|(~c1&~c2&~c3),-s,s)
        dx=s*np.sqrt(d)+rd;dz=np.abs(q[...,2]-(z0+z1)/2)-(z1-z0)/2+rd
        return np.minimum(np.maximum(dx,dz),0)+np.sqrt(np.maximum(dx,0)**2+np.maximum(dz,0)**2)-rd
    return f
def hit(f,x,y,z=3.,d=(0,0,-1),back=0.): # where a ray from the front meets the shape
    p=V(x,y,z);d=V(*d)/np.linalg.norm(d)
    for _ in range(120):
        s=float(f(p[None])[0])
        if s<1e-4: break
        p=p+d*s*.8
    return tuple(p-d*back)
_g=np.random.default_rng(3).random((32,32,32))
def noise(p):
    i=np.floor(p).astype(int);f=p-i;f=f*f*(3-2*f);o=0
    for a in (0,1):
        for b in (0,1):
            for c in (0,1):
                o=o+_g[(i[...,0]+a)%32,(i[...,1]+b)%32,(i[...,2]+c)%32]*np.where(a,f[...,0],1-f[...,0])*np.where(b,f[...,1],1-f[...,1])*np.where(c,f[...,2],1-f[...,2])
    return o
def fbm(p,n=4): return sum(noise(p*2**i+i*7.3)/2**(i+1) for i in range(n))
def rgb(*c): return np.array(c,float)/255
def mix(a,b,t): t=np.clip(t,0,1)[...,None];return a*(1-t)+b*t
def step(a,b,x): t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
def flat(c,spread=.06):
    c=rgb(*c);return lambda p,n:c*(1-spread+2*spread*fbm(p*5)[...,None])
def glasses(f,x,y,w,h,gap,z=None,tilt=0,ear=.5,drop=0):
    zz=max(hit(f,x+s*(gap/2+w*.5),y)[2] for s in (-1,1))+.05 if z is None else z
    R=rot(0,0,tilt)
    def lens(s,g):
        a,b=gap/2-g,gap/2+w+g;o=[(s*a,h*.5+g),(s*b,h*.56+g),(s*(b-.02),-h*.22-g),(s*(b-w*.22),-h*.5-g),(s*(a+w*.24),-h*.5-g),(s*(a+w*.03),-h*.15-g)]
        return o if s>0 else o[::-1]
    c=(x,y,zz)
    fr=join(.02,*[poly(lens(s,.045),-.05,.05,.03,R,c) for s in (-1,1)],poly([(-gap,h*.56+.05),(gap,h*.56+.05),(gap,h*.2),(-gap,h*.2)],-.05,.05,.03,R,c))
    arms=[tube([V(*c)+R@V(s*(gap/2+w+.03),h*.42,0),V(*c)+R@V(s*(gap/2+w+.07),h*.40,-.18),V(*c)+R@V(s*(gap/2+w+.03),h*.32,-ear)],[.045,.04,.035]) for s in (-1,1)]
    ls=join(0,*[poly(lens(s,-.005),.0,.066,.02,R,c) for s in (-1,1)])
    def shine(p,n):
        q=(p-V(*c))@R;t=np.zeros(p.shape[:-1])
        for s in (-1,1):
            u=q[...,0]-s*(gap/2+w*.5);v=q[...,1]
            t=np.maximum(t,.75*step(.03,0,np.abs(u+v*.5+w*.2)-w*.055)*step(-h*.35,h*.25,v));t=np.maximum(t,.35*step(.03,0,np.abs(u+v*.5+w*.0)-w*.02)*step(-h*.35,h*.25,v))
        base=mix(rgb(10,10,16),rgb(62,58,78),step(-h*.5,h*.6,q[...,1])**2*1.0)
        return mix(base,rgb(225,232,250),t)
    return [(join(.01,fr,*arms),flat((17,17,22),.02)),(ls,shine)]
def build(name,parts,tris=6000,res=150,tex=1024,lo=None,hi=None):
    fs=[p[0] for p in parts]
    allf=lambda p:np.min([f(p) for f in fs],0)
    lo=V(*(lo or(-1.3,-.05,-1.2)));hi=V(*(hi or(1.3,2.5,1.2)));h=(hi-lo).max()/res
    n=np.ceil((hi-lo)/h).astype(int)+1
    g=np.stack(np.meshgrid(*[lo[i]+h*np.arange(n[i]) for i in range(3)],indexing='ij'),-1).astype(np.float32)
    d=np.concatenate([allf(s) for s in np.array_split(g,24)])
    v,f,_,_=measure.marching_cubes(d,0);v=v*h+lo;f=f[:,::-1]
    v,f=fast_simplification.simplify(v.astype(np.float32),f.astype(np.int32),target_count=tris)
    def grad(p,e=.004):
        o=np.stack([allf(p+V(*(e*(i==0),e*(i==1),e*(i==2))))-allf(p-V(*(e*(i==0),e*(i==1),e*(i==2)))) for i in range(3)],-1);return o/np.maximum(ln(o)[...,None],1e-9)
    for _ in range(2): v=v-grad(v)*allf(v)[...,None]*.9
    nn=grad(v,.014)
    m=trimesh.Trimesh(v,f,process=False)
    if m.volume<0: f=f[:,::-1]
    vm,fi,uv=xatlas.parametrize(v.astype(np.float32),f.astype(np.uint32),nn.astype(np.float32))
    V3,N3=v[vm],nn[vm]
    # which place on the shape each dot of the texture is
    P=np.zeros((tex,tex,3));M=np.zeros((tex,tex),bool);px=uv*(tex-1)
    for t in fi:
        a,b,c=px[t];x0,y0=np.floor(np.min(px[t],0)-1).astype(int).clip(0);x1,y1=np.ceil(np.max(px[t],0)+1).astype(int).clip(0,tex-1)
        X,Y=np.meshgrid(np.arange(x0,x1+1),np.arange(y0,y1+1));D=(b[0]-a[0])*(c[1]-a[1])-(c[0]-a[0])*(b[1]-a[1])
        if abs(D)<1e-9: continue
        w1=((X-a[0])*(c[1]-a[1])-(c[0]-a[0])*(Y-a[1]))/D;w2=((b[0]-a[0])*(Y-a[1])-(X-a[0])*(b[1]-a[1]))/D;w0=1-w1-w2
        k=(w0>-.03)&(w1>-.03)&(w2>-.03);q=w0[...,None]*V3[t[0]]+w1[...,None]*V3[t[1]]+w2[...,None]*V3[t[2]]
        P[Y[k],X[k]]=q[k];M[Y[k],X[k]]=True
    p=P[M];out=[]
    for s in np.array_split(p,16):
        for _ in range(2): s=s-grad(s)*allf(s)[...,None]*.9
        N=grad(s,.016);D=np.stack([f(s) for f in fs]);w=D.argmin(0);col=np.zeros_like(s)
        for i,(_,c) in enumerate(parts):
            k=w==i
            if k.any(): col[k]=c(s[k],N[k])
        ao=0
        for i,e in enumerate((.03,.07,.14,.26)): ao=ao+np.maximum(e-allf(s+N*e),0)/e*(.42,.3,.2,.12)[i]
        col=col*(1-.6*np.clip(ao,0,1))[...,None]*(.95+.1*N[...,1:2]);g=(col@V(.3,.59,.11))[...,None];col=np.clip(g+(col-g)*1.22,0,1)
        out.append(col)
    T=np.zeros((tex,tex,3));T[M]=np.concatenate(out)
    ix=distance_transform_edt(~M,return_distances=False,return_indices=True);T=T[ix[0],ix[1]]
    im=Image.fromarray((np.clip(T,0,1)*255).astype(np.uint8))
    uv2=uv*(tex-1)/tex+.5/tex;uv2[:,1]=1-uv2[:,1]
    mat=trimesh.visual.material.PBRMaterial(baseColorTexture=im,metallicFactor=0,roughnessFactor=.55)
    m=trimesh.Trimesh(V3,fi,vertex_normals=N3,visual=trimesh.visual.TextureVisuals(uv=uv2,material=mat),process=False)
    m.export(name+'.glb');print(name,len(fi),'triangles',flush=True)
