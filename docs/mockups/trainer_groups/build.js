const src=require('fs').readFileSync(__dirname+'/screens.js','utf8');
require('fs').mkdirSync(__dirname+'/out/project',{recursive:true});
eval(src.replace(/const fs=require\('fs'\);/,'')
 .replace(/^/,"var fs=require('fs');").replace(/^const |^let /gm,'var ').replace(';let uid',';var uid').replace(";const OUT",";var OUT"));
// ---- light: the app's own light palette ----
const L={'#E9EDEC':'#15201E','#A9B2B0':'#46534F','#8A9391':'#53605C','#8FC4BC':'#1D665D','#6DA8A0':'#1D665D','#0A0C0C':'#F6F7F3','#14201F':'#DCE8E6','#1B2B29':'#C2D2CB','#171C1B':'#EAEFEB','#CB7A7A':'#A04444','#141817':'#FFFFFF','#2C4A46':'#BAD5CE','#C2A57B':'#80591F','#B5DCD6':'#124840','#060807':'#FFFFFF','#2A3130':'#C5D0CB'};
const light=h=>h.replace(/(16px 16px 16px 8px; background: )#1B2B29/g,'$1#DCE8E6').replace(/Knob'\] = s\[k\] \? '#060807' : '#A9B2B0'/g,"Knob'] = '#FFFFFF'").replace(/trialKnob: s\.trial \? '#060807' : '#A9B2B0'/,"trialKnob: '#FFFFFF'")
 .replace(/#[0-9A-F]{6}\b/g,m=>L[m]||m).replace(/rgba\(255,255,255,0\.0(\d)\)/g,(m,d)=>`rgba(21,32,30,${d=='8'?'0.14':'0.07'})`).replace(/rgba\(255,255,255,0\.10\)/g,'rgba(21,32,30,0.11)').replace(/rgba\(0,0,0,0\.45\)/g,'rgba(21,32,30,0.16)')
 .replace(/fill="#ffffff" opacity="\.07"/g,'fill="#15201e" opacity=".09"').replace(/href="(\w+)\.dc\.html"/g,'href="Light$1.dc.html"');
const all=[...r1,...r2].map(x=>x[0]);
for(const n of all)fs.writeFileSync(OUT+'Light'+n+'.dc.html',light(fs.readFileSync(OUT+n+'.dc.html','utf8')));
// no price on the light client screens
{const ed=(n,prs)=>{const p=OUT+n+'.dc.html';let h=fs.readFileSync(p,'utf8');for(const[x,y]of prs){const q=h.replace(x,y);if(q===h)throw n+x;h=q}if(h.includes('$40'))throw n+' still has a price';fs.writeFileSync(p,h)};
ed('LightJoin',[[/<div style="padding-bottom: 8px;[^>]*><span[^>]*>\$40 a month, set by Dana<\/span><span[^>]*>[^<]*<\/span><\/div>/,''],['Agree and start free week','Agree and join']]);
ed('LightMain',[['Your plan, $40 a month','Your plan']])}
// ---- Charles, from SteadyTortoise ----
const charles=w=>`<svg aria-hidden="true" width="${w}" height="${Math.round(w*41/83)}" viewBox="10 46 83 41" style="display: block; transform: scaleX(-1)"><defs><linearGradient id="sh" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#7EB6AE"></stop><stop offset="1" stop-color="#5A928A"></stop></linearGradient></defs><ellipse cx="48.6" cy="83.4" rx="33" ry="1.8" fill="#15201e" opacity=".3"></ellipse><path d="M23 72.2Q16.5 71.600 11.500 76.400Q17.500 78.600 23 76.600Z" fill="#A9B59A"></path><rect x="25.2" y="72" width="10.8" height="11.2" rx="4" fill="#8E9C78"></rect><rect x="56.2" y="72" width="10.8" height="11.2" rx="4" fill="#8E9C78"></rect><path d="M70 62L82 60L82 71L70 74Z" fill="#9DAA8D"></path><path d="M17 74A30 26 0 0 1 77 74Z" fill="url(#sh)"></path><rect x="16" y="71.800" width="62" height="4.600" rx="2.300" fill="#4B726D"></rect><ellipse cx="38.5" cy="55" rx="6.300" ry="2.800" fill="#fff" opacity=".2" transform="rotate(-18 38.5 55)"></ellipse><g transform="rotate(-10 78 66)"><circle cx="83" cy="64.3" r="7.2" fill="#A9B59A"></circle><circle cx="85.6" cy="62.2" r="1.700" fill="#060807"></circle><circle cx="86.200" cy="61.600" r=".6" fill="#E9EDEC"></circle><path d="M82.400 67.200Q85 69 87.600 67.200" fill="none" stroke="#6B7860" stroke-width="1" stroke-linecap="round"></path></g></svg>`;
const wm=`<div style="display: flex; align-items: center; gap: 18px"><svg aria-hidden="true" width="58" height="52" viewBox="0 0 26 24" fill="#1D665D">${stone(13,19,10,4)+stone(13,12,7,3.2)+stone(13,6,4.5,2.6)}</svg><span style="font-size: 48px; font-weight: 700; letter-spacing: -1.4px">Steady</span></div>`;
// the group's six colors, and one place left open on top
function openCairn(k){const order=['Theo','Priya','Luis','Nia','Ren','Maya'],W=130*k,H=205*k;let y=H-2,g='';order.forEach((n,i)=>{const[w,h,dx]=B[i],hh=h*k,nx=i<5?{w:B[i+1][0]*k,dx:(B[i+1][2]-dx)*k}:null;g+=boulder(20824+i,W/2+dx*k-w*k/2,y-hh,w*k,hh+(i?3*k:0),P[n][0],nx);y-=hh});
 const w=66*k,h=23*k,x=W/2-w/2,t=y-h-5*k,at=(a,b)=>[x+w/2+a*w/2,t+h/2+b*h/2];
 return `<svg role="img" aria-label="Six stones, each a different color, with a dashed outline on top for one more" width="${f(W)}" height="${f(H)}" viewBox="0 0 ${f(W)} ${f(H)}" style="display: block; flex: none">${g}<path d="${soft(OL[1].map(p=>at(...p)),.3)}" fill="#1D665D" fill-opacity=".08" stroke="#1D665D" stroke-width="5" stroke-dasharray="17 12" stroke-linecap="round"></path></svg>`}
const phone=(n,w)=>{const s=w/390,b=Math.round(w*.022);return `<div style="width: ${w}px; height: ${Math.round(844*s)}px; flex: none; box-sizing: content-box; border: ${b}px solid #15201E; border-radius: ${Math.round(46*s)}px; overflow: hidden; background: #F6F7F3"><div style="width: 390px; height: 844px; transform: scale(${s.toFixed(4)}); transform-origin: 0 0"><dc-import name="${n}" hint-size="390px,844px"></dc-import></div></div>`};
const hills=(h,a,b)=>`<svg aria-hidden="true" width="1080" height="${h}" viewBox="0 0 1080 ${h}" preserveAspectRatio="none" style="position: absolute; left: 0; bottom: 0"><path d="M0 ${a}C150 ${a-20} 324 ${a+6} 518 ${a}C734 ${a-10} 864 ${a-92} 1080 ${a-76}L1080 ${h}L0 ${h}Z" fill="#C2D2CB"></path>${b?`<path d="M0 ${b}C302 ${b-26} 724 ${b+20} 1080 ${b-6}L1080 ${h}L0 ${h}Z" fill="#F6F7F3"></path>`:''}</svg>`;
function poster(file,title,h,body){fs.writeFileSync(OUT+file+'.dc.html',`<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>${title}</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&display=swap">
<style>
body{margin:0}
</style>
</helmet>
<div style="position: relative; width: 1080px; height: ${h}px; box-sizing: border-box; overflow: hidden; background: #DCE8E6; color: #15201E; font-family: ${FF}">
${body}
</div>
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{"$preview":{"width":1080,"height":${h}}}'>
class Component extends DCLogic {
renderVals() { return {}; }
}
</script>
</body>
</html>
`)}
const hd=(t,s)=>`<h1 style="margin: 0; font-size: ${s}px; line-height: 1.02; font-weight: 700; letter-spacing: -${(s*.035).toFixed(1)}px; text-wrap: balance">${t}</h1>`,sub=(t,s)=>`<p style="margin: 0; font-size: ${s}px; line-height: 1.35; color: #46534F; text-wrap: balance">${t}</p>`;
poster('TeaserOpenSpot','Teaser story, the open spot',1920,`${hills(900,150,600)}
<div style="position: absolute; left: 84px; right: 84px; top: 260px; display: flex; flex-direction: column; gap: 34px">${hd('There’s a spot for your trainer.',124)}</div>
<div style="position: absolute; left: 70px; bottom: 294px">${openCairn(4)}</div>
<div style="position: absolute; right: 84px; bottom: 290px">${charles(350)}</div>
<div style="position: absolute; left: 84px; right: 84px; bottom: 130px; display: flex; align-items: center; justify-content: space-between">${wm}<span style="font-size: 40px; font-weight: 600; color: #1D665D">Trainer groups, coming soon</span></div>`);
poster('TeaserReveal','Teaser story, the reveal',1920,`${hills(1180,160)}
<div style="position: absolute; left: 84px; right: 84px; top: 200px; display: flex; flex-direction: column; gap: 30px">${wm}${hd('Your trainer.<br>Your people.<br>One group.',104)}${sub('Trainer groups are coming to Steady.',44)}</div>
<div style="position: absolute; left: 0; right: 0; top: 790px; display: flex; justify-content: center">${phone('LightMain',700)}</div>`);
poster('TeaserPost','Teaser post',1350,`${hills(800,150)}
<div style="position: absolute; left: 72px; right: 72px; top: 72px; display: flex; flex-direction: column; gap: 24px">${hd('Train together.<br>Talk to your trainer.',104)}${sub('Trainer groups are coming soon to Steady.',38)}</div>
<div style="position: absolute; left: 20px; right: 20px; top: 480px; display: flex; justify-content: space-between; align-items: flex-start"><div style="padding-top: 62px">${phone('LightMain',480)}</div>${phone('LightChallenge',480)}</div>`);
// ---- index ----
const ix=JSON.parse(fs.readFileSync(OUT+'canvas.json','utf8'));
ix.pages=[{id:'dark',name:'Dark screens'},{id:'light',name:'Light screens'},{id:'teaser',name:'Teaser'}];ix.launch={view:'canvas',page:'teaser'};
for(const n of all){const b=ix.boards[n+'.dc.html'];ix.boards['Light'+n+'.dc.html']={...b,page:'light'};b.page='dark';ix.order.push('Light'+n+'.dc.html')}
for(const k of ['client','trainer']){ix.notes['light-'+k]={...ix.notes[k],page:'light'};ix.notes[k].page='dark'}
[['TeaserOpenSpot','1. The open spot, story',1920],['TeaserReveal','2. The reveal, story',1920],['TeaserPost','Feed post',1350]].forEach(([n,t,h],i)=>{ix.boards[n+'.dc.html']={x:i*1160,y:0,w:1080,h,title:t,page:'teaser'};ix.order.push(n+'.dc.html')});
fs.writeFileSync(OUT+'canvas.json',JSON.stringify(ix,null,1));
