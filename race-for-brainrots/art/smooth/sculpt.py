# Smooth sculpting: shapes that melt together, turned into a light mesh with a painted texture
import numpy as np, sys, io, json, os
import numba as nb
from skimage import measure
import fast_simplification, xatlas, trimesh
from PIL import Image
from scipy.ndimage import distance_transform_edt
V=lambda *a: np.array(a,float)
def flatten(f): # runs on a plain list of points
    return lambda p: f(np.ascontiguousarray(p,dtype=np.float64).reshape(-1,3)).reshape(p.shape[:-1])
def ln(p): return np.sqrt((p*p).sum(-1))
def rot(rx=0,ry=0,rz=0):
    rx,ry,rz=np.radians([rx,ry,rz]);c,s=np.cos,np.sin
    X=np.array([[1,0,0],[0,c(rx),-s(rx)],[0,s(rx),c(rx)]]);Y=np.array([[c(ry),0,s(ry)],[0,1,0],[-s(ry),0,c(ry)]]);Z=np.array([[c(rz),-s(rz),0],[s(rz),c(rz),0],[0,0,1]])
    return Y@X@Z
@nb.njit(fastmath=True,cache=True)
def _ell(p,c,r,R):
    o=np.empty(len(p))
    for i in range(len(p)):
        u,v,w=p[i,0]-c[0],p[i,1]-c[1],p[i,2]-c[2]
        x=(u*R[0,0]+v*R[1,0]+w*R[2,0])/r[0];y=(u*R[0,1]+v*R[1,1]+w*R[2,1])/r[1];z=(u*R[0,2]+v*R[1,2]+w*R[2,2])/r[2]
        k=np.sqrt(x*x+y*y+z*z);o[i]=k*(k-1)/max(np.sqrt((x/r[0])**2+(y/r[1])**2+(z/r[2])**2),1e-6)
    return o
def ell(c,r,R=None):
    c,r=V(*c),V(*r) if np.ndim(r) else V(r,r,r);R=np.ascontiguousarray(np.eye(3) if R is None else R)
    return flatten(lambda p:_ell(p,c,r,R))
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
@nb.njit(fastmath=True,cache=True)
def _tube(p,c):
    o=np.empty(len(p));m=len(c)-1
    e=c[1:]-c[:-1];q=np.empty(m)
    for j in range(m): q[j]=1/max(e[j,0]**2+e[j,1]**2+e[j,2]**2,1e-9)
    for i in range(len(p)):
        x,y,z=p[i,0],p[i,1],p[i,2];d=1e9
        for j in range(m):
            u,v,w=x-c[j,0],y-c[j,1],z-c[j,2];t=(u*e[j,0]+v*e[j,1]+w*e[j,2])*q[j]
            t=0. if t<0 else 1. if t>1 else t
            u-=t*e[j,0];v-=t*e[j,1];w-=t*e[j,2];k=np.sqrt(u*u+v*v+w*w)-c[j,3]-e[j,3]*t
            if k<d: d=k
        o[i]=d
    return o
def tube(pts,rs,n=8,flat=None):
    c=np.ascontiguousarray(curve([tuple(p)+(r,) for p,r in zip(pts,rs)],n))
    return flatten(lambda p:_tube(p,c))
@nb.njit(fastmath=True,cache=True)
def _poly(p,P,c,R,mid,half,rd):
    o=np.empty(len(p));n=len(P)
    for i in range(len(p)):
        u,v,w=p[i,0]-c[0],p[i,1]-c[1],p[i,2]-c[2]
        x=u*R[0,0]+v*R[1,0]+w*R[2,0];y=u*R[0,1]+v*R[1,1]+w*R[2,1];z=u*R[0,2]+v*R[1,2]+w*R[2,2]
        d=1e9;s=1.
        for j in range(n):
            a0,a1=P[j,0],P[j,1];e0,e1=P[j-1,0]-a0,P[j-1,1]-a1;w0,w1=x-a0,y-a1
            t=(w0*e0+w1*e1)/(e0*e0+e1*e1);t=0. if t<0 else 1. if t>1 else t
            d=min(d,(w0-t*e0)**2+(w1-t*e1)**2)
            c1=y>=a1;c2=y<P[j-1,1];c3=e0*w1>e1*w0
            if (c1 and c2 and c3) or (not c1 and not c2 and not c3): s=-s
        dx=s*np.sqrt(d)+rd;dz=abs(z-mid)-half+rd
        o[i]=min(max(dx,dz),0.)+np.sqrt(max(dx,0.)**2+max(dz,0.)**2)-rd
    return o
def poly(pts,z0,z1,rd=0.02,R=None,c=(0,0,0)): # a flat outline with thickness along z
    P=np.array(pts,float);c=V(*c);R=np.ascontiguousarray(np.eye(3) if R is None else R)
    return flatten(lambda p:_poly(p,P,c,R,(z0+z1)/2,(z1-z0)/2,rd))
def hit(f,x,y,z=3.,d=(0,0,-1),back=0.): # where a ray from the front meets the shape
    p=V(x,y,z);d=V(*d)/np.linalg.norm(d)
    for _ in range(120):
        s=float(f(p[None])[0])
        if s<1e-4: break
        p=p+d*s*.8
    return tuple(p-d*back)
_g=np.random.default_rng(3).random((32,32,32))
@nb.njit(fastmath=True,cache=True)
def _noise(p,g):
    o=np.empty(len(p))
    for i in range(len(p)):
        x,y,z=np.floor(p[i,0]),np.floor(p[i,1]),np.floor(p[i,2]);u,v,w=p[i,0]-x,p[i,1]-y,p[i,2]-z
        u=u*u*(3-2*u);v=v*v*(3-2*v);w=w*w*(3-2*w);X,Y,Z=int(x),int(y),int(z);t=0.
        for a in(0,1):
            for b in(0,1):
                for c in(0,1): t+=g[(X+a)%32,(Y+b)%32,(Z+c)%32]*(u if a else 1-u)*(v if b else 1-v)*(w if c else 1-w)
        o[i]=t
    return o
noise=flatten(lambda p:_noise(p,_g))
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
def cells(p,size): # groups of points that are close together
    k=np.floor(p/size).astype(np.int64);k-=k.min(0);m=k.max(0)+1
    i=(k[:,0]*m[1]+k[:,1])*m[2]+k[:,2];o=np.argsort(i,kind='stable');b=np.flatnonzero(np.diff(i[o]))+1
    return np.split(o,b)
def grad(f,p,e): # four looks around instead of six
    o=0
    for k in((1,-1,-1),(-1,-1,1),(-1,1,-1),(1,1,1)): k=V(*k);o=o+k*f(p+k*e)[...,None]
    return o/np.maximum(ln(o)[...,None],1e-9)
@nb.njit(cache=True)
def _bake(P,M,px,fi,V3):
    n=len(M)
    for i in range(len(fi)):
        t=fi[i];a0,a1=px[t[0],0],px[t[0],1];b0,b1=px[t[1],0]-a0,px[t[1],1]-a1;c0,c1=px[t[2],0]-a0,px[t[2],1]-a1;D=b0*c1-c0*b1
        if abs(D)<1e-9: continue
        for y in range(max(0,int(a1+min(0,b1,c1)-1)),min(n-1,int(a1+max(0,b1,c1)+2))+1):
            for x in range(max(0,int(a0+min(0,b0,c0)-1)),min(n-1,int(a0+max(0,b0,c0)+2))+1):
                u=((x-a0)*c1-c0*(y-a1))/D;v=(b0*(y-a1)-(x-a0)*b1)/D;w=1-u-v
                if u>-.03 and v>-.03 and w>-.03:
                    for k in range(3): P[y,x,k]=w*V3[t[0],k]+u*V3[t[1],k]+v*V3[t[2],k]
                    M[y,x]=True
def build(name,parts,tris=5000,res=170,tex=1024,out='.'):
    draft=bool(os.environ.get('DRAFT'))
    if draft: res,tex=110,400
    fs=[p[0] for p in parts]
    allf=lambda p:np.min([f(p) for f in fs],0)
    # where is it? A rough look first
    H=.11;c=np.stack(np.meshgrid(np.arange(-2.1,2.1,H),np.arange(-.3,3.3,H),np.arange(-2.1,2.1,H),indexing='ij'),-1)
    w=c[allf(c)<H*1.3];lo,hi=w.min(0)-.06,w.max(0)+.06;h=(hi-lo).max()/res
    B=8;nb=np.ceil((hi-lo)/h/B).astype(int)+1;n=nb*B
    bc=np.stack(np.meshgrid(*[lo[i]+h*(np.arange(nb[i])*B+(B-1)/2) for i in range(3)],indexing='ij'),-1).reshape(-1,3)
    bd=np.stack([f(bc) for f in fs]);bm=bd.min(0);reach=h*B*.95
    d=np.broadcast_to(bm[:,None,None,None],(len(bm),B,B,B)).copy()
    off=np.stack(np.meshgrid(*[h*(np.arange(B)-(B-1)/2)]*3,indexing='ij'),-1)
    near=np.flatnonzero(np.abs(bm)<reach*1.8)
    for ch in np.array_split(near,max(1,len(near)//300)):
        pts=bc[ch][:,None,None,None]+off;o=np.full(pts.shape[:-1],9.)
        for i,f in enumerate(fs):
            k=bd[i][ch]<bm[ch]+reach*2.6
            if k.any(): o[k]=np.minimum(o[k],f(pts[k]))
        d[ch]=o
    d=d.reshape(*nb,B,B,B).transpose(0,3,1,4,2,5).reshape(*n)
    v,f,_,_=measure.marching_cubes(d,0);v=v*h+lo;f=f[:,::-1]
    v,f=fast_simplification.simplify(v.astype(np.float32),f.astype(np.int32),target_count=tris)
    for _ in range(2): v=v-grad(allf,v,.004)*np.clip(allf(v),-h,h)[...,None]*.9
    nn=grad(allf,v,.012)
    if trimesh.Trimesh(v,f,process=False).volume<0: f=f[:,::-1]
    vm,fi,uv=xatlas.parametrize(v.astype(np.float32),f.astype(np.uint32),nn.astype(np.float32))
    V3,N3=v[vm],nn[vm]
    # which place on the shape each dot of the texture is
    P=np.zeros((tex,tex,3));M=np.zeros((tex,tex),bool);px=uv*(tex-1)
    _bake(P,M,px,fi.astype(np.int64),V3)
    p=P[M];done=np.zeros_like(p)
    for ix in cells(p,.16):
        s=p[ix];mid=(s.min(0)+s.max(0))/2;R=float(ln(s.max(0)-mid))
        cd=np.array([float(f(mid[None])[0]) for f in fs]);use=np.flatnonzero(cd<cd.min()+R*2.4+.3)
        F=[fs[i] for i in use];one=lambda q:np.min([f(q) for f in F],0)
        s=s-grad(one,s,.004)*np.clip(one(s),-.03,.03)[...,None]*.95
        N=grad(one,s,.014);w=np.stack([f(s) for f in F]).argmin(0);col=np.zeros_like(s)
        for i,u in enumerate(use):
            k=w==i
            if k.any(): col[k]=parts[u][1](s[k],N[k])
        ao=0
        for i,e in enumerate((.03,.08,.18)): ao=ao+np.maximum(e-one(s+N*e),0)/e*(.45,.33,.26)[i]
        col=col*(1-.6*np.clip(ao,0,1))[...,None]*(.95+.1*N[...,1:2]);g=(col@V(.3,.59,.11))[...,None];done[ix]=np.clip(g+(col-g)*1.22,0,1)
    T=np.zeros((tex,tex,3));T[M]=done
    ix=distance_transform_edt(~M,return_distances=False,return_indices=True);T=T[ix[0],ix[1]]
    im=Image.fromarray((np.clip(T,0,1)*255).astype(np.uint8))
    uv2=uv*(tex-1)/tex+.5/tex;uv2[:,1]=1-uv2[:,1]
    mat=trimesh.visual.material.PBRMaterial(baseColorTexture=im,metallicFactor=0,roughnessFactor=.55)
    m=trimesh.Trimesh(V3,fi,vertex_normals=N3,visual=trimesh.visual.TextureVisuals(uv=uv2,material=mat),process=False)
    im2=io.BytesIO();im.save(im2,'JPEG',quality=90);im2.seek(0);mat.baseColorTexture=Image.open(im2);m.export(out+'/'+name+'.glb');print(name,len(fi),'triangles',flush=True)
