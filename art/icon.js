const {chromium}=require('playwright'),fs=require('fs');const face=require('./face.js');
let sd=11;const R=()=>(sd=sd*16807%2147483647)/2147483647;
const flames=(n,cx,cy,r1,r2,w)=>{let d='';for(let i=0;i<n;i++){const a=i/n*6.283,b=a+.22+R()*.1,r=r1+(r2-r1)*R(),x=cx+Math.cos(b)*r,y=cy+Math.sin(b)*r-r*.18;d+=`M${cx+Math.cos(a-w)*r1*.8},${cy+Math.sin(a-w)*r1*.8} Q${cx+Math.cos(a-w*.3)*r*.8},${cy+Math.sin(a-w*.3)*r*.8} ${x},${y} Q${cx+Math.cos(a+w*.9)*r*.72},${cy+Math.sin(a+w*.9)*r*.72} ${cx+Math.cos(a+w)*r1*.8},${cy+Math.sin(a+w)*r1*.8} Z `}return d};
const embers=(n,c)=>[...Array(n)].map(()=>{let x=R()*1024,y=R()*1024;if(Math.hypot(x-520,y-560)<400){x=x<512?x*.25:1024-(1024-x)*.25}const s=5+R()*15,a=R()*50-25;return `<path transform="translate(${x},${y}) rotate(${a})" d="M0,${-s*2} L${s*.5},0 L0,${s*1.3} L${-s*.5},0 Z" fill="${c[R()*c.length|0]}"/>`}).join('');
const svg=`<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024"><defs>
<radialGradient id="bg" cx=".56" cy=".42" r=".8"><stop offset="0" stop-color="#ffd86a"/><stop offset=".28" stop-color="#ff9a3a"/><stop offset=".6" stop-color="#e2412f"/><stop offset="1" stop-color="#5a1240"/></radialGradient>
<filter id="b1" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="26"/></filter><filter id="b2" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="9"/></filter></defs>
<rect width="1024" height="1024" fill="url(#bg)"/>
<path d="${flames(17,540,520,430,820,.2)}" fill="#ffc04a" opacity=".8"/><path d="${flames(15,540,520,380,650,.22)}" fill="#fff0a8" opacity=".9"/>
<g transform="translate(530,640) rotate(-7) scale(1.16) translate(-512,-590)">${face()}
<g filter="url(#b1)" opacity=".75"><ellipse cx="420" cy="600" rx="86" ry="42" fill="#28e0ff"/><ellipse cx="604" cy="600" rx="74" ry="36" fill="#28e0ff"/></g>
<g filter="url(#b2)" fill="#9ffcff"><path d="M400,588 C330,560 240,500 60,470 C230,520 310,590 392,612 Z"/></g><path d="M404,592 C330,564 250,512 110,484 C240,530 316,588 396,606 Z" fill="#eaffff"/></g>
${embers(26,['#fff2b0','#ffd24a','#8ffaff'])}</svg>`;
(async()=>{const b=await chromium.launch(),p=await b.newPage({viewport:{width:1024,height:1024}});await p.setContent(`<body style="margin:0">${svg}`);await p.screenshot({path:'icon.png'});await p.setContent(`<body style="margin:0;background:#222"><img src="data:image/png;base64,${fs.readFileSync('icon.png').toString('base64')}" width=150 height=150>`);await p.screenshot({path:'small.png',clip:{x:0,y:0,width:150,height:150}});await b.close()})()
