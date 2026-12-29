// Each icon is 200x200. K is the outline.
const K='#15151d';
const S=(d,f,w=9)=>`<path d="${d}" fill="${f}" stroke="${K}" stroke-width="${w}" stroke-linejoin="round" stroke-linecap="round"/>`;
const F=(d,f,o=1)=>`<path d="${d}" fill="${f}" opacity="${o}"/>`;
const L=(d,c,w,o=1)=>`<path d="${d}" fill="none" stroke="${c}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round" opacity="${o}"/>`;
const G=(x,y,s,r,b)=>`<g transform="translate(${x} ${y}) scale(${s}) rotate(${r})">${b}</g>`;
// one bundle of money, seen from above at an angle, middle at 0,0
const bundle=()=>S('M-52 -6 L10 -34 L56 -10 L-6 20 Z','url(#cashT)')+S('M-52 -6 L-6 20 L-6 44 L-52 18 Z','url(#cashL)')+S('M-6 20 L56 -10 L56 14 L-6 44 Z','url(#cashR)')
 +L('M-48 4 L-6 28 L52 0 M-48 11 L-6 35 L52 8','#1f7a35',2.5,.55)
 +S('M-26 -18 L-12 -24 L34 0 L20 7 Z','#fdfdf5',5)+S('M20 7 L34 0 L34 24 L20 31 Z','#e3e6d8',5)
 +`<ellipse cx="3" cy="-7" rx="11" ry="6" fill="#fff" opacity=".0"/>`+L('M-38 -8 L4 -27','#dcffd2',5,.8);
const coin=()=>`<ellipse cx="5" cy="4" rx="25" ry="27" fill="#c9780f" stroke="${K}" stroke-width="9"/><ellipse cx="0" cy="0" rx="25" ry="27" fill="url(#gold)" stroke="${K}" stroke-width="7"/><ellipse cx="0" cy="0" rx="16" ry="18" fill="none" stroke="#d98a12" stroke-width="4"/>`+`<text x="0" y="11" font-family="Mont" font-weight="900" font-size="30" text-anchor="middle" fill="#b86a08">$</text>`+L('M-15 -12 Q-10 -20 -2 -21','#fff',5,.9);
const I={};
I.cash1=()=>G(100,96,1.35,0,bundle())+G(58,146,1,0,coin());
I.cash2=()=>G(66,122,1.05,0,bundle())+G(132,132,1.05,0,bundle())+G(100,78,1.05,0,bundle())+G(46,164,.9,0,coin())+G(158,170,.72,0,coin());
I.cash3=()=>{let s='';for(const [x,y] of [[50,120],[104,104],[152,126],[100,146],[74,84],[128,86],[100,52]])s+=G(x,y,.92,0,bundle());return s+G(34,162,.92,0,coin())+G(74,178,.7,0,coin())+G(166,166,.95,0,coin())};
I.juice=()=>S('M78 36 h44 v20 q34 14 34 48 v52 q0 22 -22 22 h-68 q-22 0 -22 -22 v-52 q0 -34 34 -48 z','url(#glass)')+F('M52 104 q24 -14 48 0 t48 0 v52 q0 14 -14 14 h-68 q-14 0 -14 -14 z','url(#juice)')+F('M58 150 q42 18 84 0 v8 q0 10 -10 10 h-64 q-10 0 -10 -10z','#1f9a3b',.6)
 +S('M70 18 h60 q6 0 6 6 v14 q0 6 -6 6 h-60 q-6 0 -6 -6 v-14 q0 -6 6 -6z','url(#orange)')+L('M76 28 h20','#ffe2b0',5,.9)
 +S('M112 74 L74 126 h22 l-10 40 l42 -54 h-24 l12 -38z','url(#gold)',7)+L('M62 100 v40','#fff',8,.75)+`<circle cx="136" cy="118" r="5" fill="#d8ffd0"/><circle cx="128" cy="150" r="4" fill="#d8ffd0"/>`;
I.trail=()=>S('M14 150 Q60 178 104 132 Q128 106 150 104 L150 60 Q104 58 76 92 Q48 124 14 112z','url(#t1)')+F('M14 137 Q58 160 98 119 Q124 92 150 89 L150 75 Q114 74 88 105 Q58 142 14 125z','#fff',.85)+F('M14 124 Q50 138 82 99 Q108 66 150 67 L150 75 Q114 74 88 105 Q58 142 14 125z','#7ff0e0')
 +S('M146 44 q30 -8 42 18 q10 30 -12 46 q-22 14 -40 -2 q-16 -18 -8 -40 q4 -16 18 -22z','url(#pink)')+L('M144 66 q4 -10 14 -12','#fff',7,.9)
 +G(50,68,1,0,S('M0 -20 L6 -6 L20 0 L6 6 L0 20 L-6 6 L-20 0 L-6 -6z','#fff27a',6))+G(100,176,.7,0,S('M0 -20 L6 -6 L20 0 L6 6 L0 20 L-6 6 L-20 0 L-6 -6z','#ffffff',7));
I.helmet=()=>S('M30 118 Q28 42 104 38 Q172 40 174 116 L174 128 H30z','url(#red)')+F('M36 112 h132 v12 h-132z','#9d1622',.55)+L('M52 92 Q58 60 88 52','#fff',10,.85)
 +S('M96 34 h22 v84 h-22z','url(#white)',7)+S('M22 120 H150 Q188 122 190 140 Q190 150 176 148 L22 146 q-8 -13 0 -26z','url(#red2)')
 +S('M118 128 q22 0 22 22 v8 q0 18 -20 18 h-26','none',8)+G(166,44,1,0,S('M0 -26 L8 -9 L26 -12 L13 2 L22 18 L4 12 L-6 26 L-8 8 L-26 4 L-10 -6z','url(#gold)',6));
I.party=()=>`<g transform="translate(0 6)">`+S('M34 96 L100 52 L166 96 V176 H34z','url(#sky)')+S('M22 100 L100 44 L178 100 L166 114 L100 66 L34 114z','url(#pink)')+S('M80 176 v-42 q20 -22 40 0 v42z','#8b46e8',7)+S('M46 118 h24 v24 h-24z','#fff3b0',6)+S('M130 118 h24 v24 h-24z','#fff3b0',6)
 +S('M62 34 q-20 -4 -18 -20 q4 -14 20 -12 q18 4 14 20 q-4 12 -16 12z','#ff5a66',7)+S('M150 40 q-18 -6 -14 -22 q6 -14 22 -10 q16 6 10 22 q-6 12 -18 10z','#ffc93a',7)+S('M106 30 q-18 -6 -14 -20 q6 -12 20 -8 q14 6 10 20 q-6 10 -16 8z','#54c8ff',7)
 +L('M62 36 Q70 50 84 58 M106 32 V46 M148 42 Q138 54 122 62',K,4)+L('M50 12 q3 -4 8 -4 M98 9 q3 -4 7 -4 M142 16 q3 -4 7 -4','#fff',5,.9)
 +L('M34 116 Q68 134 100 116 Q132 134 166 116','#fff',4)+['#ff5a66','#ffc93a','#54e08a','#54c8ff','#ff7ac8','#ffc93a'].map((c,i)=>S(`M${42+i*21} ${[121,125,121,121,125,121][i]} l12 0 l-6 13z`,c,3.5)).join('')+'</g>';
I.crown=()=>S('M26 146 L16 62 L62 98 L100 34 L138 98 L184 62 L174 146z','url(#gold)')+F('M32 128 h136 l-2 16 h-132z','#d9820e',.65)+S('M26 140 h148 v28 q-74 12 -148 0z','url(#gold2)')
 +L('M34 86 L42 126 M100 58 L78 100','#fff6c2',8,.9)+[[16,58,'#52c4ff'],[100,30,'#ff4c5c'],[184,58,'#52c4ff']].map(([x,y,c])=>`<circle cx="${x}" cy="${y}" r="13" fill="${c}" stroke="${K}" stroke-width="7"/><circle cx="${x-4}" cy="${y-4}" r="4" fill="#fff"/>`).join('')
 +S('M100 104 l18 18 l-18 20 l-18 -20z','#a24df0',7)+F('M100 108 l-13 14 h13z','#d9b0ff')+`<circle cx="52" cy="155" r="7" fill="#ff4c5c" stroke="${K}" stroke-width="4"/><circle cx="148" cy="155" r="7" fill="#ff4c5c" stroke="${K}" stroke-width="4"/><circle cx="100" cy="158" r="7" fill="#52c4ff" stroke="${K}" stroke-width="4"/>`;
I.lucky=()=>S('M22 66 L100 98 V188 L22 150z','url(#lk1)')+S('M178 66 L100 98 V188 L178 150z','url(#lk2)')+S('M22 66 L100 36 L178 66 L100 98z','url(#lk3)')
 +L('M31 78 L31 142 M109 104 L109 174','#fff',6,.45)+L('M44 64 L96 45','#fff',7,.8)
 +G(61,124,1,0,`<g transform="matrix(1 .42 0 1 0 0)"><text x="0" y="24" font-family="Mont" font-weight="900" font-size="68" text-anchor="middle" fill="#fff" stroke="${K}" stroke-width="13" paint-order="stroke">?</text></g>`)
 +G(139,124,1,0,`<g transform="matrix(1 -.42 0 1 0 0)"><text x="0" y="24" font-family="Mont" font-weight="900" font-size="68" text-anchor="middle" fill="#ffe25a" stroke="${K}" stroke-width="13" paint-order="stroke">?</text></g>`)
 +G(100,24,1,0,S('M0 -22 L7 -7 L23 -5 L11 6 L15 22 L0 13 L-15 22 L-11 6 L-23 -5 L-7 -7z','url(#gold)',7));
const g=(id,a,b,c)=>`<linearGradient id="${id}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${a}"/><stop offset="${c||1}" stop-color="${b}"/></linearGradient>`;
const DEFS=`<svg width="0" height="0" style="position:absolute"><defs>${g('cashT','#8ff07a','#4fd05a')}${g('cashL','#3fbf50','#23913c')}${g('cashR','#2fa646','#1b7a33')}${g('gold','#fff07a','#ffae1c')}${g('gold2','#ffd24a','#f08c12')}${g('glass','#e9fbff','#9fdcf2')}${g('juice','#a4ff5a','#2fcf4a')}${g('orange','#ffb850','#f07a18')}${g('t1','#ff9ad8','#ff5cb4')}${g('pink','#ff9adb','#f0459f')}${g('red','#ff6a66','#d81f34')}${g('red2','#ff5a58','#b81428')}${g('white','#ffffff','#cfd8ea')}${g('sky','#b4ecff','#56b4f6')}${g('lk1','#ff8ae0','#d63cb0')}${g('lk2','#c04cf0','#7a22c4')}${g('lk3','#ffc4f0','#ff8ad8')}</defs></svg>`;
const svg=(n,s)=>`<svg viewBox="-6 -6 212 212" width="${s}" height="${s}" style="overflow:visible">${I[n]()}</svg>`;
if(typeof module!=='undefined')module.exports={I,DEFS,svg};
