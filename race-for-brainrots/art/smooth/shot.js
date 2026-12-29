const {chromium}=require('playwright'),fs=require('fs'),http=require('http'),path=require('path');
const names=process.argv[2].split(','),out=process.argv[3],yaw=+(process.argv[4]||25),bg=process.argv[5]||'dark',cols=+(process.argv[6]||2),cw=800,ch=800;
const html=`<body style=margin:0><script type=importmap>{"imports":{"three":"/n/three/build/three.module.js","three/addons/":"/n/three/examples/jsm/"}}</script><script type=module>
import * as T from 'three';import {GLTFLoader} from 'three/addons/loaders/GLTFLoader.js';import {RoomEnvironment} from 'three/addons/environments/RoomEnvironment.js';
const N=${JSON.stringify(names)},W=${cols*cw},H=${Math.ceil(names.length/cols)*ch};
const r=new T.WebGLRenderer({antialias:true,preserveDrawingBuffer:true});r.setSize(W,H);document.body.append(r.domElement);r.setScissorTest(true);r.toneMapping=T.NoToneMapping;r.shadowMap.enabled=true;r.shadowMap.type=T.PCFSoftShadowMap;
const pm=new T.PMREMGenerator(r),env=pm.fromScene(new RoomEnvironment(),.04).texture;
for(let i=0;i<N.length;i++){const s=new T.Scene();s.environment=env;s.environmentIntensity=.42;s.background=new T.Color('${bg}'==='dark'?0x1b2140:0x9fd0ff);
let g;try{g=(await new GLTFLoader().loadAsync('/f/'+N[i]+'.glb')).scene}catch{continue}const b=new T.Box3().setFromObject(g),h=b.max.y;g.rotation.y=${yaw}*Math.PI/180;g.traverse(o=>{if(o.isMesh){o.castShadow=o.receiveShadow=true;o.material.map.anisotropy=8}});s.add(g);
const fl=new T.Mesh(new T.CircleGeometry(1.6,64),new T.MeshStandardMaterial({color:'${bg}'==='dark'?0x2a3260:0x7bcf5a}));fl.rotation.x=-Math.PI/2;fl.receiveShadow=true;s.add(fl);
const k=new T.DirectionalLight(0xfff0dd,1.7);k.position.set(2,4,4);k.castShadow=true;k.shadow.mapSize.set(2048,2048);k.shadow.normalBias=.02;s.add(k);s.add(new T.HemisphereLight(0xdfe8ff,0x55506a,.8));
const m=new T.DirectionalLight(0x7f9dff,2);m.position.set(-3,3,-3);s.add(m);
const c=new T.PerspectiveCamera(30,1,.1,50);c.position.set(0,h*.75,h*2.65);c.lookAt(0,h*.48,0);
const x=(i%${cols})*${cw},y=H-(Math.floor(i/${cols})+1)*${ch};r.setViewport(x,y,${cw},${ch});r.setScissor(x,y,${cw},${ch});r.render(s,c)}
document.title='ok'</script>`;
const srv=http.createServer((q,a)=>{const u=q.url;if(u==='/'){a.setHeader('content-type','text/html');return a.end(html)}const p=u.startsWith('/n/')?'/tmp/view/node_modules/'+u.slice(3):'/tmp/sm/'+path.basename(u);try{const d=fs.readFileSync(p);a.setHeader('content-type',u.endsWith('.js')?'text/javascript':'application/octet-stream');a.end(d)}catch{a.statusCode=404;a.end()}}).listen(0,async()=>{
const b=await chromium.launch({args:['--use-gl=swiftshader','--enable-webgl','--ignore-gpu-blocklist']});const p=await b.newPage({viewport:{width:cols*cw,height:Math.ceil(names.length/cols)*ch}});p.on('console',m=>m.type()==='error'&&console.log(m.text()));p.on('pageerror',e=>console.log(e.message));
await p.goto('http://127.0.0.1:'+srv.address().port+'/');await p.waitForFunction(()=>document.title==='ok',null,{timeout:60000});await p.screenshot({path:out});await b.close();srv.close()});
