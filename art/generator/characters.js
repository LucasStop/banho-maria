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
