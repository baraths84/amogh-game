// The hero's face, drawn by hand as shapes. face(o) gives svg for a 1024 square.
const P=(...a)=>a.map(p=>p.map(v=>Math.round(v*10)/10).join(',')).join(' ');
// A lock of hair: root one side, tip, root other side, with curved edges
const lock=(a,t,b,c1=.18,c2=-.12)=>{const m=(p,q,k)=>{const x=(p[0]+q[0])/2,y=(p[1]+q[1])/2,dx=q[0]-p[0],dy=q[1]-p[1];return [x-dy*k,y+dx*k]};
 const u=m(a,t,c1),v=m(t,b,c2);return `M${P(a)} Q${P(u)} ${P(t)} Q${P(v)} ${P(b)} Z`};
// A stroke that swells and thins, from points
const brush=(pts,w)=>{const L=[],R=[],n=pts.length;pts.forEach((p,i)=>{const q=pts[Math.min(n-1,i+1)],o=pts[Math.max(0,i-1)],d=Math.hypot(q[0]-o[0],q[1]-o[1])||1,k=w*Math.sin(Math.PI*(i+.15)/(n-.7));L.push([p[0]-(q[1]-o[1])/d*k,p[1]+(q[0]-o[0])/d*k]);R.unshift([p[0]+(q[1]-o[1])/d*k,p[1]-(q[0]-o[0])/d*k])});return `<path d="M${P(...L)} L${P(...R)} Z"/>`};
const curve=(a,b,c,n=14)=>[...Array(n+1)].map((_,i)=>{const t=i/n,u=1-t;return [u*u*a[0]+2*u*t*b[0]+t*t*c[0],u*u*a[1]+2*u*t*b[1]+t*t*c[1]]});
module.exports=(o={})=>{
const c={line:'#120b24',skin:'#f3b48c',shade:'#a8566a',deep:'#5c2a56',hair:'#241a4a',hair2:'#3a2c78',hair3:'#120c2e',rim:'#ff9a4a',cloth:'#1d7f8e',cloth2:'#0f4660',cloth3:'#4fd8cf',iris:'#48f4ff',iris2:'#0a6fb8',glow:'#5ff6ff',...o};
const back=[[[350,430],[40,585],[340,650]],[[350,350],[-30,420],[330,560]],[[380,280],[20,190],[310,470]],[[430,240],[130,10],[320,380]],[[500,230],[330,-90],[360,330]],[[570,230],[540,-140],[430,300]],[[640,240],[760,-60],[480,290]],[[700,290],[930,70],[560,280]],[[720,370],[1040,250],[640,300]],[[716,470],[1060,450],[690,370]],[[700,640],[1000,640],[706,470]]];
const mid=[[[300,470],[150,540],[330,560]],[[330,330],[150,300],[312,420]],[[420,250],[260,60],[350,330]],[[540,235],[440,-40],[430,290]],[[610,240],[640,10],[510,260]],[[680,280],[830,60],[590,270]],[[715,350],[930,200],[660,300]],[[720,430],[940,360],[700,360]],[[715,560],[930,540],[715,460]]];
const front=[[[330,330],[284,640],[404,350],-.12,.1],[[360,300],[352,540],[462,330],-.1,.12],[[420,290],[452,600],[540,320],-.06,.14],[[500,290],[566,560],[606,320],.08,.1],[[570,290],[668,548],[690,340],.12,.06],[[630,320],[744,632],[706,350],.16,.02]];
const hl=[[[372,392],[352,520],[392,380]],[[462,372],[456,560],[500,362]],[[582,380],[616,500],[612,368]],[[420,262],[446,340],[462,254]],[[520,250],[528,330],[552,250]],[[602,262],[582,350],[634,280]]];
const eye=(s)=>{const X=x=>512+s*(x-512),Q=(...a)=>P(...a.map(p=>[X(p[0]),p[1]]));const id='e'+(s>0?1:2);const bright=s>0;
 const shape=`M${Q([330,566])} C${Q([366,540],[440,566],[482,616])} C${Q([462,642],[402,650],[366,626])} C${Q([346,612],[336,590],[330,566])} Z`;
 return `<clipPath id="${id}"><path d="${shape}"/></clipPath><path d="${shape}" fill="${bright?'#fff6ee':'#d9c8e4'}"/><g clip-path="url(#${id})"><rect x="${X(410)-100}" y="545" width="200" height="34" fill="#8a6a9a" opacity=".55"/><ellipse cx="${X(420)}" cy="596" rx="40" ry="47" fill="${c.iris2}"/><ellipse cx="${X(420)}" cy="606" rx="34" ry="37" fill="${c.iris}"/><ellipse cx="${X(420)}" cy="616" rx="22" ry="20" fill="#e6ffff"/><ellipse cx="${X(420)}" cy="594" rx="10" ry="24" fill="#06203c"/><ellipse cx="${X(420)-16}" cy="578" rx="12" ry="9" fill="#fff"/><ellipse cx="${X(420)+17}" cy="618" rx="6" ry="5" fill="#fff"/></g>
 <g fill="${c.line}"><path d="M${Q([312,544])} C${Q([360,518],[450,548],[494,622])} C${Q([444,582],[384,566],[338,580])} L${Q([306,584])} L${Q([324,566])} L${Q([296,558])} Z"/>${brush(curve([X(372),634],[X(410),655],[X(452),640]),3.4)}${brush(curve([X(352),536],[X(420),526],[X(478),574]),2.6)}</g>
 <path d="M${Q([296,486])} C${Q([360,484],[450,512],[498,566])} C${Q([440,536],[372,518],[306,520])} Z" fill="${c.line}"/>`};
const skin='M322,400 L306,560 C312,650 350,730 410,780 L512,820 L614,780 C674,730 712,650 718,560 L702,400 Z';
const scarf='M262,640 C330,712 430,704 506,664 C590,704 694,712 762,640 C800,720 806,800 780,850 L900,1060 L120,1060 L244,850 C218,800 224,720 262,640 Z';
return `<g stroke-linejoin="round">
 <g fill="${c.hair3}" stroke="${c.line}" stroke-width="16">${back.map(l=>`<path d="${lock(...l)}"/>`).join('')}<ellipse cx="512" cy="430" rx="206" ry="190"/></g>
 <g fill="${c.hair}">${back.map(l=>`<path d="${lock(...l)}"/>`).join('')}<ellipse cx="512" cy="430" rx="204" ry="188"/></g>
 <path d="M300,420 L250,640 L300,720 L724,720 L770,640 L716,420 Z" fill="${c.hair3}"/><g fill="${c.hair2}">${mid.map(l=>`<path d="${lock(...l)}"/>`).join('')}</g><g fill="${c.hair}">${mid.map(([a,t,b])=>`<path d="${lock(a.map((v,i)=>v+(b[i]-v)*.32),t,b)}"/>`).join('')}</g>
 <g fill="${c.rim}">${back.slice(5).map(([a,t,b])=>`<path d="${lock(b.map((v,i)=>v+(a[i]-v)*.02),t,b.map((v,i)=>v+(a[i]-v)*.2),.1,-.08)}"/>`).join('')}</g>
 <path d="M120,1060 L250,820 C330,860 700,860 774,820 L904,1060 Z" fill="${c.hair3}"/>
 <path d="${skin}" fill="${c.skin}" stroke="${c.line}" stroke-width="12"/>
 <clipPath id="sk"><path d="${skin}"/></clipPath><g clip-path="url(#sk)">
  <path d="M290,380 L560,380 L540,520 L508,600 L524,664 L500,830 L290,830 Z" fill="${c.shade}"/>
  <path d="M290,380 L740,380 L740,470 L672,560 L640,470 L590,560 L540,470 L470,590 L420,480 L356,560 L330,480 L300,640 Z" fill="${c.deep}" opacity=".75"/>
  <path d="M700,520 L724,520 L724,700 L650,720 C690,660 702,600 700,520 Z" fill="${c.rim}"/>
  <path d="M290,560 C300,640 330,700 380,740 L290,760 Z" fill="${c.glow}" opacity=".5"/>
  <path d="M530,600 L546,650 L520,654 Z" fill="#ffd9b4"/>
 </g>
 <g fill="${c.line}">${brush(curve([522,606],[540,640],[520,656],8),4)}</g>
 ${eye(1)}${eye(-1)}
 <g fill="${c.line}">${brush([[640,650],[676,634],[706,606]],4)}${brush([[654,664],[684,650],[706,630]],3)}</g>
 <path d="${scarf}" fill="${c.cloth}" stroke="${c.line}" stroke-width="14"/><clipPath id="sf"><path d="${scarf}"/></clipPath><g clip-path="url(#sf)">
  <path d="M200,620 C330,740 420,720 500,676 L470,760 C400,800 330,800 236,770 L300,860 C400,900 470,880 540,850 L430,1060 L100,1060 Z" fill="${c.cloth2}"/>
  <path d="M506,700 C590,744 690,740 776,672 L786,720 C700,790 600,790 506,744 Z" fill="${c.cloth3}" opacity=".9"/>
  <path d="M560,860 C650,870 730,840 790,800 L810,850 C740,900 640,916 552,900 Z" fill="${c.cloth3}" opacity=".75"/>
  <path d="M742,640 L800,700 L812,800 L786,850 L910,1060 L850,1060 L748,850 C778,790 776,720 742,640 Z" fill="${c.rim}"/>
  <g fill="${c.line}">${brush(curve([246,760],[420,850],[640,790]),6)}${brush(curve([780,846],[640,930],[440,890]),7)}${brush(curve([300,690],[380,760],[470,730]),4.5)}${brush(curve([600,960],[680,960],[770,920]),5)}${brush(curve([250,870],[340,950],[470,960]),6)}</g></g>
 <g fill="${c.line}" stroke="${c.line}" stroke-width="13">${front.map(l=>`<path d="${lock(...l)}"/>`).join('')}</g>
 <path d="M314,400 C320,250 420,220 512,222 C620,222 706,260 712,400 L690,350 L330,350 Z" fill="${c.hair}"/>
 <g fill="${c.hair}">${front.map(l=>`<path d="${lock(...l)}"/>`).join('')}</g>
 <g fill="${c.hair2}">${hl.map(l=>`<path d="${lock(...l)}"/>`).join('')}</g>
 <g fill="${c.rim}"><path d="${lock([688,340],[744,632],[708,356],.16,.05)}"/><path d="${lock([648,330],[668,540],[668,336],.1,.1)}"/></g>
 <g fill="${c.glow}" opacity=".85"><path d="${lock([330,336],[284,632],[346,340],-.12,.14)}"/></g></g>`};
