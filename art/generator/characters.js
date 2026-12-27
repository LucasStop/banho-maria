// As pessoas: mesmo esqueleto, mesmas animações; muda a silhueta.
// Os blocos têm sufixo _mesh porque a Godot exige nomes únicos e o nome limpo é do pivô.
const rig = () => { const root=group('root',[0,0,0]), body=group('body',[0,7,0],root), head=group('head',[0,16,0],body), arm_l=group('arm_l',[-5.5,15,0],body), arm_r=group('arm_r',[5.5,15,0],body), leg_l=group('leg_l',[-2.6,7,0],root), leg_r=group('leg_r',[2.6,7,0],root); group('hold',[0,12,-8],body); return {root,body,head,arm_l,arm_r,leg_l,leg_r}; };
const legs = (R,p) => [cube(R.leg_l,'leg_l_mesh',[-4.6,0,-2],[4,7,4],p), cube(R.leg_r,'leg_r_mesh',[.6,0,-2],[4,7,4],p)];
const arms = (R,p) => [cube(R.arm_l,'arm_l_mesh',[-8.5,7,-2],[3,9,4],p), cube(R.arm_r,'arm_r_mesh',[5.5,7,-2],[3,9,4],p)];
const torso = (R,p) => cube(R.body,'torso',[-5,7,-3],[10,9,6],p);
const headCube = (R,p) => cube(R.head,'head_mesh',[-5.5,16,-5],[11,12,10],p);
const face = (hair,skinTone) => (f,x,y,w,h)=>{ if(f==='south'||f==='up')return mul(hair,1+(x%3===1?.14:0)); if(f==='east'||f==='west'){ const back=f==='east'?x>w-4:x<3; return back||y<4?hair:skinTone; }
  if(f==='down')return mul(skinTone,.7); if(y<4||((x===0||x===w-1)&&y<9))return hair; if((x===2||x===3||x===w-4||x===w-3)&&y>=5&&y<=7)return P.tinta; if(y===8&&(x===1||x===w-2))return P.bochecha; if(y===10&&x>=5&&x<=6)return mul(skinTone,.65); return skinTone; };
const sleeve = (cloth,cuff,hand) => (f,x,y,w,h)=> y>=h-2||f==='down'?hand:y===h-3?cuff:shade(cloth)(f,x,y,w,h);

// Animações. Braço: X positivo leva para a frente; Z negativo abre o esquerdo para fora
// e Z positivo abre o direito. Nada move o root: quem anda é o jogo.
function animations(R){
  const an=(name,len,loop,keys)=>{ const a=new Animation({name,length:len,loop:loop?'loop':'once',snapping:24}).add(false);
    for(const k in keys){ const [g,ch]=k.split('.'); for(const [t,x,y,z] of keys[k]) a.getBoneAnimator(R[g]).addKeyframe({channel:ch,time:t,interpolation:'linear',data_points:[{x,y,z}]}); } };
  const sw=(A,L)=>[[0,A,0,0],[L/4,0,0,0],[L/2,-A,0,0],[L*.75,0,0,0],[L,A,0,0]]; const bob=(b,L)=>[[0,0,0,0],[L/4,0,b,0],[L/2,0,0,0],[L*.75,0,b,0],[L,0,0,0]];
  const hold=(L,x,y,z)=>[[0,x,y,z],[L,x,y,z]]; const UP=[80,0,0];
  const breath={'body.position':[[0,0,0,0],[.8,0,-.5,0],[1.6,0,0,0]],'head.rotation':[[0,0,0,0],[.8,2,0,0],[1.6,0,0,0]]};
  an('idle',1.6,true,{...breath,'arm_l.rotation':[[0,0,0,3],[.8,0,0,6],[1.6,0,0,3]],'arm_r.rotation':[[0,0,0,-3],[.8,0,0,-6],[1.6,0,0,-3]]});
  an('walk',.6,true,{'leg_l.rotation':sw(38,.6),'leg_r.rotation':sw(-38,.6),'arm_l.rotation':sw(-32,.6),'arm_r.rotation':sw(32,.6),'body.position':bob(1.2,.6),'body.rotation':[[0,-5,4,0],[.3,-5,-4,0],[.6,-5,4,0]]});
  an('hold',1.6,true,{...breath,'arm_l.rotation':hold(1.6,...UP),'arm_r.rotation':hold(1.6,...UP)});
  an('carry',.7,true,{'leg_l.rotation':sw(26,.7),'leg_r.rotation':sw(-26,.7),'arm_l.rotation':hold(.7,...UP),'arm_r.rotation':hold(.7,...UP),'body.position':bob(.8,.7),'body.rotation':[[0,6,0,2],[.35,6,0,-2],[.7,6,0,2]]});
  // Torneira, sais e esfregão: as duas mãos trabalham à frente.
  an('use',.6,true,{'body.rotation':hold(.6,-16,0,0),'head.rotation':hold(.6,8,0,0),'arm_l.rotation':[[0,75,0,10],[.3,50,0,-6],[.6,75,0,10]],'arm_r.rotation':[[0,50,0,6],[.3,75,0,-10],[.6,50,0,6]]});
  an('sit',1.6,true,{...breath,'leg_l.rotation':hold(1.6,88,0,0),'leg_r.rotation':hold(1.6,88,0,0),'arm_l.rotation':hold(1.6,40,0,0),'arm_r.rotation':hold(1.6,40,0,0)});
  // Braço erguido ou aberto atravessaria a cabeça: o ombro sai para fora e para baixo.
  const wide=L=>({'arm_l.position':hold(L,-1.8,-1.7,0),'arm_r.position':hold(L,1.8,-1.7,0)});
  an('bathe',2,true,{...wide(2),'body.position':[[0,0,0,0],[1,0,-.6,0],[2,0,0,0]],'head.rotation':[[0,-8,0,3],[1,-8,0,-3],[2,-8,0,3]],'arm_l.rotation':hold(2,0,0,-78),'arm_r.rotation':hold(2,0,0,78),'leg_l.rotation':hold(2,85,0,0),'leg_r.rotation':hold(2,85,0,0)});
  an('angry',.5,true,{'leg_l.rotation':sw(48,.5),'leg_r.rotation':sw(-48,.5),'body.rotation':hold(.5,-12,0,0),'arm_l.rotation':hold(.5,-25,0,-8),'arm_r.rotation':hold(.5,-25,0,8),'head.rotation':[[0,8,6,0],[.25,8,-6,0],[.5,8,6,0]],'body.position':bob(1.6,.5)});
  const hop=[[0,0,0,0],[.15,0,2.2,0],[.3,0,0,0],[.45,0,2.2,0],[.6,0,0,0]];
  an('cheer',.6,true,{...wide(.6),'body.position':hop,'leg_l.position':hop,'leg_r.position':hop,'head.rotation':hold(.6,8,0,0),'arm_l.rotation':[[0,0,0,-125],[.3,0,0,-140],[.6,0,0,-125]],'arm_r.rotation':[[0,0,0,125],[.3,0,0,140],[.6,0,0,125]]});
}
async function character(name,build){ await start(name); const R=rig(); skin(name,build(R)); animations(R); await save(name); }

// Prima de prancheta: colete azul, coque alto com lápis e a prancheta presa nas costas.
await character('prancheta', R => {
  const camisa=shade(P.creme), colete=(f,x,y,w,h)=>f==='north'&&(x===4||x===5)?P.creme:shade(P.azul)(f,x,y,w,h);
  const folha=(f,x,y,w,h)=>f==='south'?(x<1||y<1||x>=w-1||y>=h-1?P.madeira2:y>2&&y%2===0&&x>1&&x<w-2?P.azul:P.creme):P.madeira2;
  const cs=[ ...legs(R,(f,x,y,w,h)=>y>=h-2?P.sola:shade(P.tinta)(f,x,y,w,h)), torso(R,colete), ...arms(R,sleeve(P.creme,P.azul,P.pele1)), headCube(R,face(P.cabelo,P.pele1)) ];
  cs.push(cube(R.body,'barra',[-5.6,6.4,-3.5],[11.2,2.2,7],()=>P.azul2), cube(R.body,'gola',[-3.5,15,-3.4],[7,1.4,6.8],camisa), cube(R.body,'cracha',[1.4,11,-3.5],[2.6,2.6,.6],(f,x,y)=>y===0?P.tinta:P.amarelo),
    cube(R.body,'prancheta',[-4.5,6.4,3.2],[9,10.5,1],folha), cube(R.body,'presilha',[-1.8,15.8,3],[3.6,1.8,1.6],()=>P.metal),
    cube(R.head,'cabelo_topo',[-6,26.5,-5.4],[12,2.5,11],shade(P.cabelo)), cube(R.head,'coque',[-3.2,28.4,-.5],[6.4,5,6.4],shade(P.cabelo)), cube(R.head,'elastico',[-3.6,28.4,-.9],[7.2,1.3,7.2],()=>P.azul),
    cube(R.head,'lapis',[-7.5,30.6,2],[15,1.5,1.5],(f,x,y,w)=>x<2?P.rosa2:x>=w-2?P.tinta:P.amarelo,[0,20,18],[0,31,2.5]));
  return cs; });

// Primo de bermuda: regata, bermuda larga estampada, chinelo e boné virado com óculos escuros.
await character('bermuda', R => {
  const flor=(f,x,y,w,h)=>f!=='down'&&((x%4===1&&y%3===1)||(x%4===2&&y%3===2))?P.tijolo:shade(P.amarelo)(f,x,y,w,h);
  const regata=(f,x,y,w,h)=>f!=='up'&&f!=='down'&&(y===4||y===5)?P.creme:shade(P.agua)(f,x,y,w,h);
  const cs=[ ...legs(R,(f,x,y,w,h)=>y>=h-1||f==='down'?P.azul:P.pele2), torso(R,regata), ...arms(R,shade(P.pele2)), headCube(R,face(P.ruivo,P.pele2)) ];
  cs.push(cube(R.leg_l,'perna_l',[-5.4,2.6,-2.8],[5.2,4.6,5.6],flor), cube(R.leg_r,'perna_r',[.2,2.6,-2.8],[5.2,4.6,5.6],flor), cube(R.body,'cos',[-5.5,6.6,-3.4],[11,2,6.8],()=>P.tijolo),
    cube(R.head,'franja',[-5,25.6,-6.4],[10,2.4,2],shade(P.ruivo)), cube(R.head,'bone',[-6,26.6,-4.8],[12,4,10.6],(f,x,y,w,h)=>f==='up'&&(x===5||x===6)?P.creme:shade(P.tijolo)(f,x,y,w,h)), cube(R.head,'bone_aba',[-4.5,26.4,5.4],[9,1.4,5],()=>mul(P.tijolo,.85)),
    cube(R.head,'oculos',[-5,28,-6],[10,2.4,1.6],(f,x,y,w)=>f==='north'&&(x===4||x===5)?P.latao:P.tinta));
  return cs; });

// Prima de galocha: capa de chuva, galochas altas e cabelo cheio com faixa.
await character('galocha', R => {
  const cabelo=(f,x,y,w,h)=>mul(P.cabelo,rnd(x,y,w)>.72?1.35:1), capa=(f,x,y,w,h)=>f==='north'&&x===5&&y%3===1?P.tinta:shade(P.amarelo)(f,x,y,w,h);
  const bota=(f,x,y,w,h)=>f==='up'?P.verde:y===0?P.creme:y>=h-1?mul(P.verde,.6):x===1&&y<4?mul(P.verde,1.35):P.verde;
  const cs=[ ...legs(R,shade(P.azul)), torso(R,capa), ...arms(R,sleeve(P.amarelo,P.latao,P.pele4)), headCube(R,face(P.cabelo,P.pele4)) ];
  for(const [n,x] of [['l',-5.4],['r',.2]]) cs.push(cube(R['leg_'+n],'bota_'+n,[x,0,-2.8],[5.2,5.4,5.6],bota), cube(R['leg_'+n],'bico_'+n,[x,0,-4.8],[5.2,2.4,2.2],shade(P.verde)));
  cs.push(cube(R.body,'capa_saia',[-6,4.8,-3.8],[12,4,7.6],shade(P.amarelo)), cube(R.body,'capuz',[-5,14.4,2.4],[10,3,3],shade(P.latao)),
    cube(R.head,'cabelo_topo',[-6.6,26.4,-5.2],[13.2,5,11.4],cabelo), cube(R.head,'cabelo_l',[-8.4,19.5,-3.4],[3.4,9.4,9],cabelo), cube(R.head,'cabelo_r',[5,19.5,-3.4],[3.4,9.4,9],cabelo), cube(R.head,'cabelo_tras',[-6,18.5,4],[12,10,3.6],cabelo),
    cube(R.head,'faixa',[-6.9,27.6,-5.6],[13.8,1.8,4],()=>P.agua), cube(R.head,'laco',[2,29,-6.2],[4,3,2.4],()=>P.agua));
  return cs; });

// Primo de terno emprestado: ombro largo, manga que cobre a mão, gravata e a etiqueta nas costas.
await character('gravata', R => {
  const terno=mul(P.tinta,1.12), peito=(f,x,y,w,h)=>f==='north'?(Math.abs(x-w/2+.5)<=2.5-y/2.5?P.creme:Math.abs(x-w/2+.5)<=3.5-y/2.5?mul(terno,.75):shade(terno)(f,x,y,w,h)):shade(terno)(f,x,y,w,h);
  const cs=[ ...legs(R,(f,x,y,w,h)=>y>=h-1||f==='down'?P.sola:mul(terno,.85)), torso(R,peito), cube(R.arm_l,'arm_l_mesh',[-9.2,5.4,-2.6],[4,10.6,5.2],shade(terno)), cube(R.arm_r,'arm_r_mesh',[5.2,5.4,-2.6],[4,10.6,5.2],shade(terno)), headCube(R,face(P.cabelo,P.pele3)) ];
  cs.push(cube(R.body,'ombros',[-7.4,13.4,-3.6],[14.8,2.6,7.2],peito), cube(R.body,'paleto',[-6.2,4.2,-3.8],[12.4,5,7.6],shade(terno)), cube(R.body,'gravata_no',[-1.3,14,-4.4],[2.6,1.8,1.2],()=>P.tijolo), cube(R.body,'gravata_mesh',[-1.6,6.6,-4.6],[3.2,7.6,1],(f,x,y)=>(x+y)%4===0?P.creme:P.tijolo),
    cube(R.leg_l,'barra_l',[-5.2,.2,-2.8],[4.9,2.2,5.6],()=>terno), cube(R.leg_r,'barra_r',[.3,.2,-2.8],[4.9,2.2,5.6],()=>terno), cube(R.body,'etiqueta',[1,8.4,3.6],[4,5,.8],(f,x,y)=>y===0?P.tijolo:y===2?P.tinta:P.creme),
    cube(R.head,'topete',[-6,26.8,-6.2],[12,2.6,11.6],(f,x,y,w,h)=>f==='up'&&x===3?P.pele3:shade(P.cabelo)(f,x,y,w,h)), cube(R.head,'topete_alto',[-1.6,28.6,-6.4],[7.6,2.2,6],shade(P.cabelo)));
  return cs; });

// Cliente: touca de bolinhas, bigode e roupão. Sem o grupo `robe`, fica a roupa de banho antiga.
await character('cliente', R => {
  R.robe=group('robe',[0,7,0],R.body); R.robe_l=group('robe_l',[-5.5,15,0],R.arm_l); R.robe_r=group('robe_r',[5.5,15,0],R.arm_r);
  const listra=(f,x,y,w,h)=>f==='up'||f==='down'?P.creme:y%3===0?P.azul:P.creme, pano=(f,x,y,w,h)=>{ const v=shade(P.creme)(f,x,y,w,h); return (x+y)%3?v:mul(v,.95); };
  const touca=(f,x,y,w,h)=>(x%4===1&&y%4===1)?P.creme:shade(P.rosa2)(f,x,y,w,h), gola=(f,x,y,w,h)=>f==='north'?(Math.abs(x-w/2+.5)<=2-y/3?P.pele3:Math.abs(x-w/2+.5)<=4-y/3?P.rosa2:pano(f,x,y,w,h)):pano(f,x,y,w,h);
  const cs=[ ...legs(R,(f,x,y,w,h)=>y>=h-2?P.rosa2:y<3?listra(f,x,y,w,h):P.pele3), torso(R,listra), ...arms(R,(f,x,y,w,h)=>y<2&&f!=='down'?listra(f,x,y,w,h):P.pele3), headCube(R,face(P.ruivo,P.pele3)) ];
  cs.push(cube(R.head,'bigode',[-2.6,17.6,-5.8],[5.2,1.5,1],()=>P.ruivo), cube(R.head,'touca_aba',[-6.2,26,-5.6],[12.4,1.6,11.4],()=>P.rosa), cube(R.head,'touca',[-5.9,27.4,-5.3],[11.8,3,10.6],touca), cube(R.head,'touca_topo',[-4.4,30.2,-4],[8.8,2,8],touca),
    cube(R.robe,'robe_mesh',[-5.6,7,-3.6],[11.2,9.4,7.2],gola), cube(R.robe,'robe_saia',[-6.4,2.6,-4.2],[12.8,5.6,8.4],pano), cube(R.robe,'faixa',[-6.5,7.4,-4.4],[13,1.8,8.8],()=>P.rosa2), cube(R.robe,'faixa_no',[-1.6,4.4,-4.8],[1.6,4,1],()=>P.rosa2),
    cube(R.robe_l,'manga_l',[-9,8.6,-2.6],[4,7.8,5.2],(f,x,y,w,h)=>y>=h-1?P.rosa2:pano(f,x,y,w,h)), cube(R.robe_r,'manga_r',[5,8.6,-2.6],[4,7.8,5.2],(f,x,y,w,h)=>y>=h-1?P.rosa2:pano(f,x,y,w,h)));
  return cs; });

// Os seis clientes da seção 6 do GDD: mesmo roupão; muda a cor da faixa e o que cada um traz.
// O que está em `robe*` some no banho; o que está na cabeça fica.
async function guest(name,o){ await character(name, R => {
  R.robe=group('robe',[0,7,0],R.body); R.robe_l=group('robe_l',[-5.5,15,0],R.arm_l); R.robe_r=group('robe_r',[5.5,15,0],R.arm_r);
  const listra=(f,x,y,w,h)=>f==='up'||f==='down'?P.creme:y%3===0?o.trim:P.creme, pano=(f,x,y,w,h)=>{ const v=shade(P.creme)(f,x,y,w,h); return (x+y)%3?v:mul(v,.95); };
  const gola=(f,x,y,w,h)=>{ const d=Math.abs(x-w/2+.5)+y/3; return f==='north'&&d<=2?o.skin:f==='north'&&d<=4?o.trim:pano(f,x,y,w,h); }, manga=(f,x,y,w,h)=>y>=h-1?o.trim:pano(f,x,y,w,h);
  const cs=[ ...legs(R,(f,x,y,w,h)=>y>=h-2?o.trim:y<3?listra(f,x,y,w,h):o.skin), torso(R,listra), ...arms(R,(f,x,y,w,h)=>y<2&&f!=='down'?listra(f,x,y,w,h):o.skin), headCube(R,o.face||face(o.hair,o.skin)) ];
  cs.push(cube(R.robe,'robe_mesh',[-5.6,7,-3.6],[11.2,9.4,7.2],gola), cube(R.robe,'robe_saia',[-6.4,2.6,-4.2],[12.8,5.6,8.4],pano), cube(R.robe,'faixa',[-6.5,7.4,-4.4],[13,1.8,8.8],()=>o.trim), cube(R.robe,'faixa_no',[-1.6,4.4,-4.8],[1.6,4,1],()=>o.trim),
    cube(R.robe_l,'manga_l',[-9,8.6,-2.6],[4,7.8,5.2],manga), cube(R.robe_r,'manga_r',[5,8.6,-2.6],[4,7.8,5.2],manga));
  o.extra(cs,R); return cs; }); }

// Seresteiro: chapéu de palha, bigode e o violão nas costas.
await guest('seresteiro', {skin:P.pele2, hair:P.cabelo, trim:P.tijolo, extra:(cs,R)=>{
  const corpo=(f,x,y,w,h)=>f==='south'&&Math.hypot(x-w/2+.5,y-h/2+.5)<1.6?P.tinta:shade(P.madeira)(f,x,y,w,h), palha=(f,x,y,w,h)=>(x+y)%3?P.crua:P.crua2;
  cs.push(cube(R.head,'bigode',[-3.6,17.4,-6],[7.2,1.8,1.2],()=>P.cabelo), cube(R.head,'chapeu_aba',[-8,26.4,-6.4],[16,1.4,14],palha), cube(R.head,'chapeu',[-5,27.8,-4],[10,3.6,9],palha), cube(R.head,'chapeu_fita',[-5.3,27.8,-4.3],[10.6,1.4,9.6],()=>P.tijolo),
    cube(R.robe,'violao',[-5.5,4,3.8],[11,7,3],corpo,[0,0,-25],[0,9,5]), cube(R.robe,'violao_cima',[-4,10.6,3.8],[8,5,3],shade(P.madeira),[0,0,-25],[0,9,5]), cube(R.robe,'braco',[-1.2,15,4.4],[2.4,10,1.8],(f,x,y)=>y<2?P.tinta:P.madeira2,[0,0,-25],[0,9,5])); }});

// Apressada: despertador no alto do coque e relógio no pulso.
await guest('apressada', {skin:P.pele1, hair:P.ruivo, trim:P.azul, extra:(cs,R)=>{
  const hora=(f,x,y,w,h)=>f!=='north'&&f!=='up'?P.latao:x<1||y<1||x>=w-1||y>=h-1?P.latao:(x===3&&y<=3)||(y===3&&x>=3&&x<=4)?P.tinta:P.creme;
  cs.push(cube(R.head,'cabelo_topo',[-6,26.4,-5.4],[12,2.6,11.4],shade(P.ruivo)), cube(R.head,'cabelo_tras',[-5.6,20,4.4],[11.2,8,2],shade(P.ruivo)), cube(R.head,'relogio',[-3.5,29,-3.4],[7,7,4],hora), cube(R.head,'sino_l',[-4,35.6,-2.8],[3,2,2.8],()=>P.tijolo), cube(R.head,'sino_r',[1,35.6,-2.8],[3,2,2.8],()=>P.tijolo),
    cube(R.arm_l,'pulso',[-9.3,7.6,-2.9],[4.6,1.8,5.8],(f)=>f==='north'||f==='west'?P.amarelo:P.tinta)); }});

// Friorento: gorro com pompom, cachecol e luva, mesmo dentro do spa.
await guest('friorento', {skin:P.pele3, hair:P.cabelo, trim:P.azul2, extra:(cs,R)=>{
  const tric=(f,x,y,w,h)=>f!=='up'&&f!=='down'&&y%3===1?P.creme:x%2?P.tijolo:mul(P.tijolo,.9);
  cs.push(cube(R.head,'gorro_aba',[-6.4,24.8,-5.9],[12.8,2.8,11.8],()=>P.creme2), cube(R.head,'gorro',[-6,27.4,-5.4],[12,4,10.8],tric), cube(R.head,'gorro_topo',[-4,31.2,-3.6],[8,2,7.2],tric), cube(R.head,'pompom',[-2.2,33,-2.2],[4.4,3.6,4.4],()=>P.creme), cube(R.head,'nariz',[-1,18.6,-5.8],[2,1.6,1],()=>P.bochecha),
    cube(R.body,'cachecol',[-6,14.2,-4.8],[12,3,9.6],tric), cube(R.body,'ponta',[2,7.6,-5.2],[3.2,7,1.2],tric), cube(R.arm_l,'luva_l',[-9,6.4,-2.5],[4,2.6,5],()=>P.tijolo), cube(R.arm_r,'luva_r',[5,6.4,-2.5],[4,2.6,5],()=>P.tijolo)); }});

// Indecisa: não escolheu a cor do cabelo nem o penteado.
await guest('indecisa', {skin:P.pele4, hair:P.cabelo, trim:P.agua2, extra:(cs,R)=>{
  const meio=(f,x,y,w,h)=>{ const esq=f==='north'?x>=w/2:f==='west'?true:f==='east'?false:x<w/2; return shade(esq?P.rosa2:P.cabelo)(f,x,y,w,h); };
  cs.push(cube(R.head,'cabelo_topo',[-6,26.2,-5.6],[12,3,11.6],meio), cube(R.head,'cabelo_tras',[-5.8,19,4.2],[11.6,9,2.2],(f,x,y,w,h)=>shade(f==='south'?(x<w/2?P.rosa2:P.cabelo):f==='west'?P.rosa2:P.cabelo)(f,x,y,w,h)), cube(R.head,'coque_l',[-9,26.4,-2.6],[5,5.4,5.4],shade(P.rosa2)), cube(R.head,'laco_l',[-6.8,27.8,-3],[1.4,2.6,6.2],()=>P.amarelo),
    cube(R.head,'maria_r',[5.6,16.4,-2],[3.4,11,4.4],shade(P.cabelo)), cube(R.head,'laco_r',[5.2,25.4,-2.4],[4.2,1.6,5.2],()=>P.agua)); }});

// Economista: viseira, óculos redondos e o cofrinho debaixo do braço.
await guest('economista', {skin:P.pele3, hair:P.metal, trim:P.verde, extra:(cs,R)=>{
  const lente=(f,x,y,w,h)=>f!=='north'?P.tinta:x===0||y===0||x===w-1||y===h-1?P.tinta:P.banho;
  cs.push(cube(R.head,'oculos_l',[-4.8,19.4,-5.9],[4.2,4.2,1],lente), cube(R.head,'oculos_r',[.6,19.4,-5.9],[4.2,4.2,1],lente), cube(R.head,'ponte',[-.8,21.4,-5.7],[1.6,1,.8],()=>P.tinta), cube(R.head,'viseira_faixa',[-6,25.2,-5.6],[12,2,11.2],()=>P.verde), cube(R.head,'viseira',[-5.4,25.4,-9],[10.8,1,3.6],()=>mul(P.verde,1.25)), cube(R.head,'cabelo_l',[-6.6,20,-1],[1.6,5,6],()=>P.metal), cube(R.head,'cabelo_r',[5,20,-1],[1.6,5,6],()=>P.metal),
    cube(R.robe,'porco',[-8.6,7.4,3],[7,5.4,5.4],(f,x,y,w)=>f==='up'&&y===2&&x>1&&x<w-2?P.tinta:P.rosa), cube(R.robe,'porco_focinho',[-10,8.8,4.4],[1.8,2.4,2.6],()=>P.rosa2)); }});

// Dorminhoco: olhos fechados, gorro de dormir caído e travesseiro de pescoço.
const sono=(f,x,y,w,h)=>f==='north'&&y===7&&((x>=1&&x<=3)||(x>=w-4&&x<=w-2))?P.tinta:f==='north'&&y>=5&&y<=7?P.pele2:face(P.ruivo,P.pele2)(f,x,y,w,h);
await guest('dorminhoco', {skin:P.pele2, hair:P.ruivo, trim:P.rosa2, face:sono, extra:(cs,R)=>{
  const noite=(f,x,y,w,h)=>(x%4===1&&y%3===1)?P.amarelo:shade(P.azul)(f,x,y,w,h);
  cs.push(cube(R.head,'gorro_aba',[-6.3,25.6,-5.8],[12.6,2.2,11.6],()=>P.creme), cube(R.head,'gorro',[-5.8,27.6,-5.2],[11.6,3,10.4],noite), cube(R.head,'gorro_meio',[-1,30.4,-3.6],[8,2.6,7.2],noite), cube(R.head,'gorro_ponta',[6.4,23,-2],[3.6,8.6,4],noite), cube(R.head,'pompom',[6,20.4,-2.2],[4.4,3,4.4],()=>P.creme),
    cube(R.body,'travesseiro',[-7,14,-3.4],[14,3.4,8.4],shade(P.rosa))); }});

// Ajudante contratado: avental e lenço. A tarefa aparece no que ele carrega, não na roupa.
await character('ajudante', R => {
  const blusa=shade(P.agua), avental=(f,x,y,w,h)=>y===0||x===0||x===w-1?P.creme2:P.creme;
  const cs=[ ...legs(R,(f,x,y,w,h)=>y>=h-2?P.sola:shade(P.azul2)(f,x,y,w,h)), torso(R,blusa), ...arms(R,sleeve(P.agua,P.creme,P.pele2)), headCube(R,face(P.cabelo,P.pele2)) ];
  cs.push(cube(R.body,'avental',[-4,4,-3.9],[8,10,1],avental), cube(R.body,'bolso',[-2.4,6,-4.4],[4.8,3,.8],()=>P.agua2), cube(R.body,'tira',[-5.4,8.6,-3.3],[10.8,1.4,6.8],()=>P.creme), cube(R.body,'laco',[-2.6,7.4,3.2],[5.2,3.4,1.2],()=>P.creme),
    cube(R.head,'lenco',[-6,25.2,-5.6],[12,4,11.4],(f,x,y,w,h)=>(x%4===1&&y%4===1)?P.creme:shade(P.agua2)(f,x,y,w,h)), cube(R.head,'lenco_no',[-2.4,24.6,5.4],[4.8,3.4,2],()=>P.agua2));
  return cs; });

// Pedreiro: capacete, colete com faixa clara e luva.
await character('pedreiro', R => {
  const colete=(f,x,y,w,h)=>f==='up'||f==='down'?P.tijolo:y===5||(f!=='east'&&f!=='west'&&(x===2||x===w-3)&&y<5)?P.amarelo:shade(P.tijolo)(f,x,y,w,h);
  const cs=[ ...legs(R,(f,x,y,w,h)=>y>=h-2?P.sola:shade(P.azul)(f,x,y,w,h)), torso(R,colete), ...arms(R,sleeve(P.creme,P.creme2,P.latao)), headCube(R,face(P.cabelo,P.pele1)) ];
  cs.push(cube(R.body,'cinto',[-5.5,6.4,-3.5],[11,1.8,7],()=>P.madeira2), cube(R.body,'martelo',[4.6,3.6,-1.2],[1.6,4.4,1.6],(f,x,y)=>y<2?P.metal:P.madeira), cube(R.head,'barba',[-4.6,16,-5.7],[9.2,2.2,1],()=>P.cabelo),
    cube(R.head,'capacete_aba',[-6.6,25.6,-7.4],[13.2,1.4,13.6],()=>P.latao), cube(R.head,'capacete',[-6,26.8,-5.6],[12,4.2,11.2],(f,x,y,w,h)=>f==='up'&&(x===5||x===6)?P.creme:shade(P.amarelo)(f,x,y,w,h)), cube(R.head,'capacete_topo',[-4,30.8,-3.8],[8,1.4,7.6],()=>P.amarelo));
  return cs; });
