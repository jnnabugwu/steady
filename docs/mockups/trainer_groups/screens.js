const fs=require('fs');const OUT=__dirname+'/out/project/';
// ---- Steady's boulder painter, ported ----
class R{constructor(s){this.s=s>>>0}next(){this.s=(this.s+0x9E3779B9)>>>0;let z=this.s;z=Math.imul(z^(z>>>16),0x21F0AAAD)>>>0;z=Math.imul(z^(z>>>15),0x735A2D97)>>>0;return((z^(z>>>15))>>>0)/0x100000000}below(n){return Math.floor(this.next()*n)}between(a,b){return a+this.next()*(b-a)}}
const OL=[[[-.9,.62],[-1,.05],[-.8,-.52],[-.36,-.96],[.3,-1],[.78,-.66],[1,-.04],[.9,.62],[.52,1],[-.56,.98]],[[-.96,.5],[-.94,-.18],[-.6,-.8],[-.1,-1],[.52,-.94],[.92,-.42],[.98,.24],[.76,.82],[.24,1],[-.62,.96]],[[-.84,.74],[-1,.22],[-.9,-.4],[-.5,-.9],[.16,-.98],[.7,-.86],[.98,-.24],[.94,.44],[.62,.94],[-.4,1]]];
const f=n=>String(+n.toFixed(1));let uid=0;
const shade=(h,b)=>'#'+[1,3,5].map(i=>Math.min(255,Math.round(parseInt(h.slice(i,i+2),16)*b)).toString(16).padStart(2,'0')).join('');
const soft=(c,a)=>c.map((p,i)=>{const q=c[(i+c.length-1)%c.length],n=c[(i+1)%c.length],L=(u,v)=>[u[0]+(v[0]-u[0])*a,u[1]+(v[1]-u[1])*a],s=L(p,q),e=L(p,n);return(i?'L':'M')+f(s[0])+' '+f(s[1])+'Q'+f(p[0])+' '+f(p[1])+' '+f(e[0])+' '+f(e[1])}).join('')+'Z';
function boulder(seed,x,y,w,h,color,load){const r=new R(seed),at=(a,b)=>[x+w/2+a*w/2,y+h/2+b*h/2];
 const base=OL[r.below(3)],lean=r.next()<.5?1:-1,cl=v=>Math.max(-1,Math.min(1,v));
 const o=soft(base.map(p=>at(cl(p[0]*lean+r.between(-.045,.045)),cl(p[1]+r.between(-.03,.03)))),.3);
 const face=shade(color,[.92,1,1.07][r.below(3)]),u=r.between(-.1,.1);
 const a=at(-.52+u,-.26),b=at(.34+u,-.34+u),c=at(.44+u,.42),d=at(-.44+u,.5),id='b'+(++uid);
 const P=(pts,s)=>`<path d="${soft(pts,.1)}" fill="${shade(face,s)}"></path>`;
 let out=`<clipPath id="${id}"><path d="${o}"></path></clipPath><g clip-path="url(#${id})"><path d="${o}" fill="${face}"></path>`+P([at(-1.2,-.3),at(-.8,-1.3),at(1,-1.3),at(.94,-.62),b,a],1.24)+P([b,at(.94,-.62),at(1.3,-.5),at(1.3,1.3),at(.6,1.3),c],.72)+P([d,c,at(.6,1.3),at(-1.3,1.3),at(-1.2,.62)],.58);
 if(load)out+=`<ellipse cx="${f(x+w/2+load.dx+1)}" cy="${f(y+1)}" rx="${f(load.w*.47)}" ry="3" fill="#000" opacity=".45"></ellipse>`;
 return out+'</g>'}
const B=[[110,35,0],[99,32,3],[90,29,-2],[91,27,2],[78,24,-3],[68,22,2],[56,19,0]],DAY0=Date.UTC(2027,0,1)/864e5;
// days: l logged, p partial, . none
function cairn(days,color,who,k,label){const W=f(114*k),H=f(190*k);let g=[],y=190*k-1;const n=days.length;
 for(let i=0;i<n;i++){const[w,h,dx]=B[i],rh=h*k,cx=57*k+dx*k,s=days[i],ov=i?3*k:0;
  if(s==='.')g.push(`<rect x="${f(cx-w*k*.35)}" y="${f(y-rh+2*k)}" width="${f(w*k*.7)}" height="${f(rh-3*k)}" rx="${f(rh/2-1.5*k)}" fill="#ffffff" opacity=".07"></rect>`);
  else{const m=s==='p'?.72:1,ww=w*k*m,nx=days[i+1];
   const load=nx&&nx!=='.'?{w:B[i+1][0]*k*(nx==='p'?.72:1),dx:(B[i+1][2]-dx)*k}:null;
   g.push(boulder(DAY0+i+who*7,cx-ww/2,y-rh,ww,rh+ov,color,load))}
  y-=rh}
 return `<svg role="img" aria-label="${label}" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}" style="display: block; flex: none">${g.join('')}</svg>`}
// ---- people ----
const P={Dana:['#6DA8A0',31],Maya:['#B67E90',3],Theo:['#7C9C76',5],Priya:['#B58870',8],Luis:['#6F90B4',12],Ren:['#B59C5E',17],Nia:['#9C84B2',22]};
const DAYS={Maya:'lplll',Theo:'ll.lll',Priya:'lllpl',Luis:'pll.l',Ren:'l..l',Nia:'llplll'};
const av=(n,w=36,col)=>{const[c,s]=P[n],h=Math.round(w*.72);return `<svg aria-hidden="true" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}" style="display: block; flex: none">${boulder(s*131+7,0,0,w,h,col||c)}<text x="${w/2}" y="${f(h*.68)}" text-anchor="middle" font-size="${f(w*.38)}" font-weight="700" fill="#07100E">${n[0]}</text></svg>`};
const C={text:'#E9EDEC',sec:'#A9B2B0',ter:'#8A9391',teal:'#6DA8A0',lt:'#8FC4BC',tan:'#C2A57B',ground:'#0A0C0C',sky:'#14201F',hill:'#1B2B29',line:'rgba(255,255,255,0.08)',input:'#171C1B',alt:'#191E1D',mut:'#7E8886',del:'#CB7A7A'};
const FF="-apple-system, BlinkMacSystemFont, 'SF Pro Text', Inter, sans-serif";
const ic=(d,s=22,c='currentColor')=>`<svg aria-hidden="true" width="${s}" height="${s}" viewBox="0 0 24 24" fill="none" stroke="${c}" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" style="display: block; flex: none">${d}</svg>`;
const I={back:'<path d="M15 5l-7 7 7 7"></path>',send:'<path d="M12 19V5M6 11l6-6 6 6"></path>',pin:'<path d="M9 4h6l-1 6 3 3H7l3-3-1-6zM12 13v7"></path>',lock:'<path d="M6 11h12v9H6zM8.5 11V8a3.5 3.5 0 0 1 7 0v3"></path>',people:'<circle cx="9" cy="8" r="3.5"></circle><path d="M2.5 20c0-3.6 2.9-6 6.500-6s6.500 2.400 6.500 6M16 5a3.300 3.300 0 0 1 0 6.200M18 14.500c2.200.8 3.500 2.800 3.500 5.500"></path>',plus:'<path d="M12 5v14M5 12h14"></path>',sliders:'<path d="M4 8h9M17 8h3M4 16h3M11 16h9"></path><circle cx="15" cy="8" r="2"></circle><circle cx="9" cy="16" r="2"></circle>',trash:'<path d="M5 7h14M9 7V4h6v3M7 7l1 13h8l1-13"></path>',mute:'<path d="M4 10v4h4l5 4V6L8 10H4zM17 10l4 4M21 10l-4 4"></path>',reply:'<path d="M9 7l-5 5 5 5M4 12h10a6 6 0 0 1 6 6"></path>',chev:'<path d="M9 5l7 7-7 7"></path>'};
const ib=(d,l,extra='')=>`<button type="button" aria-label="${l}" ${extra} style="width: 44px; height: 44px; flex: none; display: grid; place-items: center; padding: 0; border: 0; border-radius: 32px; background: rgba(255,255,255,0.06); color: ${C.text}; cursor: pointer">${ic(I[d])}</button>`;
const ia=(d,l,href)=>`<a href="${href}" aria-label="${l}" style="width: 44px; height: 44px; flex: none; display: grid; place-items: center; border-radius: 32px; color: ${C.text}; text-decoration: none">${ic(I[d],24)}</a>`;
function page(file,title,body,logic='',bg=C.ground){fs.writeFileSync(OUT+file+'.dc.html',`<!doctype html>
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
a{color:#8FC4BC}a:hover{color:#B5DCD6}
button,input{font-family:inherit}
:focus-visible{outline:2px solid #8FC4BC;outline-offset:2px}
input::placeholder{color:#8A9391}
*{scrollbar-width:none}
</style>
</helmet>
<div style="position: relative; width: 390px; height: 844px; box-sizing: border-box; overflow: hidden; display: flex; flex-direction: column; background: ${bg}; color: ${C.text}; font-family: ${FF}; font-size: 15px; line-height: 1.45">
${body}
</div>
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{"$preview":{"width":390,"height":844}}'>
class Component extends DCLogic {
${logic||'renderVals() { return {}; }'}
}
</script>
</body>
</html>
`)}
const stone=(x,y,rx,ry)=>`<ellipse cx="${x}" cy="${y}" rx="${rx}" ry="${ry}"></ellipse>`,bar=(l,t)=>`<rect x="${l}" y="${t}" width="5" height="${23-t}" rx="2.5"></rect>`;
const tab=(l,d,on)=>`<button type="button" ${on?'aria-current="page"':''} style="flex: 1; height: 48px; display: flex; flex-direction: column; align-items: center; gap: 2px; padding: 0; border: 0; background: none; color: ${on?C.lt:C.sec}; font-size: 11px; font-weight: 600"><svg aria-hidden="true" width="26" height="26" viewBox="0 0 26 26" fill="currentColor">${d}</svg>${l}</button>`;
const tabs=`<nav aria-label="Main" style="flex: none; height: 84px; box-sizing: border-box; padding: 9px 20px 0; display: flex; align-items: flex-start; gap: 6px; background: ${C.ground}; border-top: 1px solid rgba(255,255,255,0.06)">${tab('Today',stone(13,19,10,4)+stone(13,12,7,3.2)+stone(13,6,4.5,2.6))}${tab('Week',bar(3,12)+bar(10.5,4)+bar(18,8))}${tab('Groups',stone(7,20,6,3)+stone(7,14.5,4,2.5)+stone(19,20,6,3)+stone(19,14.5,4.5,2.5)+stone(19,9.5,3,2.2),1)}<button type="button" aria-label="Add" style="width: 56px; height: 48px; flex: none; display: grid; place-items: center; border: 0; border-radius: 32px; background: ${C.teal}; color: #060807">${ic(I.plus,24)}</button></nav>`;
const chip=(t,on)=>`<button type="button" aria-pressed="${!!on}" style="min-height: 44px; padding: 0 16px; border: 0; border-radius: 32px; white-space: nowrap; font-size: 15px; font-weight: 600; background: ${on?'rgba(255,255,255,0.10)':'none'}; color: ${on?C.text:C.sec}">${t}</button>`;
const you={Maya:'#8B9494'};
function shelf(names,self){return `<div style="position: relative; flex: none; height: 172px; margin-top: 4px"><svg aria-hidden="true" width="390" height="172" viewBox="0 0 390 172" style="position: absolute; left: 0; top: 0"><path d="M0 84C55 77 117 86 187 84C265 80 312 50 390 56L390 172L0 172Z" fill="${C.hill}"></path><path d="M0 124C109 114 261 132 390 122L390 172L0 172Z" fill="${C.ground}"></path></svg><div style="position: absolute; left: 21px; right: 21px; bottom: 14px; display: grid; grid-template-columns: repeat(6, minmax(0, 1fr)); gap: 0">${names.map(n=>{const me=n===self;return `<div style="display: flex; flex-direction: column; align-items: center; gap: 8px">${cairn(DAYS[n],me?you.Maya:P[n][0],me?0:P[n][1],.5,(me?'Your':n+"'s")+' stones this week')}<span style="font-size: 13px; font-weight: 600; color: ${me?C.text:C.sec}">${me?'You':n}</span></div>`}).join('')}</div></div>`}
const dot=`<svg role="img" aria-label="New" width="12" height="9" viewBox="0 0 12 9" style="display: block; flex: none"><ellipse cx="6" cy="4.5" rx="6" ry="4.2" fill="${C.tan}"></ellipse></svg>`;
const row=(href,pic,t,sub,time,fresh,tag='',last)=>`<a href="${href}" style="display: flex; align-items: center; gap: 14px; min-height: 68px; box-sizing: border-box; padding: 10px 0; ${last?'':`border-bottom: 1px solid ${C.line}; `}color: ${C.text}; text-decoration: none"><span style="width: 44px; flex: none; display: grid; place-items: center; color: ${C.lt}">${pic}</span><span style="flex: 1; min-width: 0; display: flex; flex-direction: column; gap: 1px"><span style="display: flex; align-items: baseline; gap: 8px"><span style="font-size: 17px; font-weight: 600; letter-spacing: -0.2px">${t}</span>${tag?`<span style="font-size: 13px; color: ${C.lt}">${tag}</span>`:''}</span><span style="white-space: nowrap; overflow: hidden; text-overflow: ellipsis; color: ${fresh?C.text:C.sec}">${sub}</span></span><span style="flex: none; display: flex; flex-direction: column; align-items: flex-end; gap: 8px"><span style="font-size: 13px; color: ${C.ter}">${time}</span>${fresh?dot:'<span style="height: 9px"></span>'}</span></a>`;
const grp=(w=44)=>`<svg aria-hidden="true" width="44" height="34" viewBox="0 0 44 34" style="display: block">${boulder(901,0,13,25,20,P.Theo[0])}${boulder(905,18,12,26,21,P.Luis[0])}${boulder(914,10,0,24,18,C.teal)}</svg>`;
const h1=t=>`<h1 style="margin: 0; font-size: 34px; line-height: 1.05; font-weight: 700; letter-spacing: -0.8px">${t}</h1>`;
const h2=t=>`<h2 style="margin: 0; font-size: 20px; font-weight: 600; letter-spacing: -0.3px; line-height: 1.25">${t}</h2>`;
const top=(t,right)=>`<div style="flex: none; padding: 58px 24px 0; display: flex; align-items: center; justify-content: space-between; min-height: 44px">${h1(t)}${right||''}</div>`;
const race=`<svg aria-hidden="true" width="44" height="36" viewBox="0 0 44 36" style="display: block">${boulder(31,1,24,20,12,P.Priya[0])}${boulder(32,3,13,16,12,P.Maya[0])}${boulder(33,5,3,11,11,P.Ren[0])}${boulder(34,24,24,19,12,P.Theo[0])}${boulder(36,26,13,15,12,P.Luis[0])}</svg>`;
// ---- 1 client's group ----
page('Main','Your trainer group',`${top('Groups')}
<div style="flex: none; display: flex; align-items: center; gap: 4px; padding: 12px 20px 0">${chip('Strong Mornings',1)}${chip('Old roommates')}${ib('plus','Start or join another group')}</div>
<div style="flex: none; display: flex; align-items: center; gap: 12px; padding: 18px 24px 0">${av('Dana',44)}<div style="display: flex; flex-direction: column"><span style="font-size: 17px; font-weight: 600">Dana runs this group</span><span style="color: ${C.sec}">Trainer, with 6 people</span></div></div>
${shelf(['Maya','Theo','Priya','Luis','Ren','Nia'],'Maya')}
<div style="flex: 1; min-height: 0; background: ${C.ground}; padding: 8px 24px 0; display: flex; flex-direction: column">
${row('GroupChat.dc.html',grp(),'Group chat','Theo: Is Saturday still on if it rains?','9:12 AM',1)}
${row('PrivateChat.dc.html',av('Dana',42),'Dana','Great, keep it that way.','8:40 AM',1,'Only you two')}
${row('Challenge.dc.html',race,'January climb','Your team leads, 11 to 10','Day 6',0,'Challenge',1)}
<div style="margin-top: 18px; display: flex; flex-direction: column; gap: 4px">${h2('Next session')}<p style="margin: 0; color: ${C.sec}">Saturday, 8:00 AM, Riverside Park. Bring a mat.</p></div>
<div style="margin-top: 10px; display: flex; gap: 28px"><button type="button" style="min-height: 44px; padding: 0; border: 0; background: none; color: ${C.lt}; font-size: 15px; font-weight: 600">Your plan, $40 a month</button><button type="button" style="min-height: 44px; padding: 0; border: 0; background: none; color: ${C.lt}; font-size: 15px; font-weight: 600">Leave</button></div>
</div>
${tabs}`,'',C.sky);
// ---- chat pieces ----
const head=(href,pic,t,sub,right='')=>`<header style="flex: none; display: flex; align-items: center; gap: 8px; padding: 52px 16px 10px 8px; background: ${C.sky}">${ia('back','Back',href)}${pic}<div style="flex: 1; min-width: 0; padding-left: 4px; display: flex; flex-direction: column"><h1 style="margin: 0; font-size: 17px; line-height: 1.3; font-weight: 600; letter-spacing: -0.2px">${t}</h1><span style="font-size: 13px; color: ${C.sec}">${sub}</span></div>${right}</header>`;
const names=['Dana','Theo','Priya','Luis','Ren','Nia','Maya'];
const avs=(w,key='m')=>names.map(n=>`<sc-if value="{{ ${key}.is${n} }}" hint-placeholder-val="{{ false }}">${av(n,w)}</sc-if>`).join('');
const composer=(ph,note='')=>`<form onSubmit="{{ send }}" style="flex: none; margin: 0; padding: 10px 16px 30px; display: flex; flex-direction: column; gap: 8px; background: ${C.ground}; border-top: 1px solid rgba(255,255,255,0.06)">${note}<div style="display: flex; gap: 8px; align-items: center"><input id="msg" aria-label="${ph}" placeholder="${ph}" autocomplete="off" value="{{ draft }}" onChange="{{ type }}" style="flex: 1; min-width: 0; height: 48px; box-sizing: border-box; padding: 0 16px; border: 1px solid ${C.line}; border-radius: 16px; background: ${C.input}; color: ${C.text}; font-size: 16px"><button type="submit" aria-label="Send" style="width: 48px; height: 48px; flex: none; display: grid; place-items: center; padding: 0; border: 0; border-radius: 32px; background: ${C.teal}; color: #060807; cursor: pointer">${ic(I.send)}</button></div></form>`;
const list=(group,tap)=>{const bub=(bg,rad,own)=>{const st=`max-width: 100%; box-sizing: border-box; padding: 9px 14px; border: 0; border-radius: ${rad}; background: ${bg}; color: ${C.text}; font-size: 16px; line-height: 1.4; text-align: left; text-wrap: pretty`;return tap&&!own?`<button type="button" onClick="{{ m.pick }}" aria-label="{{ m.label }}" style="${st}; font-family: inherit; cursor: pointer; box-shadow: {{ m.ring }}">{{ m.text }}</button>`:`<div style="${st}">{{ m.text }}</div>`};
return `<div style="flex: 1; min-height: 0; overflow-y: auto; display: flex; flex-direction: column-reverse"><div style="flex: none; display: flex; flex-direction: column; gap: 4px; padding: 14px 16px">
<sc-for list="{{ msgs }}" as="m" hint-placeholder-count="5">
<sc-if value="{{ m.day }}" hint-placeholder-val="{{ false }}"><div style="align-self: center; padding: 6px 0 4px; font-size: 13px; color: ${C.ter}">{{ m.day }}</div></sc-if>
<sc-if value="{{ m.them }}" hint-placeholder-val="{{ true }}"><div style="display: flex; gap: 8px; align-items: flex-end; padding-right: 36px; margin-top: 4px">${group?`<span style="width: 34px; flex: none; padding-bottom: 2px">${avs(34)}</span>`:''}<div style="min-width: 0; display: flex; flex-direction: column; align-items: flex-start; gap: 3px">${group?`<sc-if value="{{ m.head }}" hint-placeholder-val="{{ true }}"><span style="padding-left: 2px; font-size: 13px; color: ${C.sec}"><b style="font-weight: 600; color: ${C.text}">{{ m.who }}</b> {{ m.role }}</span></sc-if>`:''}
<sc-if value="{{ m.trainer }}" hint-placeholder-val="{{ false }}">${bub(C.hill,'16px 16px 16px 8px')}</sc-if><sc-if value="{{ m.client }}" hint-placeholder-val="{{ true }}">${bub(C.input,'16px 16px 16px 8px')}</sc-if></div></div></sc-if>
<sc-if value="{{ m.me }}" hint-placeholder-val="{{ false }}"><div style="align-self: flex-end; max-width: 290px; margin-top: 4px; display: flex; flex-direction: column; align-items: flex-end; gap: 3px">${bub('#2C4A46','16px 16px 8px 16px',1)}<sc-if value="{{ m.at }}" hint-placeholder-val="{{ false }}"><span style="font-size: 13px; color: ${C.ter}">{{ m.at }}</span></sc-if></div></sc-if>
</sc-for></div></div>`};
// me = who holds the phone; the message rows are data so that Send works
const logic=(me,msgs,extra='',vals='')=>`state = { draft: '', open: ${extra.includes('sel')?'5':'null'}, pinned: false, removed: [], muted: false, sent: [] };
type = (e) => this.setState({ draft: e.target.value });
send = (e) => {
  e.preventDefault();
  const text = this.state.draft.trim();
  if (!text) return;
  this.setState((s) => ({ draft: '', sent: [...s.sent, { who: '${me}', text, at: 'Sent' }] }));
};
renderVals() {
  const s = this.state;
  const all = [
${msgs.map(m=>'    '+JSON.stringify(m)).join(',\n')}
  ].concat(s.sent).map((m, id) => ({ ...m, id })).filter((m) => !s.removed.includes(m.id));
  const msgs = all.map((m, i) => ({
    ...m, me: m.who === '${me}', them: m.who !== '${me}', head: !all[i - 1] || all[i - 1].who !== m.who || !!m.day,
    role: m.who === 'Dana' ? 'Trainer' : '', trainer: m.who !== '${me}' && m.who === 'Dana', client: m.who !== '${me}' && m.who !== 'Dana',
    ['is' + m.who]: true, label: m.who + ': ' + m.text + '. Message options',
    ring: s.open === m.id ? '0 0 0 2px #8FC4BC' : 'none', pick: () => this.setState({ open: m.id }),
  }));
  ${extra}
  return { msgs, draft: s.draft, type: this.type, send: this.send${vals} };
}`;
const G=[{day:'Yesterday',who:'Dana',text:'Tomorrow is a rest day. A slow walk is plenty.'},{who:'Nia',text:'Good. Summit rests up, then we pass Ridge.'},{day:'Today',who:'Dana',text:'Morning, everyone. Who’s in for Saturday?'},{who:'Maya',text:'I’ll be there! First one since the holidays.'},{who:'Priya',text:'In. Can I bring a friend?'},{who:'Theo',text:'Is Saturday still on if it rains?'}];
const pinbar=`<div style="flex: none; display: flex; align-items: center; gap: 10px; padding: 10px 24px; background: ${C.sky}; border-top: 1px solid ${C.line}; color: ${C.tan}">${ic(I.pin,18)}<span style="color: ${C.text}; font-size: 15px; line-height: 1.35">`;
page('GroupChat','Group chat',`${head('Main.dc.html',grp(),'Strong Mornings','Dana and 6 people')}
${pinbar}Saturday, 8:00 AM, Riverside Park</span></div>
${list(1)}
${composer('Message the group')}`,logic('Maya',[...G,{who:'Dana',text:'Yes, rain or shine. We’ll move under the pavilion.'},{who:'Dana',text:'And Priya, friends are always welcome.'}]));
// ---- client private ----
page('PrivateChat','Private chat with Dana',`${head('Main.dc.html',av('Dana',44),'Dana','Your trainer')}
<div style="flex: none; display: flex; align-items: center; gap: 10px; padding: 10px 24px; background: ${C.sky}; border-top: 1px solid ${C.line}; color: ${C.lt}">${ic(I.lock,18)}<span style="font-size: 15px; color: ${C.sec}">Only you and Dana see this chat.</span></div>
${list(0)}
${composer('Message Dana')}`,logic('Maya',[{day:'Yesterday',who:'Maya',text:'My knee felt tight on the lunges today.'},{who:'Dana',text:'Thanks for telling me. Skip lunges this week and do step-ups on a low stair instead.'},{who:'Dana',text:'If it swells or hurts going downstairs, see a doctor before Saturday.'},{who:'Maya',text:'Okay, will do.'},{day:'Today',who:'Maya',text:'Step-ups felt fine this morning.'},{who:'Dana',text:'Great, keep it that way.'},{who:'Dana',text:'We’ll look at your lunge together on Saturday.'}]));
// ---- join ----
const see=(t,d)=>`<div style="padding: 13px 0; border-bottom: 1px solid ${C.line}; display: flex; flex-direction: column; gap: 2px"><span style="font-size: 17px; font-weight: 600">${t}</span><span style="color: ${C.sec}; text-wrap: pretty">${d}</span></div>`;
page('Join','Join a trainer group',`<div style="flex: none; position: relative; height: 206px"><svg aria-hidden="true" width="390" height="262" viewBox="0 0 390 262" style="position: absolute; left: 0; bottom: 0"><path d="M0 176C55 169 117 178 187 176C265 172 312 138 390 144L390 262L0 262Z" fill="${C.hill}"></path><path d="M0 232C109 222 261 240 390 230L390 262L0 262Z" fill="${C.ground}"></path></svg><div style="position: absolute; left: 0; right: 0; bottom: 24px; display: flex; justify-content: center; align-items: flex-end; gap: 10px">${['Luis','Theo'].map(n=>cairn(DAYS[n],P[n][0],P[n][1],.62,n+"'s stones this week")).join('')}${cairn('llllll',P.Dana[0],P.Dana[1],.92,"Dana's stones this week")}${['Nia','Priya'].map(n=>cairn(DAYS[n],P[n][0],P[n][1],.62,n+"'s stones this week")).join('')}</div></div>
<div style="flex: 1; min-height: 0; background: ${C.ground}; padding: 4px 24px 30px; display: flex; flex-direction: column">
${h1('Join Strong Mornings')}
<p style="margin: 8px 0 6px; color: ${C.sec}; text-wrap: pretty">Dana, a trainer, runs this group. They can remove messages and people.</p>
${see('Everyone in the group sees','Your name, stones and group messages, and your workout count in challenges you join.')}
${see('Only Dana sees','What you write in your private chat.')}
${see('Nobody here sees','Your food, weight, steps, cravings, promise or chats with Charles.')}
<p style="margin: 12px 0 0; color: ${C.sec}; text-wrap: pretty">Steady doesn’t check trainers’ qualifications.</p>
<div style="margin-top: auto; display: flex; flex-direction: column; gap: 4px"><div style="padding-bottom: 8px; display: flex; flex-direction: column; align-items: center"><span style="font-size: 20px; font-weight: 600; letter-spacing: -0.3px">$40 a month, set by Dana</span><span style="color: ${C.sec}">First week free. Cancel anytime.</span></div><a href="Main.dc.html" style="height: 52px; display: grid; place-items: center; border-radius: 32px; background: ${C.teal}; color: #060807; font-size: 17px; font-weight: 600; text-decoration: none">Agree and start free week</a><button type="button" style="height: 44px; border: 0; background: none; color: ${C.sec}; font-size: 15px; font-weight: 600">Not now</button></div>
</div>`,'',C.sky);
// ---- trainer home ----
page('TrainerHome','Trainer home',`${top('Groups',`<a href="TrainerControls.dc.html" aria-label="Group controls" style="width: 44px; height: 44px; display: grid; place-items: center; border-radius: 32px; background: rgba(255,255,255,0.06); color: ${C.text}">${ic(I.sliders)}</a>`)}
<div style="flex: none; display: flex; align-items: center; gap: 4px; padding: 12px 20px 0">${chip('Strong Mornings',1)}${chip('Evening Crew')}${ib('plus','Start another group')}</div>
${shelf(['Theo','Priya','Luis','Ren','Nia','Maya'])}
<div style="flex: 1; min-height: 0; overflow-y: auto; background: ${C.ground}; padding: 0 24px 16px; display: flex; flex-direction: column">
${row('TrainerGroupChat.dc.html',grp(),'Group chat','Theo: Is Saturday still on if it rains?','9:12 AM',1)}
${row('TrainerChallenge.dc.html',race,'January climb','Ridge leads Summit, 11 to 10','Day 6',0,'Challenge',1)}
<div style="padding-top: 14px">${h2('Waiting for your reply')}</div>
${row('TrainerPrivateChat.dc.html',av('Maya',42),'Maya','Step-ups felt fine this morning.','8:31 AM',1)}
${row('TrainerPrivateChat.dc.html',av('Luis',42),'Luis','Can I swap Saturday for Sunday?','7:58 AM',1,'',1)}
<div style="padding-top: 14px">${h2('Private chats')}</div>
${row('TrainerPrivateChat.dc.html',av('Nia',42),'Nia','You: See you Saturday.','Yesterday')}
${row('TrainerPrivateChat.dc.html',av('Priya',42),'Priya','Thanks, that helped a lot.','Monday')}
${row('TrainerPrivateChat.dc.html',av('Theo',42),'Theo','You: Any time.','Sunday')}
${row('TrainerPrivateChat.dc.html',av('Ren',42),'Ren','Say hello','','','',1)}
</div>
${tabs}`,'',C.sky);
// ---- trainer group chat + sheet ----
const act=(i,t,d,fn,c=C.text)=>`<button type="button" onClick="{{ ${fn} }}" style="display: flex; align-items: center; gap: 14px; width: 100%; min-height: 56px; padding: 6px 0; border: 0; background: none; color: ${c}; text-align: left; cursor: pointer">${ic(I[i],22)}<span style="display: flex; flex-direction: column"><span style="font-size: 17px; font-weight: 600; line-height: 1.3">${t}</span>${d?`<span style="font-size: 13px; color: ${C.sec}">${d}</span>`:''}</span></button>`;
page('TrainerGroupChat','Trainer moderating the group chat',`${head('TrainerHome.dc.html',grp(),'Strong Mornings','You run this group',`<a href="TrainerControls.dc.html" aria-label="Group controls" style="width: 44px; height: 44px; flex: none; display: grid; place-items: center; border-radius: 32px; background: rgba(255,255,255,0.06); color: ${C.text}">${ic(I.sliders)}</a>`)}
${pinbar}{{ pinText }}</span></div>
${list(1,1)}
<sc-if value="{{ closed }}" hint-placeholder-val="{{ false }}">${composer('Message the group')}</sc-if>
<sc-if value="{{ sheet }}" hint-placeholder-val="{{ true }}"><section aria-label="Message options" style="flex: none; padding: 18px 24px 30px; display: flex; flex-direction: column; border-radius: 32px 32px 0 0; background: #141817; box-shadow: 0 -12px 32px rgba(0,0,0,0.45)">
<div style="display: flex; align-items: center; justify-content: space-between; gap: 12px"><h2 style="margin: 0; font-size: 20px; font-weight: 600; letter-spacing: -0.3px">{{ who }}’s message</h2><button type="button" onClick="{{ close }}" style="min-height: 44px; padding: 0 4px; border: 0; background: none; color: ${C.lt}; font-size: 15px; font-weight: 600; cursor: pointer">Done</button></div>
${act('pin','Pin for everyone','Replaces the pinned message','pin')}
<a href="TrainerPrivateChat.dc.html" style="display: flex; align-items: center; gap: 14px; min-height: 56px; color: ${C.text}; text-decoration: none; font-size: 17px; font-weight: 600">${ic(I.reply,22)}Reply in private</a>
${act('mute','{{ muteTitle }}','{{ muteSub }}','mute')}
${act('trash','Remove message','Goes away for the whole group','remove',C.del)}
</section></sc-if>`,logic('Dana',G,`const sel = all.find((m) => m.id === s.open);
  const pinned = all.find((m) => m.id === s.pinned);`,`,
    sheet: !!sel, closed: !sel, who: sel ? sel.who : '', close: () => this.setState({ open: null }),
    pinText: pinned ? pinned.who + ': ' + pinned.text : 'Saturday, 8:00 AM, Riverside Park',
    pin: () => this.setState({ pinned: s.open, open: null }),
    remove: () => this.setState({ removed: [...s.removed, s.open], open: null }),
    mute: () => this.setState({ muted: sel && s.muted === sel.who ? false : sel.who }),
    muteTitle: sel && s.muted === sel.who ? 'Unmute ' + sel.who : 'Mute for a day',
    muteSub: sel && s.muted === sel.who ? 'Muted in the group chat until tomorrow' : 'They can read, and still message you'`));
// ---- trainer private ----
page('TrainerPrivateChat','Trainer’s private chat with Maya',`${head('TrainerHome.dc.html',av('Maya',44),'Maya','Private, only you two')}
<div style="flex: none; position: relative; height: 126px; background: ${C.sky}"><svg aria-hidden="true" width="390" height="126" viewBox="0 0 390 126" style="position: absolute; left: 0; top: 0"><path d="M0 62C55 55 117 64 187 62C265 58 312 30 390 36L390 126L0 126Z" fill="${C.hill}"></path><path d="M0 116C109 108 261 122 390 114L390 126L0 126Z" fill="${C.ground}"></path></svg><div style="position: absolute; left: 28px; right: 24px; bottom: 8px; display: flex; align-items: flex-end; gap: 20px">${cairn(DAYS.Maya,P.Maya[0],P.Maya[1],.58,"Maya's stones this week")}<div style="padding-bottom: 14px; display: flex; flex-direction: column"><span style="font-size: 17px; font-weight: 600">Maya’s week so far</span><span style="color: ${C.sec}">You see stones, never Health data.</span></div></div></div>
${list(0)}
${composer('Message Maya')}`,logic('Dana',[{day:'Yesterday',who:'Maya',text:'My knee felt tight on the lunges today.'},{who:'Dana',text:'Thanks for telling me. Skip lunges this week and do step-ups on a low stair instead.'},{who:'Dana',text:'If it swells or hurts going downstairs, see a doctor before Saturday.'},{who:'Maya',text:'Okay, will do.'},{day:'Today',who:'Maya',text:'Step-ups felt fine this morning.'}]));
// ---- controls ----
const sw=(k,t,d)=>`<button type="button" role="switch" aria-checked="{{ ${k}On }}" onClick="{{ ${k}Flip }}" style="display: flex; align-items: center; gap: 16px; width: 100%; min-height: 62px; padding: 8px 0; border: 0; border-bottom: 1px solid ${C.line}; background: none; color: ${C.text}; text-align: left; cursor: pointer"><span style="flex: 1; display: flex; flex-direction: column"><span style="font-size: 17px; font-weight: 600; line-height: 1.3">${t}</span><span style="font-size: 15px; line-height: 1.35; color: ${C.sec}">${d}</span></span><span style="width: 52px; height: 32px; flex: none; box-sizing: border-box; padding: 3px; display: flex; border-radius: 16px; background: {{ ${k}Bg }}; justify-content: {{ ${k}Side }}"><span style="width: 26px; height: 26px; border-radius: 16px; background: {{ ${k}Knob }}"></span></span></button>`;
const seg=(k,t)=>`<button type="button" aria-pressed="{{ ${k}Sel }}" onClick="{{ ${k}Pick }}" style="flex: 1; height: 44px; border: 0; border-radius: 16px; background: {{ ${k}Bg }}; color: {{ ${k}Ink }}; font-size: 15px; font-weight: 600; cursor: pointer">${t}</button>`;
const lk=(t,c=C.lt,x='')=>`<button type="button" ${x} style="min-height: 44px; padding: 0 2px; border: 0; background: none; color: ${c}; font-size: 15px; font-weight: 600; cursor: pointer">${t}</button>`;
page('TrainerControls','Trainer’s group controls',`<header style="flex: none; display: flex; align-items: center; gap: 4px; padding: 52px 24px 10px 8px; background: ${C.sky}">${ia('back','Back','TrainerHome.dc.html')}<div style="flex: 1"><h1 style="margin: 0; font-size: 20px; line-height: 1.25; font-weight: 600; letter-spacing: -0.3px">Strong Mornings</h1></div>${lk('Invite people')}</header>
<div style="flex: 1; min-height: 0; overflow-y: auto; padding: 18px 24px 30px; display: flex; flex-direction: column">
<div style="display: flex; flex-direction: column; gap: 10px; padding-bottom: 12px"><a href="TrainerPricing.dc.html" style="display: flex; align-items: center; gap: 10px; min-height: 52px; margin: -10px 0 8px; border-bottom: 1px solid ${C.line}; color: ${C.text}; text-decoration: none"><span style="flex: 1; font-size: 17px; font-weight: 600">Price</span><span style="color: ${C.sec}">$40 a month</span><span style="color: ${C.ter}">${ic(I.chev,18)}</span></a>${h2('Who can write in the group chat')}<div style="display: flex; gap: 4px; padding: 4px; border-radius: 16px; background: ${C.input}">${seg('every','Everyone')}${seg('only','Only me')}</div></div>
${sw('priv','Private chats','People can message you one to one')}
${sw('stones','Share stones','The group sees each other’s week')}
${sw('quiet','Quiet hours','Silent from 9 PM to 6 AM')}
${sw('appr','Approve new people','You say yes before anyone joins')}
<div style="padding: 20px 0 4px">${h2('People')}</div>
<sc-if value="{{ asking }}" hint-placeholder-val="{{ true }}"><div style="display: flex; align-items: center; gap: 12px; min-height: 60px; border-bottom: 1px solid ${C.line}"><svg aria-hidden="true" width="42" height="30" viewBox="0 0 42 30" style="flex: none"><path d="M4 21L2 13 9 5 20 2 33 4 40 13 38 23 28 28 11 27Z" fill="none" stroke="${C.ter}" stroke-width="1.5" stroke-dasharray="4 3"></path></svg><span style="flex: 1; display: flex; flex-direction: column"><span style="font-size: 17px; font-weight: 600; line-height: 1.3">Jo</span><span style="color: ${C.sec}">Wants to join</span></span>${lk('Not now',C.sec,'onClick="{{ decline }}"')}<button type="button" onClick="{{ approve }}" style="height: 44px; padding: 0 18px; border: 0; border-radius: 32px; background: ${C.teal}; color: #060807; font-size: 15px; font-weight: 600; cursor: pointer">Let in</button></div></sc-if>
<sc-if value="{{ joined }}" hint-placeholder-val="{{ false }}"><div style="display: flex; align-items: center; gap: 12px; min-height: 60px; border-bottom: 1px solid ${C.line}"><svg aria-hidden="true" width="42" height="30" viewBox="0 0 42 30" style="flex: none">${boulder(4411,0,0,42,30,'#659C9E')}<text x="21" y="20.500" text-anchor="middle" font-size="16" font-weight="700" fill="#07100E">J</text></svg><span style="flex: 1; font-size: 17px; font-weight: 600">Jo</span>${lk('Mute')}</div></sc-if>
${['Theo','Priya','Luis','Ren','Nia','Maya'].map(n=>`<div style="display: flex; align-items: center; gap: 12px; min-height: 52px; border-bottom: 1px solid ${C.line}">${av(n,42)}<span style="flex: 1; font-size: 17px; font-weight: 600">${n}</span>${lk('Mute')}<span style="width: 12px"></span>${lk('Remove',C.del)}</div>`).join('')}
</div>`,`state = { only: false, priv: true, stones: true, quiet: true, appr: true, jo: 'asking' };
renderVals() {
  const s = this.state, out = { asking: s.jo === 'asking', joined: s.jo === 'in', approve: () => this.setState({ jo: 'in' }), decline: () => this.setState({ jo: 'no' }) };
  for (const k of ['priv', 'stones', 'quiet', 'appr']) {
    out[k + 'On'] = s[k]; out[k + 'Bg'] = s[k] ? '#6DA8A0' : '#2A3130'; out[k + 'Side'] = s[k] ? 'flex-end' : 'flex-start';
    out[k + 'Knob'] = s[k] ? '#060807' : '#A9B2B0'; out[k + 'Flip'] = () => this.setState({ [k]: !s[k] });
  }
  for (const [k, on] of [['every', !s.only], ['only', s.only]]) {
    out[k + 'Sel'] = on; out[k + 'Bg'] = on ? '#6DA8A0' : 'transparent'; out[k + 'Ink'] = on ? '#060807' : '#A9B2B0';
    out[k + 'Pick'] = () => this.setState({ only: k === 'only' });
  }
  return out;
}`);
// ---- challenge: a stone a workout, in the color of who did it ----
const CC={...Object.fromEntries(Object.entries(P).map(([k,v])=>[k,v[0]])),Maya:'#8B9494'};
function tower(seq,seed,extra){const W=150,H=322;let y=H-1;const out=[];let last='';seq.forEach((n,i)=>{const w=128-i*6.6,h=29-i*.5,dx=[0,4,-3,3,-4,2][i%6];const g=boulder(seed+i,W/2+dx-w/2,y-h,w,h+(i?2:0),CC[n]);if(extra&&i===seq.length-1)last=g;else out.push(g);y-=h});
 return `<svg aria-hidden="true" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}" style="display: block">${out.join('')}${extra?`<sc-if value="{{ done }}" hint-placeholder-val="{{ false }}"><g>${last}</g></sc-if>`:''}</svg>`}
const ridge=['Priya','Maya','Priya','Ren','Maya','Priya','Maya','Priya','Ren','Maya','Priya','Maya'],summit=['Theo','Luis','Nia','Theo','Nia','Theo','Luis','Nia','Theo','Luis'];
const seg2=(a,b,c='')=>`<div style="display: flex; gap: 4px; padding: 4px; border-radius: 16px; background: ${C.input}">${a}${b}${c}</div>`;
const person=(n,me)=>`<sc-if value="{{ p.is${n} }}" hint-placeholder-val="{{ false }}">${av(n,38,CC[n])}</sc-if>`;
const team=(t,k,who)=>`<div style="flex: 1; display: flex; flex-direction: column; align-items: center; text-align: center"><span style="font-size: 15px; font-weight: 600; color: ${C.sec}">${t}</span><span style="font-size: 44px; line-height: 1.05; font-weight: 700; letter-spacing: -1px; font-variant-numeric: tabular-nums">${k}</span><span style="font-size: 13px; color: ${C.sec}">${who}</span></div>`;
page('Challenge','January climb challenge',`${head('Main.dc.html','','January climb','Dana’s challenge, until January 31')}
<div style="flex: none; padding: 8px 24px 0">${seg2(seg('teams','Teams'),seg('solo','Everyone'))}</div>
<sc-if value="{{ teams }}" hint-placeholder-val="{{ true }}"><div style="flex: 1; min-height: 0; display: flex; flex-direction: column">
<div style="flex: 1; position: relative; min-height: 262px"><svg aria-hidden="true" width="390" height="200" viewBox="0 0 390 200" style="position: absolute; left: 0; bottom: 0"><path d="M0 92C55 85 117 94 187 92C265 88 312 54 390 60L390 200L0 200Z" fill="${C.hill}"></path><path d="M0 178C109 168 261 186 390 176L390 200L0 200Z" fill="${C.ground}"></path></svg><div style="position: absolute; left: 24px; right: 24px; bottom: 14px; display: flex; justify-content: space-around; align-items: flex-end">${tower(ridge,7100,1)}${tower(summit,7300)}</div></div>
<div style="flex: none; background: ${C.ground}; padding: 2px 24px 0; display: flex">${team('Ridge','{{ ridge }}','Priya, You, Ren')}${team('Summit','10','Theo, Nia, Luis')}</div></div></sc-if>
<sc-if value="{{ solo }}" hint-placeholder-val="{{ false }}"><div style="flex: 1; min-height: 0; margin-top: 16px; background: ${C.ground}; padding: 0 24px; display: flex; flex-direction: column">
<sc-for list="{{ people }}" as="p" hint-placeholder-count="6"><div style="display: flex; align-items: center; gap: 12px; min-height: 62px; border-bottom: 1px solid ${C.line}"><span style="width: 16px; font-size: 17px; font-weight: 600; color: ${C.sec}">{{ p.place }}</span>${['Priya','Theo','Maya','Luis','Nia','Ren'].map(n=>person(n)).join('')}<span style="width: 52px; font-size: 17px; font-weight: 600">{{ p.name }}</span><span style="flex: 1; display: flex; gap: 4px"><sc-for list="{{ p.stones }}" as="s" hint-placeholder-count="4"><span style="width: 20px; height: 13px; border-radius: 8px; background: {{ p.color }}"></span></sc-for></span><span style="font-size: 20px; font-weight: 600; font-variant-numeric: tabular-nums">{{ p.n }}</span></div></sc-for></div></sc-if>
<div style="flex: none; background: ${C.ground}; padding: 18px 24px 30px; display: flex; flex-direction: column; gap: 8px"><p style="margin: 0; color: ${C.sec}; text-align: center; text-wrap: pretty">A stone for each workout, in the color of who did it. Five a week is the most that counts, so rest days are safe.</p>
<sc-if value="{{ todo }}" hint-placeholder-val="{{ true }}"><button type="button" onClick="{{ train }}" style="height: 52px; border: 0; border-radius: 32px; background: ${C.teal}; color: #060807; font-size: 17px; font-weight: 600; cursor: pointer">I trained today</button></sc-if>
<sc-if value="{{ done }}" hint-placeholder-val="{{ false }}"><div style="height: 52px; display: flex; align-items: center; justify-content: center; gap: 14px"><span style="font-size: 17px; font-weight: 600">Counted for Ridge</span><button type="button" onClick="{{ undo }}" style="height: 44px; padding: 0; border: 0; background: none; color: ${C.lt}; font-size: 15px; font-weight: 600; cursor: pointer">Undo</button></div></sc-if></div>`,`state = { view: 'teams', done: false };
renderVals() {
  const s = this.state;
  const list = [['Priya', 5, '${CC.Priya}'], ['Theo', 4, '${CC.Theo}'], ['Maya', s.done ? 5 : 4, '${CC.Maya}'], ['Luis', 3, '${CC.Luis}'], ['Nia', 3, '${CC.Nia}'], ['Ren', 2, '${CC.Ren}']].sort((a, b) => b[1] - a[1]);
  const people = list.map(([who, n, color]) => ({ ['is' + who]: true, name: who === 'Maya' ? 'You' : who, n, color, place: 1 + list.filter((x) => x[1] > n).length, stones: Array.from({ length: n }, (_, i) => i) }));
  const out = { people, done: s.done, todo: !s.done, ridge: s.done ? 12 : 11, teams: s.view === 'teams', solo: s.view === 'solo', train: () => this.setState({ done: true }), undo: () => this.setState({ done: false }) };
  for (const k of ['teams', 'solo']) { const on = s.view === k; out[k + 'Sel'] = on; out[k + 'Bg'] = on ? '#6DA8A0' : 'transparent'; out[k + 'Ink'] = on ? '#060807' : '#A9B2B0'; out[k + 'Pick'] = () => this.setState({ view: k }); }
  return out;
}`,C.sky);
const mini=(t,list)=>`<div style="flex: 1; display: flex; flex-direction: column; gap: 6px"><span style="font-size: 17px; font-weight: 600">${t}</span><sc-for list="{{ ${list} }}" as="p" hint-placeholder-count="3"><div style="display: flex; align-items: center; gap: 10px; height: 34px">${['Priya','Maya','Ren','Theo','Nia','Luis'].map(n=>`<sc-if value="{{ p.is${n} }}" hint-placeholder-val="{{ false }}">${av(n,34)}</sc-if>`).join('')}<span>{{ p.name }}</span></div></sc-for></div>`;
const st=(l,d,fn)=>`<button type="button" aria-label="${l}" onClick="{{ ${fn} }}" style="width: 44px; height: 44px; display: grid; place-items: center; padding: 0; border: 0; border-radius: 32px; background: rgba(255,255,255,0.06); color: ${C.text}; cursor: pointer">${ic(d,20)}</button>`;
page('TrainerChallenge','Trainer sets up a challenge',`<header style="flex: none; display: flex; align-items: center; gap: 4px; padding: 52px 24px 10px 8px; background: ${C.sky}">${ia('back','Back','TrainerHome.dc.html')}<h1 style="margin: 0; flex: 1; font-size: 20px; line-height: 1.25; font-weight: 600; letter-spacing: -0.3px">January climb</h1><span style="color: ${C.sec}">January 1 to 31</span></header>
<div style="flex: 1; min-height: 0; overflow-y: auto; padding: 18px 24px 12px; display: flex; flex-direction: column">
<div style="display: flex; flex-direction: column; gap: 10px">${h2('Who competes')}${seg2(seg('teams','Two teams'),seg('solo','Everyone'))}</div>
<div style="display: flex; flex-direction: column; gap: 10px; padding-top: 20px">${h2('What counts')}${seg2(seg('work','Workouts'),seg('sess','My sessions'),seg('mins','Minutes'))}<p style="margin: 0; color: ${C.sec}">{{ hint }}</p></div>
<div style="display: flex; align-items: center; gap: 8px; margin-top: 10px; padding: 10px 0; border-top: 1px solid ${C.line}; border-bottom: 1px solid ${C.line}"><span style="flex: 1; display: flex; flex-direction: column"><span style="font-size: 17px; font-weight: 600; line-height: 1.3">Most a week</span><span style="color: ${C.sec}">Keeps rest days safe</span></span>${st('Fewer','<path d="M5 12h14"></path>','less')}<span style="width: {{ capW }}; text-align: center; font-size: 20px; font-weight: 600; font-variant-numeric: tabular-nums">{{ cap }}</span>${st('More',I.plus,'more')}</div>
<div style="padding: 12px 0; border-bottom: 1px solid ${C.line}; display: flex; flex-direction: column"><span style="font-size: 17px; font-weight: 600; line-height: 1.3">People choose to join</span><span style="color: ${C.sec}">Everyone is asked before they’re entered.</span></div>
<sc-if value="{{ teams }}" hint-placeholder-val="{{ true }}"><div style="display: flex; flex-direction: column; gap: 6px; padding-top: 18px"><div style="display: flex; align-items: center; justify-content: space-between">${h2('Teams')}${lk('Shuffle',C.lt,'onClick="{{ shuffle }}"')}</div><div style="display: flex; gap: 20px">${mini('Ridge','a')}${mini('Summit','b')}</div></div></sc-if>
</div>
<div style="flex: none; padding: 12px 24px 30px; display: flex; flex-direction: column; gap: 12px"><p style="margin: 0; font-size: 13px; color: ${C.sec}; text-align: center">Weight, calories and check-ins never count.</p><a href="TrainerHome.dc.html" style="height: 52px; display: grid; place-items: center; border-radius: 32px; background: ${C.teal}; color: #060807; font-size: 17px; font-weight: 600; text-decoration: none">Save challenge</a></div>`,`state = { who: 'teams', what: 'work', caps: { work: 5, sess: 3, mins: 200 }, order: ['Priya', 'Maya', 'Ren', 'Theo', 'Nia', 'Luis'] };
renderVals() {
  const s = this.state, w = s.what, step = w === 'mins' ? 20 : 1, row = (n) => ({ ['is' + n]: true, name: n });
  const setCap = (v) => this.setState({ caps: { ...s.caps, [w]: Math.max(step, Math.min(w === 'mins' ? 400 : 6, v)) } });
  const out = { teams: s.who === 'teams', a: s.order.slice(0, 3).map(row), b: s.order.slice(3).map(row), cap: s.caps[w] + (w === 'mins' ? ' min' : ''), capW: w === 'mins' ? '76px' : '36px',
    hint: { work: 'One a day, tapped by the person.', sess: 'You mark who came to each session.', mins: 'Minutes people enter for their own workouts.' }[w],
    less: () => setCap(s.caps[w] - step), more: () => setCap(s.caps[w] + step),
    shuffle: () => { const o = [...s.order]; for (let i = o.length - 1; i > 0; i--) { const j = Math.floor(Math.random() * (i + 1)); [o[i], o[j]] = [o[j], o[i]]; } this.setState({ order: o }); } };
  const seg = (k, on, pick) => { out[k + 'Sel'] = on; out[k + 'Bg'] = on ? '#6DA8A0' : 'transparent'; out[k + 'Ink'] = on ? '#060807' : '#A9B2B0'; out[k + 'Pick'] = () => this.setState(pick); };
  for (const k of ['teams', 'solo']) seg(k, s.who === k, { who: k });
  for (const k of ['work', 'sess', 'mins']) seg(k, w === k, { what: k });
  return out;
}`);
// ---- pricing ----
const big=(l,d,fn)=>`<button type="button" aria-label="${l}" onClick="{{ ${fn} }}" style="width: 56px; height: 56px; flex: none; display: grid; place-items: center; padding: 0; border: 0; border-radius: 32px; background: rgba(255,255,255,0.08); color: ${C.text}; cursor: pointer">${ic(d,24)}</button>`;
page('TrainerPricing','Trainer sets their price',`<header style="flex: none; display: flex; align-items: center; gap: 4px; padding: 52px 24px 10px 8px">${ia('back','Back','TrainerControls.dc.html')}<h1 style="margin: 0; flex: 1; font-size: 20px; line-height: 1.25; font-weight: 600; letter-spacing: -0.3px">Your price</h1><span style="color: ${C.sec}">Strong Mornings</span></header>
<div style="flex: none; padding: 8px 24px 0">${seg2(seg('paid','Monthly'),seg('free','Free'))}</div>
<div style="flex: none; position: relative; height: 176px"><svg aria-hidden="true" width="390" height="176" viewBox="0 0 390 176" style="position: absolute; left: 0; bottom: 0"><path d="M0 84C55 77 117 86 187 84C265 80 312 46 390 52L390 176L0 176Z" fill="${C.hill}"></path><path d="M0 164C109 154 261 172 390 162L390 176L0 176Z" fill="${C.ground}"></path></svg><div style="position: absolute; left: 24px; right: 24px; top: 30px; display: flex; align-items: center; justify-content: space-between"><sc-if value="{{ paid }}" hint-placeholder-val="{{ true }}">${big('Lower price','<path d="M5 12h14"></path>','less')}</sc-if><div style="flex: 1; display: flex; flex-direction: column; align-items: center"><span aria-live="polite" style="font-size: 68px; line-height: 1.05; font-weight: 700; letter-spacing: -2px; font-variant-numeric: tabular-nums">{{ amount }}</span><span style="font-size: 17px; color: ${C.sec}">{{ unit }}</span></div><sc-if value="{{ paid }}" hint-placeholder-val="{{ true }}">${big('Raise price',I.plus,'more')}</sc-if></div></div>
<div style="flex: 1; min-height: 0; overflow-y: auto; background: ${C.ground}; padding: 0 24px 12px; display: flex; flex-direction: column">
<sc-if value="{{ paid }}" hint-placeholder-val="{{ true }}"><div style="display: flex; flex-direction: column">
${sw('trial','First week free','New people can try before they pay')}
<div style="display: flex; align-items: center; gap: 12px; padding: 12px 0"><span style="flex: 1; display: flex; flex-direction: column"><span style="font-size: 17px; font-weight: 600; line-height: 1.3">{{ count }}</span><span style="color: ${C.sec}">Before fees</span></span><span style="font-size: 20px; font-weight: 600; font-variant-numeric: tabular-nums">{{ total }}</span></div>
<div style="padding: 12px 0 2px; display: flex; flex-direction: column; gap: 2px">${h2('Who pays')}<span style="color: ${C.sec}">Tap a person to let them in free.</span></div>
<sc-for list="{{ people }}" as="p" hint-placeholder-count="6"><button type="button" aria-pressed="{{ p.pays }}" onClick="{{ p.flip }}" style="display: flex; align-items: center; gap: 12px; width: 100%; min-height: 48px; padding: 0; border: 0; border-bottom: 1px solid ${C.line}; background: none; color: ${C.text}; text-align: left; cursor: pointer">${['Theo','Priya','Luis','Ren','Nia','Maya'].map(n=>`<sc-if value="{{ p.is${n} }}" hint-placeholder-val="{{ false }}">${av(n,38)}</sc-if>`).join('')}<span style="flex: 1; font-size: 17px; font-weight: 600">{{ p.name }}</span><span style="font-size: 15px; color: {{ p.ink }}">{{ p.price }}</span></button></sc-for></div></sc-if>
<sc-if value="{{ free }}" hint-placeholder-val="{{ false }}"><p style="margin: 20px 0 0; color: ${C.sec}; text-align: center; text-wrap: pretty">Nobody pays to be in this group. You can set a price later, and it only applies to people who join after that.</p></sc-if>
</div>
<div style="flex: none; background: ${C.ground}; padding: 12px 24px 30px; display: flex; flex-direction: column; gap: 12px"><p style="margin: 0; font-size: 13px; color: ${C.sec}; text-align: center">A new price only applies to new people.</p><a href="TrainerControls.dc.html" style="height: 52px; display: grid; place-items: center; border-radius: 32px; background: ${C.teal}; color: #060807; font-size: 17px; font-weight: 600; text-decoration: none">Save price</a></div>`,`state = { mode: 'paid', price: 40, trial: true, guests: ['Ren'] };
renderVals() {
  const s = this.state, paid = s.mode === 'paid', names = ['Theo', 'Priya', 'Luis', 'Ren', 'Nia', 'Maya'], n = names.length - s.guests.length, now = 40;
  const out = { paid, free: !paid, amount: paid ? '$' + s.price : 'Free', unit: paid ? 'a month, per person' : 'for everyone',
    less: () => this.setState({ price: Math.max(5, s.price - 5) }), more: () => this.setState({ price: Math.min(500, s.price + 5) }),
    count: n === 1 ? '1 person pays now' : n + ' people pay now', total: '$' + n * now + ' a month',
    people: names.map((name) => { const pays = !s.guests.includes(name); return { ['is' + name]: true, name, pays, price: pays ? '$' + now : 'Free', ink: pays ? '#A9B2B0' : '#8FC4BC', flip: () => this.setState({ guests: pays ? [...s.guests, name] : s.guests.filter((g) => g !== name) }) }; }),
    trialOn: s.trial, trialBg: s.trial ? '#6DA8A0' : '#2A3130', trialSide: s.trial ? 'flex-end' : 'flex-start', trialKnob: s.trial ? '#060807' : '#A9B2B0', trialFlip: () => this.setState({ trial: !s.trial }) };
  for (const k of ['paid', 'free']) { const on = s.mode === k; out[k + 'Sel'] = on; out[k + 'Bg'] = on ? '#6DA8A0' : 'transparent'; out[k + 'Ink'] = on ? '#060807' : '#A9B2B0'; out[k + 'Pick'] = () => this.setState({ mode: k }); }
  return out;
}`,C.sky);
// ---- index ----
const r1=[['Join','Join'],['Main','Your trainer group'],['GroupChat','Group chat'],['PrivateChat','Private chat'],['Challenge','Challenge']],r2=[['TrainerHome','Trainer home'],['TrainerGroupChat','Group chat, tap a message'],['TrainerPrivateChat','Private chat with a client'],['TrainerChallenge','Challenge setup'],['TrainerControls','Group controls'],['TrainerPricing','Set your price']];
const boards={};const Y2=1330;
[[r1,0],[r2,Y2]].forEach(([r,y])=>r.forEach(([k,t],i)=>boards[k+'.dc.html']={x:i*470,y,w:390,h:844,title:t,is_interactive:true,radius:32}));
fs.writeFileSync(OUT+'canvas.json',JSON.stringify({v:3,createdOnFiles:{v:1,at:new Date().toISOString()},title:'Steady trainer groups',launch:{view:'canvas'},pages:[],boards,order:['Main.dc.html',...Object.keys(boards).filter(k=>k!=='Main.dc.html')],notes:{client:{x:0,y:-260,text:'What a client sees',kind:'title1',maxW:2270},trainer:{x:0,y:Y2-260,text:'What the trainer sees',kind:'title1',maxW:2270}},designSystems:[]},null,1));
