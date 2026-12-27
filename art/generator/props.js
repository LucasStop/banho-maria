// Salas, balcões e objetos. Origem no chão (y = 0). Uma casa do spa tem 24 unidades.
async function prop(name,build){ await start(name); const g=group(name,[0,0,0]); const cs=[]; await build(g,cs); skin(name,cs); await save(name); }
const tile = (a,b,n=6) => (f,x,y,w,h)=> f==='down'?mul(a,.6):x%n===n-1||y%n===n-1?b:a;
const planks = c => (f,x,y,w,h)=> f==='down'?mul(c,.6):x===0||x===w-1||y===0||y===h-1?mul(c,.74):y%4===3?mul(c,.8):c;
const wicker = (f,x,y,w,h)=> f==='down'?P.madeira2:(x+Math.floor(y/2)*2)%4<2?P.madeira:mul(P.madeira,.86);
const weave = c => (f,x,y,w,h)=>{ const v=shade(c)(f,x,y,w,h); return (x+y)%2?v:mul(v,.95); };
// Balcão de 1 por 2 casas, com tampo a 0,8 m do chão.
const counter = (g,cs,body,top) => cs.push(cube(g,'base',[-10.5,0,-22.5],[21,11,45],body), cube(g,'tampo',[-11.5,11,-23.5],[23,1.8,47],top));

// Banheira de pés no estrado de azulejo, com o aquecedor de um lado e o cabide do outro. Ocupa 3 por 1 casas.
await prop('banheira', (g,cs) => { const louca=(f,x,y,w,h)=>f==='up'?mul(P.rosa,.8):y===0?P.creme:y>=h-2?P.rosa2:shade(P.rosa)(f,x,y,w,h), borda=()=>P.creme, tubo=()=>P.latao;
  cs.push(cube(g,'estrado',[-35.5,0,-11.5],[71,2,23],tile(P.creme,P.agua)));
  for(const [i,x,z] of [[0,-17,-8],[1,14,-8],[2,-17,5],[3,14,5]]) cs.push(cube(g,'pe'+i,[x,2,z],[3,3,3],()=>P.latao));
  cs.push(cube(g,'frente',[-19,4,7],[38,9,2.5],louca), cube(g,'tras',[-19,4,-9.5],[38,9,2.5],louca), cube(g,'lado_l',[-21,4,-7.5],[2.5,9,15],louca), cube(g,'lado_r',[18.5,4,-7.5],[2.5,9,15],louca), cube(g,'fundo',[-19,4,-7.5],[38,2,15],()=>P.rosa2),
    cube(g,'borda_f',[-20,13,6.6],[40,1.6,3.6],borda), cube(g,'borda_t',[-20,13,-10.2],[40,1.6,3.6],borda), cube(g,'borda_l',[-22,13,-8],[4,1.6,16],borda), cube(g,'borda_r',[18,13,-8],[4,1.6,16],borda));
  octagon(cs,g,'caldeira',5.4,2,15,(f,x,y,w,h)=>f!=='up'&&y%5===4?P.azul2:shade(P.azul)(f,x,y,w,h)); octagon(cs,g,'chamine',1.8,17,8,()=>P.latao);
  for(const c of cs.slice(-4)){ c.from[0]-=29.5; c.to[0]-=29.5; c.origin[0]-=29.5; }
  cs.push(cube(g,'mostrador',[-31.4,9,5.2],[3.8,3.8,.8],(f,x,y)=>x===1&&y===1?P.tinta:P.creme), cube(g,'cano',[-25,15.6,-1],[9,1.8,1.8],tubo), cube(g,'bica',[-17.6,13.6,-1],[1.8,2.4,1.8],tubo), cube(g,'registro',[-22.4,17.2,-1.6],[3,1.4,3],()=>P.rosa2),
    cube(g,'mastro',[29,2,-5],[1.6,19,1.6],()=>P.madeira2), cube(g,'gancho',[25.5,19,-5],[8.6,1.6,1.6],()=>P.madeira2), cube(g,'banquinho',[25.5,6,2],[9,1.6,7],planks(P.madeira)), cube(g,'banquinho_l',[26,2,3],[1.6,4,5],()=>P.madeira2), cube(g,'banquinho_r',[32.4,2,3],[1.6,4,5],()=>P.madeira2)); });
// A água sobe com o jogo; as bolhas só com os sais.
await prop('agua', (g,cs) => cs.push(cube(g,'agua',[-18.6,-6,-7.2],[37.2,6,14.4],(f,x,y,w,h)=>f==='up'&&(y%5===2&&(x+y*3)%11<4)?P.espuma:P.banho)));
await prop('espuma', (g,cs) => { for(let i=0;i<13;i++){ const s=2.4+rnd(i,1)*2.6, x=-16+rnd(i,2)*29, z=-6+rnd(i,3)*9; cs.push(cube(g,'bolha'+i,[x,-1+rnd(i,4),z],[s,s*.7,s],(f,x,y)=>f!=='down'&&x===0&&y===0?'#FFFFFF':i%4===0?P.rosa:P.espuma)); } });

await prop('vapor', (g,cs) => { for(const [i,x,y,z,s] of [[0,-3,0,0,5],[1,1.5,1,.5,4.4],[2,-.6,3.2,-.4,4]]) cs.push(cube(g,'nuvem'+i,[x,y,z],[s,s*.8,s],()=>'#FFFFFF')); });

// Lavanderia: tanque de cimento com esfregador, varal de cordas e prateleira de toalhas.
await prop('tanque', (g,cs) => { counter(g,cs,tile(P.agua,P.agua2),(f,x,y,w,h)=>{ const inX=x>3&&x<w-4; if(f!=='up'||!inX) return shade(P.creme2)(f,x,y,w,h); if(y>4&&y<19) return y%4===1?P.espuma:P.banho; return y>26&&y<42?(y%3===0?P.metal:mul(P.metal,.86)):P.creme2; });
  cs.push(cube(g,'torneira',[-1,12.8,-21],[2,7,2],()=>P.latao), cube(g,'bica',[-1,18.4,-20],[2,2,6],()=>P.latao)); });
await prop('varal', (g,cs) => { cs.push(cube(g,'piso',[-11,0,-23],[22,1.4,46],planks(P.madeira)));
  for(const [i,x,z] of [[0,-10.5,-22],[1,8.5,-22],[2,-10.5,20],[3,8.5,20]]) cs.push(cube(g,'poste'+i,[x,1,z],[2,16,2],()=>P.madeira2));
  cs.push(cube(g,'trave_t',[-11,16.6,-22.2],[22,1.8,2.4],()=>P.madeira2), cube(g,'trave_f',[-11,16.6,19.8],[22,1.8,2.4],()=>P.madeira2)); for(const [i,x] of [[0,-7],[1,-.4],[2,6]]) cs.push(cube(g,'corda'+i,[x,17.4,-20],[.9,.9,40],()=>P.creme)); });
await prop('prateleira', (g,cs) => { counter(g,cs,(f,x,y,w,h)=>f==='south'&&y>1&&y<h-1&&x>1&&x<w-2?(Math.floor(x/6)%2?P.creme2:mul(P.madeira2,.8)):shade(P.madeira2)(f,x,y,w,h),planks(P.madeira)); });
await prop('balcao', (g,cs) => counter(g,cs,tile(P.rosa,P.rosa2),(f,x,y,w,h)=>f==='up'&&(x<1||y<1||x>=w-1||y>=h-1)?P.creme2:P.creme));

// Recepção: banco de ripas de uma casa. Assento a 0,3 m.
await prop('banco', (g,cs) => { for(let i=0;i<4;i++) cs.push(cube(g,'ripa'+i,[-11.5,3.6,-6+i*3.6],[23,1.4,3],(f,x)=>f==='up'&&(x<1||x>21)?mul(P.agua,.85):P.agua)); cs.push(cube(g,'pe_l',[-9.5,0,-5],[2,3.6,12],()=>P.tinta), cube(g,'pe_r',[7.5,0,-5],[2,3.6,12],()=>P.tinta), cube(g,'encosto',[-11.5,8,-8],[23,4.6,1.6],(f,x,y,w,h)=>y===2?P.agua2:P.agua), cube(g,'haste_l',[-9.5,3.6,-7.6],[2,5,1.2],()=>P.tinta), cube(g,'haste_r',[7.5,3.6,-7.6],[2,5,1.2],()=>P.tinta)); });
await prop('planta', (g,cs) => { octagon(cs,g,'vaso',6,0,8,(f,x,y,w,h)=>f==='up'?P.barro:y<2?P.rosa2:shade(P.rosa)(f,x,y,w,h)); for(let i=0;i<8;i++) cs.push(cube(g,'folha'+i,[-1.7,8,-9],[3.4,1.2,10],(f,x,y)=>x===1||x===2?mul(P.verde,1.25):P.verde,[28+(i%2)*26,i*45,0],[0,9+(i%2)*3,0])); });

// Placa da entrada, com o desenho do ícone: banheira e vapor.
await prop('placa', (g,cs) => { const ICONE=['...c.c....','....c.c...','...c.c....','..........','cccccccccc','.rrrrrrrr.','.rrrrrrrr.','..rrrrrr..','..c....c..'];
  cs.push(cube(g,'pe_l',[-8,0,-1],[2,10,2],()=>P.tinta), cube(g,'pe_r',[6,0,-1],[2,10,2],()=>P.tinta), cube(g,'tabua',[-10,9,-1.5],[20,14,3],(f,x,y,w,h)=>f!=='south'?P.agua2:x<1||y<1||x>=w-1||y>=h-1?P.creme:stamp(ICONE,{c:P.creme,r:P.rosa},x,y,5,3)||P.agua)); });

// Objetos que se levam na mão.
const fold = (g,cs,c,b) => cs.push(cube(g,'dobra1',[-5,0,-3.8],[10,2,7.6],(f,x,y,w,h)=>f!=='up'&&f!=='down'?(y===1?mul(c,.8):c):weave(c)(f,x,y,w,h)), cube(g,'dobra2',[-4.7,2,-3.6],[9.4,1.8,7.2],(f,x,y,w,h)=>(f==='up'||f==='south')&&(x===2||x===w-3)?b:weave(c)(f,x,y,w,h)));
await prop('toalha', (g,cs) => fold(g,cs,'#FFFFFF',P.rosa2));
await prop('toalha_usada', (g,cs) => { cs.push(cube(g,'monte1',[-5,0,-4],[10,2.4,8],weave('#C9B08E'),[0,12,0]), cube(g,'monte2',[-3.6,2,-3.2],[7,2.2,6],weave('#B89B77'),[0,-22,6]), cube(g,'ponta',[2,.4,1],[6,1.4,4],weave('#A98B68'),[0,30,-8])); });
await prop('toalha_molhada', (g,cs) => { fold(g,cs,P.banho,P.azul); cs.push(cube(g,'gota',[-6,0,1],[2,.8,2],()=>P.azul), cube(g,'gota2',[4.6,0,-3],[2.4,.8,2],()=>P.azul)); });
await prop('sais', (g,cs) => { octagon(cs,g,'pote',3.8,0,7,(f,x,y,w,h)=>f==='up'?P.creme:y>1&&y<5?(y===3&&x%2?P.rosa2:P.creme):shade(P.rosa2)(f,x,y,w,h)); octagon(cs,g,'tampa',3.2,7,1.4,()=>P.latao); cs.push(cube(g,'puxador',[-1,8.4,-1],[2,1.6,2],()=>P.tinta)); });
await prop('pano', (g,cs) => { cs.push(cube(g,'cabo',[-.8,1,-.8],[1.6,19,1.6],planks(P.madeira))); octagon(cs,g,'franja',4,0,2.8,(f,x,y,w,h)=>x%2?P.creme:P.creme2); cs.push(cube(g,'trava',[-2,2.8,-2],[4,1.6,4],()=>P.agua)); });

// Obra: tapume e material em madeira crua, para se destacar do azulejo (DESIGN.md §3).
await prop('tapume', (g,cs) => { for(let i=0;i<4;i++){ const h=16+Math.floor(rnd(i,7)*3); cs.push(cube(g,'tabua'+i,[-12+i*6,0,-1],[5.7,h,2],(f,x,y,w,hh)=>f==='down'?P.crua2:x===0?mul(P.crua,.86):rnd(x+i*7,Math.floor(y/3),4)>.86?P.crua2:P.crua)); }
  cs.push(cube(g,'ripa',[-12,9.6,1],[24,3,1.2],(f,x,y,w,h)=>Math.floor((x+y)/3)%2?P.tinta:P.amarelo)); });
await prop('material', (g,cs) => { cs.push(cube(g,'palete',[-10.5,0,-9],[21,2,18],planks(P.crua2))); for(let i=0;i<3;i++) cs.push(cube(g,'tabua'+i,[-10,2+i*1.8,-8+i*.8],[20,1.6,7],planks(i%2?P.crua:mul(P.crua,.93)),[0,i*4-4,0]));
  const brick=(f,x,y,w,h)=>f==='down'?P.tinta:y%3===2||(x+(Math.floor(y/3)%2)*3)%6===5?P.creme2:P.tijolo; cs.push(cube(g,'tijolos',[-9,2,1],[10,7.5,7],brick), cube(g,'saco',[2.4,2,1],[7.6,5.6,6.6],weave(P.creme2),[0,-8,0]), cube(g,'saco_boca',[3.6,7,2.4],[5,1.6,3.6],()=>P.azul,[0,-8,0])); });
await prop('caixote', (g,cs) => { const x=(f,i,j,w,h)=>f==='down'?P.crua2:i<2||j<2||i>=w-2||j>=h-2?P.crua2:f!=='up'&&Math.abs(i-j)<=1?P.crua2:P.crua; cs.push(cube(g,'caixa',[-7,0,-7],[14,12,14],x), cube(g,'cano',[-3,12,-9],[2.4,2.4,18],()=>P.latao,[0,24,0]), cube(g,'balde',[1,12,-2],[5,5,5],(f,x,y)=>f==='up'?P.creme2:y===0?P.tinta:P.azul)); });
