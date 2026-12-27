// node art.js name...  : renders shots from shots.js as finished pictures
const {chromium}=require('playwright'),fs=require('fs'),http=require('http');
const SH=require('./shots.js');
const files={hero:'hero.tsv',boss:'/tmp/g7.tsv',pets:'/tmp/q7.tsv',new:'/tmp/under_pets.tsv'};
const load=(f,tag,c,rad)=>{const o=[];for(const l of fs.readFileSync(files[f],'latin1').split('\n')){const q=l.split('\t');if(q[0]!=='SC'||q[1]!==tag||q[2]!=='P')continue;const m=q[4].split(',').map(Number),z=q[5].split(',').map(Number),k=q[6].split(',').map(Number);if(!(+q[7]<1)||m.some(isNaN))continue;if(rad&&Math.hypot(m[0]-c[0],m[1]-c[1],m[2]-c[2])>rad)continue;if(c){m[0]-=c[0];m[1]-=c[1];m[2]-=c[2]}const nm=q[9]||'';if(files[f]==='hero.tsv'){const sd=Math.sign(m[0]);
const turn=a=>{const c=Math.cos(a),n=Math.sin(a),e=m.slice(3);for(let j=0;j<3;j++){m[3+j*3]=e[j*3]*c+e[j*3+1]*n;m[4+j*3]=-e[j*3]*n+e[j*3+1]*c}};
if(nm==='Lash'){turn(sd*.42);m[1]-=.07;m[2]-=.08;z[0]=.52;z[1]=.17}if(nm==='Brow'){turn(sd*.5);m[1]-=.09;m[2]-=.1;z[0]=.48;z[1]=.14}if(nm==='Mouth'){z[0]=.34;z[1]=.07;m[0]+=.05;turn(.14)}}
o.push([q[3],m,z,k,+q[7],q[8]==='1',q[9]||''])}return o};
const page=(shot,data,map)=>`<body style="margin:0;background:#000"><script type=module>import * as T from '/three.module.js';
const S=${JSON.stringify(shot)},D=${JSON.stringify(data)},W=S.w,H=S.h;
const r=new T.WebGLRenderer({antialias:true,preserveDrawingBuffer:true,alpha:false});r.setPixelRatio(1);r.setSize(W,H);r.shadowMap.enabled=true;r.shadowMap.type=T.PCFSoftShadowMap;
const s=new T.Scene();const tex=(w,h,f)=>{const c=document.createElement('canvas');c.width=w;c.height=h;f(c.getContext('2d'),w,h);const t=new T.CanvasTexture(c);t.colorSpace=T.SRGBColorSpace;return t};
s.background=tex(16,1024,(x,w,h)=>{const g=x.createLinearGradient(0,0,0,h);S.sky.forEach((c,i)=>g.addColorStop(i/(S.sky.length-1),c));x.fillStyle=g;x.fillRect(0,0,w,h)});
if(S.fog)s.fog=new T.Fog(...S.fog);
s.add(new T.HemisphereLight(...(S.hemi||[0xffe2d0,0x6a4a88,1.7])));
const sun=new T.DirectionalLight(...(S.sun||[0xffc890,2.6]));const C=S.center||[0,0,0];sun.position.set(C[0]+(S.from||[-14,18,-16])[0],C[1]+(S.from||[-14,18,-16])[1],C[2]+(S.from||[-14,18,-16])[2]);sun.target.position.set(...C);sun.castShadow=true;sun.shadow.mapSize.set(2048,2048);Object.assign(sun.shadow.camera,{left:-24,right:24,top:24,bottom:-24,near:.1,far:90});sun.shadow.bias=-.002;sun.shadow.normalBias=.04;s.add(sun,sun.target);
for(const l of S.lights||[]){const p=new T.PointLight(l[0],l[1],l[2],1.4);p.position.set(...l[3]);s.add(p)}
const ramp=new T.DataTexture(new Uint8Array([120,120,120,255,190,190,190,255,255,255,255,255]),3,1);ramp.magFilter=ramp.minFilter=T.NearestFilter;ramp.needsUpdate=true;
const ball=new T.SphereGeometry(.5,40,28),box=new T.BoxGeometry(1,1,1),cyl=new T.CylinderGeometry(.5,.5,1,48).rotateZ(Math.PI/2);
const glows=[],darks=[];
const mat=a=>new T.Matrix4().set(a[3],a[4],a[5],a[0],a[6],a[7],a[8],a[1],a[9],a[10],a[11],a[2],0,0,0,1),col=k=>new T.Color().setRGB(...k,T.SRGBColorSpace);
for(const a of D){const g=new T.Group();g.position.set(...a.at);g.rotation.set(...(a.turn||[0,0,0]));g.scale.setScalar(a.scale||1);s.add(g);
 const ink=new T.MeshBasicMaterial({color:a.ink||0x120e22,side:T.BackSide});
 for(let [sh,m,z,k,t,neon,nm] of a.parts){if(a.cloth)neon=false;if(neon&&t>.6)continue;const G=sh==='X'?box:sh==='C'?cyl:ball;if(sh==='B')z[0]=z[1]=z[2]=Math.min(...z);
  const M=mat(m),me=new T.Mesh(G,neon?new T.MeshBasicMaterial({color:col(k),transparent:t>0,opacity:1-t}):new T.MeshToonMaterial({color:col(k),gradientMap:ramp,transparent:t>0,opacity:1-t}));me.matrixAutoUpdate=false;me.matrix.copy(M).multiply(new T.Matrix4().makeScale(...z));me.castShadow=!neon;me.receiveShadow=!neon;g.add(me);(neon?glows:darks).push(me);
  if(a.line&&t<.1&&!/Eye|Iris|Pupil|Glint|Lash|Brow|Nose|Mouth|Spirit?Eye/.test(nm)&&Math.max(...z)>.22){const o=new T.Mesh(G,ink);o.matrixAutoUpdate=false;o.matrix.copy(M).multiply(new T.Matrix4().makeScale(...z.map(v=>v+a.line*2)));g.add(o);darks.push(o)}}}
${map?`const MAP=${map};{const seen=new Map();for(const [p,o,z,k,t,n,sh,mesh] of MAP){const G=mesh?ball:sh==='Cylinder'?cyl:sh==='Ball'?ball:box;const zz=sh==='Ball'&&!mesh?Array(3).fill(Math.min(...z)):z;const me=new T.Mesh(G,n?new T.MeshBasicMaterial({color:col(k),transparent:t>0,opacity:1-t}):new T.MeshLambertMaterial({color:col(k),transparent:t>0,opacity:1-t}));me.matrixAutoUpdate=false;me.matrix.set(o[0][0],o[0][1],o[0][2],p[0],o[1][0],o[1][1],o[1][2],p[1],o[2][0],o[2][1],o[2][2],p[2],0,0,0,1);me.matrix.multiply(new T.Matrix4().makeScale(...zz));me.castShadow=me.receiveShadow=!n;s.add(me);(n?glows:darks).push(me)}}`:''}
const cam=new T.PerspectiveCamera(S.fov,W/H,.1,3000);cam.position.set(...S.cam);cam.up.set(Math.sin(S.roll||0),Math.cos(S.roll||0),0);cam.lookAt(...S.look);cam.updateMatrixWorld();
// a seeded random, so a picture comes out the same every time
let sd=S.seed||7;const R=()=>{sd=(sd*16807)%2147483647;return sd/2147483647};
const add2=(m,g)=>{m.renderOrder=g||2;s.add(m);glows.push(m);return m};
// Aura drawn as layered tongues of flame on a sheet behind someone
function flame(o){const [x,y,z]=o.at;const layers=o.colors;layers.forEach((c,i)=>{const k=1-i*(o.step||.17),n=o.tongues||13,pts=[];const wide=o.wide*k,tall=o.tall*k;
 const left=[],right=[];for(let j=0;j<=n;j++){const u=j/n,w=wide*Math.pow(Math.sin(Math.PI*Math.min(1,.16+u*.84)),.75)*(1-u*.35);left.push([-w,u*tall]);right.push([w,u*tall])}
 const sh=new T.Shape();sh.moveTo(0,-.35*k);const side=(L,d)=>{for(let j=0;j<n;j++){const [ax,ay]=L[j],[bx,by]=L[j+1];const out=(.24+R()*.3)*wide*(1-j/n*.3),up=tall*(.13+R()*.13);sh.quadraticCurveTo(ax+d*out*.7,ay+up*.12,ax+d*out,ay+up);sh.quadraticCurveTo(ax+d*out*.25,ay+up*.5,bx*.96,by)}};
 side(right,1);sh.quadraticCurveTo(right[n][0]*.4,tall*1.04,wide*.12,tall*1.32);sh.quadraticCurveTo(-wide*.02,tall*1.08,left[n][0],left[n][1]);
 for(let j=n;j>0;j--){const [ax,ay]=left[j],[bx,by]=left[j-1];const out=(.24+R()*.3)*wide*(1-j/n*.3),up=tall*(.13+R()*.13);sh.quadraticCurveTo(bx-out*.25,by+up*.5,bx-out,by+up);sh.quadraticCurveTo(bx-out*.7,by+up*.12,bx,by)}
 sh.lineTo(0,-.35*k);const m=add2(new T.Mesh(new T.ShapeGeometry(sh,10),new T.MeshBasicMaterial({color:c,transparent:true,opacity:o.fade?.[i]??.9,depthWrite:false,side:T.DoubleSide,fog:false})),1+i*.1);m.position.set(x,y+i*.12,z);m.lookAt(cam.position.x,m.position.y+(cam.position.y-m.position.y)*.5,cam.position.z);m.translateZ(-(o.back||1.4)+i*.05)})}
const soft=tex(128,128,(x,w)=>{const g=x.createRadialGradient(w/2,w/2,2,w/2,w/2,w/2);g.addColorStop(0,'rgba(255,255,255,1)');g.addColorStop(.35,'rgba(255,255,255,.45)');g.addColorStop(1,'rgba(255,255,255,0)');x.fillStyle=g;x.fillRect(0,0,w,w)});
function spot(at,size,c,op){const m=new T.Sprite(new T.SpriteMaterial({map:soft,color:c,transparent:true,opacity:op,blending:T.AdditiveBlending,depthWrite:false,fog:false}));m.scale.set(size,size,1);m.position.set(...at);return add2(m,1)}
function sparks(o){for(let i=0;i<o.count;i++){const a=R()*Math.PI*2,d=o.near+R()*(o.far-o.near),y=R()*o.high,z=(o.size||.12)*(.4+R());const m=new T.Mesh(new T.OctahedronGeometry(1,0),new T.MeshBasicMaterial({color:o.colors[i%o.colors.length],fog:false}));m.scale.set(z*.45,z*(1.4+R()*1.6),z*.45);m.position.set(o.at[0]+Math.cos(a)*d,o.at[1]+y,o.at[2]+Math.sin(a)*d);m.rotation.set(0,0,(R()-.5)*.5);add2(m,3)}}
function bolt(o){for(let b=0;b<o.count;b++){const a=R()*6.283,rad=o.r*(.7+R()*.6),pts=[];const n=8,y0=R()*o.h*.5,len=o.h*(.35+R()*.4);for(let i=0;i<=n;i++)pts.push(new T.Vector3(o.at[0]+Math.cos(a+i*.12)*rad+(R()-.5)*o.j,o.at[1]+y0+len*i/n,o.at[2]+Math.sin(a+i*.12)*rad+(R()-.5)*o.j));
 for(let i=0;i<n;i++){const A=pts[i],B=pts[i+1],L=A.distanceTo(B),w=o.w*(1-Math.abs(i/n-.5)*1.3);const m=new T.Mesh(new T.CylinderGeometry(w*.8,w,L*1.05,6),new T.MeshBasicMaterial({color:o.color,fog:false}));m.position.copy(A).lerp(B,.5);m.quaternion.setFromUnitVectors(new T.Vector3(0,1,0),B.clone().sub(A).normalize());add2(m,3)}}}
function ring(o){const m=new T.Mesh(new T.TorusGeometry(o.r,o.w,8,90),new T.MeshBasicMaterial({color:o.color,transparent:true,opacity:o.op||.95,fog:false}));m.position.set(...o.at);m.rotation.set(...(o.turn||[Math.PI/2,0,0]));add2(m,2)}
function orb(o){const m=new T.Mesh(new T.SphereGeometry(o.r,40,28),new T.MeshBasicMaterial({color:o.core||0xffffff,fog:false}));m.position.set(...o.at);add2(m,3);const h=new T.Mesh(new T.SphereGeometry(o.r*1.25,40,28),new T.MeshBasicMaterial({color:o.color,transparent:true,opacity:.55,depthWrite:false,fog:false}));h.position.set(...o.at);add2(h,3.1);spot(o.at,o.r*9,o.color,.8)}
function streak(o){const A=new T.Vector3(...o.from),B=new T.Vector3(...o.to),d=B.clone().sub(A),L=d.length();for(const [w,c,op] of [[o.w,o.color,.5],[o.w*.55,o.color,.85],[o.w*.28,0xffffff,1]]){const m=new T.Mesh(new T.CylinderGeometry(w,w*.35,L,24),new T.MeshBasicMaterial({color:c,transparent:true,opacity:op,depthWrite:false,fog:false}));m.position.copy(A).lerp(B,.5);m.quaternion.setFromUnitVectors(new T.Vector3(0,1,0),d.clone().normalize());add2(m,3)}}
function rocks(o){for(let i=0;i<o.count;i++){const a=R()*6.283,d=o.near+R()*(o.far-o.near),z=o.size*(.4+R()*.9);const g=new T.DodecahedronGeometry(z,0);const m=new T.Mesh(g,new T.MeshToonMaterial({color:o.color||0x5a4a62,gradientMap:ramp}));m.position.set(o.at[0]+Math.cos(a)*d,o.at[1]+R()*o.high,o.at[2]+Math.sin(a)*d);m.rotation.set(R()*6,R()*6,0);m.scale.y=.75;s.add(m);darks.push(m)}}
const FN={flame,sparks,bolt,ring,orb,streak,rocks,spot:o=>spot(o.at,o.size,o.color,o.op)};for(const f of S.fx||[])FN[f.do](f);
const F=document.createElement('canvas');F.width=W;F.height=H;document.body.append(F);const x=F.getContext('2d');
r.render(s,cam);x.drawImage(r.domElement,0,0);
// Bloom: only what glows, blurred and added back
const bg=s.background;s.background=new T.Color(0);const f0=s.fog;s.fog=null;const black=new T.MeshBasicMaterial({color:0});for(const d of darks){if(d.material.side!==T.BackSide)d.material=black;else d.visible=false}r.render(s,cam);
const q=document.createElement('canvas');q.width=W/4;q.height=H/4;const y=q.getContext('2d');y.drawImage(r.domElement,0,0,q.width,q.height);
x.globalCompositeOperation='lighter';for(const [b,a] of S.bloom||[[2,.22],[8,.22],[24,.26]]){const t=document.createElement('canvas');t.width=q.width;t.height=q.height;const u=t.getContext('2d');u.filter='blur('+b+'px)';u.drawImage(q,0,0);x.globalAlpha=a;x.drawImage(t,0,0,W,H)}
x.globalAlpha=1;x.globalCompositeOperation='source-over';
// speed lines from the edges
if(S.lines){x.save();x.translate(W*S.lines.x,H*S.lines.y);x.fillStyle=S.lines.color;for(let i=0;i<S.lines.count;i++){const a=R()*6.283,n=Math.max(W,H)*(S.lines.near+R()*.25),f=Math.max(W,H)*1.3,w=.004+R()*.014;x.globalAlpha=.25+R()*.5;x.beginPath();x.moveTo(Math.cos(a)*n,Math.sin(a)*n);x.lineTo(Math.cos(a-w)*f,Math.sin(a-w)*f);x.lineTo(Math.cos(a+w)*f,Math.sin(a+w)*f);x.fill()}x.restore();x.globalAlpha=1}
{const g=x.createRadialGradient(W/2,H/2,H*.45,W/2,H/2,Math.hypot(W,H)*.56);g.addColorStop(0,'rgba(12,6,30,0)');g.addColorStop(1,'rgba(12,6,30,'+(S.edge??.5)+')');x.fillStyle=g;x.fillRect(0,0,W,H)}
// The title, in the game's own lettering
await document.fonts.load('80px PM');for(const t of S.text||[]){x.save();x.translate(W*t.x,H*t.y);x.rotate(t.tilt||0);x.font=t.size+'px PM';x.textAlign=t.align||'center';x.textBaseline='middle';x.lineJoin='round';const z=t.size;x.lineWidth=z*.3;x.strokeStyle='#1c1428';x.strokeText(t.t,z*.05,z*.07);x.fillStyle=x.strokeStyle='#d8432c';x.lineWidth=z*.08;x.strokeText(t.t,z*.045,z*.065);x.fillText(t.t,z*.045,z*.065);x.lineWidth=z*.1;x.strokeStyle='#1c1428';x.strokeText(t.t,0,0);x.fillStyle=t.color||'#fff3dc';x.fillText(t.t,0,0);x.restore()}
window.ok=1</script>`;
const mapRows=(near)=>{const o=[];(function w(n){const p=n.properties;if(p?.Size&&p.CFrame?.CFrame&&!((p.Transparency||0)>=1)){const c=p.CFrame.CFrame;if(!near||Math.hypot(c.position[0]-near[0],c.position[2]-near[1])<near[2])o.push([c.position,c.orientation,p.Size,p.Color||[.6,.6,.6],p.Transparency||0,p.Material==='Neon',p.Shape,(n.children||[]).some(k=>k.className==='SpecialMesh')])}(n.children||[]).forEach(w)})(JSON.parse(fs.readFileSync('/home/claude/amogh-game/map/Map.model.json')));return JSON.stringify(o)};
const fonts=fs.readFileSync('/home/claude/prev/fonts.css.html','utf8');
(async()=>{const b=await chromium.launch();for(const n of process.argv.slice(2)){const S=SH[n];const data=S.who.map(w=>({...w,parts:load(w.file,w.tag,w.from,w.rad)}));const html=fonts+page({...S,who:0},data,S.map?mapRows(S.map===true?null:S.map):'');
const sv=http.createServer((q,a)=>{if(q.url.endsWith('.js')){a.setHeader('content-type','text/javascript');a.end(fs.readFileSync('node_modules/three/build'+q.url))}else{a.setHeader('content-type','text/html');a.end(html)}}).listen(0);
const p=await b.newPage({viewport:{width:S.w,height:S.h}});p.on('pageerror',e=>console.log(n,e.message));await p.goto('http://localhost:'+sv.address().port);await p.waitForFunction('window.ok',null,{timeout:90000});await p.screenshot({path:n+'.png'});await p.close();sv.close();console.log(n)}await b.close()})()
