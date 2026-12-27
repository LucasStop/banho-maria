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

// Sauna: forno de pedra com boca para a câmera, banco encostado num painel e o cabide da toalha. Ocupa 3 por 1 casas.
const stone = (f,x,y,w,h)=>{ const row=Math.floor(y/3), n=rnd(Math.floor((x+(row%2)*2)/4),row,5); return f==='down'?'#4A4F57':y%3===2||(x+(row%2)*2)%4===3?'#6F7681':n>.66?'#A9B1BC':n>.33?'#969EA9':'#878F9B'; };
const bark = (f,x,y,w,h)=> f==='up'||f==='down'||w<=4&&h<=4?(x>0&&x<w-1&&y>0&&y<h-1?P.crua2:P.crua):rnd(x,y,3)>.75?mul(P.barro,.8):P.barro;
await prop('sauna', (g,cs) => { cs.push(cube(g,'estrado',[-35.5,0,-11.5],[71,2,23],planks(P.madeira)));
  cs.push(cube(g,'forno',[-33,2,-9],[19,13,17],(f,x,y,w,h)=>f==='south'&&x>4&&x<14&&y>4&&y<12?P.tinta:stone(f,x,y,w,h)), cube(g,'soleira',[-29.5,2,7.6],[12,1.6,3],()=>'#6F7681'), cube(g,'tampo',[-34,15,-10],[21,1.6,19],()=>'#6F7681'), cube(g,'chamine',[-31.5,16.6,-9],[4.5,11,4.5],()=>P.latao));
  for(let i=0;i<8;i++) cs.push(cube(g,'pedra'+i,[-31.5+(i%4)*4.2,16.4,-3+Math.floor(i/4)*5.4],[4+rnd(i,1),2.6+rnd(i,2)*1.6,4.4],()=>i%3?'#878F9B':'#A9B1BC',[0,rnd(i,4)*40,0]));
  for(let i=0;i<3;i++) cs.push(cube(g,'encosto'+i,[-10.5,7+i*4.4,-10],[33,3.8,1.6],planks(P.madeira)));
  for(let i=0;i<3;i++) cs.push(cube(g,'assento'+i,[-10.5,5.6,-7.6+i*4.4],[33,1.4,4],planks(P.crua2)));
  cs.push(cube(g,'pe_l',[-9,2,-7],[2,3.6,11.6],()=>P.madeira2), cube(g,'pe_r',[19,2,-7],[2,3.6,11.6],()=>P.madeira2),
    cube(g,'mastro',[29,2,-5],[1.6,19,1.6],()=>P.madeira2), cube(g,'gancho',[25.5,19,-5],[8.6,1.6,1.6],()=>P.madeira2), cube(g,'banquinho',[25.5,6,2],[9,1.6,7],planks(P.madeira)), cube(g,'banquinho_l',[26,2,3],[1.6,4,5],()=>P.madeira2), cube(g,'banquinho_r',[32.4,2,3],[1.6,4,5],()=>P.madeira2)); });
// O fogo cresce com a lenha que resta; a origem é a base da chama, na boca do forno.
await prop('fogo', (g,cs) => { for(const [i,x,w,h] of [[0,-4,2.8,4.4],[1,-1.6,3.4,6.8],[2,1.4,2.8,5]]) cs.push(cube(g,'chama'+i,[x,0,0],[w,h,1.6],(f,a,y,ww,hh)=>y<hh*.4?P.tijolo:y<hh*.75?P.latao:P.amarelo)); });
await prop('cinza', (g,cs) => { for(const [i,x,z,w,h,d] of [[0,-7,-4,14,1,8],[1,-4.4,-2.6,8,2,5],[2,5,1,5,.8,4]]) cs.push(cube(g,'monte'+i,[x,0,z],[w,h,d],(f,a,b)=>rnd(a,b,i)>.72?P.tinta:rnd(a,b,i)>.4?'#8D8790':'#A8A2A8',[0,i*13,0])); });
await prop('lenha', (g,cs) => { for(const [i,y,z] of [[0,0,-3.8],[1,0,.2],[2,3.4,-1.8]]) cs.push(cube(g,'tora'+i,[-6.5,y,z],[13,3.6,3.6],bark)); cs.push(cube(g,'corda',[-1,-.2,-4],[2,7.4,8.2],()=>P.rosa2)); });
await prop('balde', (g,cs) => { octagon(cs,g,'corpo',4.4,0,6.6,(f,x,y,w,h)=>f==='up'?P.banho:y===1||y===h-2?P.metal:shade(P.madeira)(f,x,y,w,h)); cs.push(cube(g,'alca_l',[-4.8,6.4,-.7],[1.2,3.4,1.4],()=>P.tinta), cube(g,'alca_r',[3.6,6.4,-.7],[1.2,3.4,1.4],()=>P.tinta), cube(g,'alca',[-4.8,9.4,-.7],[9.6,1.2,1.4],()=>P.tinta)); });
// Pilha de lenha de 1 por 2 casas, com tampo baixo para as toras soltas.
await prop('pilha', (g,cs) => { for(let r=0;r<3;r++) for(let i=0;i<9;i++) cs.push(cube(g,'tora'+r+'_'+i,[-10+rnd(i,r),r*3.8,-22+i*4.9],[20,3.6,4.6],bark));
  for(const [i,z] of [[0,-23.4],[1,21.6]]) cs.push(cube(g,'estaca'+i,[-10.5,0,z],[2,14,1.8],()=>P.madeira2), cube(g,'estaca_r'+i,[8.5,0,z],[2,14,1.8],()=>P.madeira2)); });
// Bica do balde: uma casa, com a pia no alcance da mão.
await prop('bica', (g,cs) => { cs.push(cube(g,'base',[-9,0,-9],[18,10,18],tile(P.agua,P.agua2)), cube(g,'borda',[-10,10,-10],[20,2.6,20],(f,x,y,w,h)=>f==='up'&&x>2&&x<w-3&&y>5&&y<h-3?P.banho:P.creme), cube(g,'cano',[-1.4,12.6,-8.6],[2.8,9,2.8],()=>P.latao), cube(g,'bico',[-1.4,19,-6],[2.8,2.6,7],()=>P.latao), cube(g,'registro',[-3.4,21.6,-8.4],[6.8,1.4,2.4],()=>P.rosa2)); });
await prop('poca', (g,cs) => { for(const [i,x,z,w,d] of [[0,-9,-6,18,12],[1,-6,-9,11,18],[2,3,3,8,6]]) cs.push(cube(g,'agua'+i,[x,0,z],[w,.5+i*.06,d],(f,a,b)=>(a+b*3)%17<2?P.espuma:P.banho)); });

// Cabide da toalha com o banquinho, igual em toda sala que usa toalha.
const peg = (g,cs) => cs.push(cube(g,'mastro',[29,2,-5],[1.6,19,1.6],()=>P.madeira2), cube(g,'gancho',[25.5,19,-5],[8.6,1.6,1.6],()=>P.madeira2), cube(g,'banquinho',[25.5,6,2],[9,1.6,7],planks(P.madeira)), cube(g,'banquinho_l',[26,2,3],[1.6,4,5],()=>P.madeira2), cube(g,'banquinho_r',[32.4,2,3],[1.6,4,5],()=>P.madeira2));

// Massagem: maca com apoio de rosto à esquerda e um armário de lençóis. Ocupa 3 por 1 casas.
await prop('maca', (g,cs) => { cs.push(cube(g,'estrado',[-35.5,0,-11.5],[71,2,23],tile(P.creme,P.rosa)));
  for(const [i,x,z] of [[0,-12,-8],[1,16,-8],[2,-12,6],[3,16,6]]) cs.push(cube(g,'pe'+i,[x,2,z],[2.4,7,2.4],()=>P.madeira2));
  cs.push(cube(g,'quadro',[-15,8,-9.5],[36,2,19],planks(P.madeira)), cube(g,'colchao',[-2,10,-9],[22,3,18],shade(P.agua)), cube(g,'apoio',[-15,9.4,-6.5],[13,1.4,13],shade(P.agua2)));
  cs.push(cube(g,'armario',[-33.5,2,-9],[13,14,14],(f,x,y,w,h)=>f==='south'&&x>0&&x<w-1&&y>1&&y<h-1?(y%4===1?mul(P.creme,.86):P.creme):shade(P.madeira)(f,x,y,w,h)), cube(g,'armario_tampo',[-34.3,16,-9.8],[14.6,1.4,15.6],planks(P.madeira2)));
  octagon(cs,g,'vaso',2.2,17.4,4,shade(P.rosa2)); for(const c of cs.slice(-2)){ c.from[0]-=27; c.to[0]-=27; c.origin[0]-=27; c.from[2]-=4; c.to[2]-=4; c.origin[2]-=4; }
  cs.push(cube(g,'ramo',[-28,21,-5],[2,6,2],()=>P.verde), cube(g,'flor',[-29,26,-6],[4,3,4],()=>P.rosa)); peg(g,cs); });
await prop('lencol', (g,cs) => cs.push(cube(g,'lencol',[-2.4,0,-9.6],[22.8,.8,19.2],(f,x,y,w,h)=>f==='up'&&x<3?P.rosa2:'#FFFFFF'), cube(g,'aba',[-2.4,-3,9],[22.8,3.4,.8],(f,x,y,w,h)=>x<3?P.rosa2:y>=h-1?P.creme2:P.creme)));
await prop('lencol_usado', (g,cs) => cs.push(cube(g,'monte1',[1,0,-7],[14,2.4,12],weave('#E4D3BC'),[0,14,0]), cube(g,'monte2',[4,2,-4],[9,2.6,8],weave('#D3BE9F'),[0,-24,5]), cube(g,'ponta',[-2,.2,2],[9,1.4,8],weave('#C9B08E'),[0,32,-4]), cube(g,'queda',[8,-5,8],[8,6,1.4],weave('#D3BE9F'),[0,0,8])));
await prop('coberta', (g,cs) => cs.push(cube(g,'pernas',[3,0,-7],[15,6.6,14],(f,x,y,w,h)=>f==='up'&&x<2?P.rosa2:weave('#FFFFFF')(f,x,y,w,h))));

// Os óleos mudam de forma, não só de cor: alecrim é garrafa alta, lavanda é frasco redondo.
await prop('alecrim', (g,cs) => { cs.push(cube(g,'corpo',[-2.6,0,-2.6],[5.2,8,5.2],(f,x,y,w,h)=>f!=='up'&&y>2&&y<6?P.creme:shade(P.verde)(f,x,y,w,h)), cube(g,'gargalo',[-1.2,8,-1.2],[2.4,3,2.4],()=>P.verde), cube(g,'rolha',[-1.5,11,-1.5],[3,1.6,3],()=>P.madeira));
  for(let i=0;i<3;i++) cs.push(cube(g,'folha'+i,[-3,3.4+i*1.2,2.5],[6,.8,.8],()=>P.verde,[0,0,i%2?28:-28])); });
await prop('lavanda', (g,cs) => { const roxo='#8E6BB5'; octagon(cs,g,'corpo',4.6,0,5.4,(f,x,y,w,h)=>f!=='up'&&y>1&&y<4?P.creme:shade(roxo)(f,x,y,w,h)); cs.push(cube(g,'gargalo',[-1.4,5.4,-1.4],[2.8,1.6,2.8],()=>roxo), cube(g,'tampa',[-2.4,7,-2.4],[4.8,2.4,4.8],()=>P.latao)); });

// Lama: espreguiçadeira no meio, bacia no pedestal à esquerda e um biombo. Ocupa 3 por 1 casas.
await prop('lama_sala', (g,cs) => { cs.push(cube(g,'estrado',[-35.5,0,-11.5],[71,2,23],tile(P.agua,P.agua2)));
  for(let i=0;i<4;i++) cs.push(cube(g,'assento'+i,[-9,5.6,-7+i*4.2],[18,1.4,3.8],planks(P.crua))); for(let i=0;i<3;i++) cs.push(cube(g,'encosto'+i,[-9,7.4+i*4.4,-10],[18,3.8,1.8],planks(P.crua)));
  cs.push(cube(g,'braco_l',[-11,10,-9],[2,1.6,17],()=>P.madeira2), cube(g,'braco_r',[9,10,-9],[2,1.6,17],()=>P.madeira2)); for(const [i,x,z] of [[0,-11,-8],[1,9,-8],[2,-11,5.6],[3,9,5.6]]) cs.push(cube(g,'pe'+i,[x,2,z],[2,8,2],()=>P.madeira2));
  const from=cs.length; octagon(cs,g,'pe_bacia',3.4,2,6,shade(P.creme2)); octagon(cs,g,'bacia',9,8,5,(f,x,y,w,h)=>f==='up'?(x>1&&y>1&&x<w-2&&y<h-2?mul(P.creme2,.8):P.creme):shade(P.creme)(f,x,y,w,h)); for(const c of cs.slice(from)){ c.from[0]-=24.5; c.to[0]-=24.5; c.origin[0]-=24.5; }
  for(let i=0;i<3;i++) cs.push(cube(g,'biombo'+i,[18+i*5.4,2,-8+(i%2)*2],[5.2,17,1.4],(f,x,y,w,h)=>x===0||y===0||x===w-1||y===h-1?P.madeira2:(x+y)%4===0?P.rosa2:P.creme)); });
await prop('lama_bacia', (g,cs) => { octagon(cs,g,'lama',7.2,0,1.6,(f,x,y,w,h)=>f==='up'&&(x+y*2)%7===0?mul(P.barro,1.3):P.barro); cs.push(cube(g,'pa',[1.6,.6,-1],[1.8,10,1.8],planks(P.madeira),[0,0,-24])); });
await prop('lama_suja', (g,cs) => { for(const [i,x,z,w,d] of [[0,-7,-6,6,4],[1,2,-3,5,7],[2,-5,3,8,4]]) cs.push(cube(g,'mancha'+i,[x,0,z],[w,.7+i*.05,d],()=>P.barro)); cs.push(cube(g,'escorrido',[-3,-4,8.8],[3,4.6,.8],()=>P.barro), cube(g,'escorrido2',[3,-2.6,8.8],[2,3,.8],()=>P.barro)); });
await prop('lama', (g,cs) => { octagon(cs,g,'cuia',4.4,0,4.4,(f,x,y,w,h)=>f==='up'?P.creme2:y===1?P.agua2:shade(P.agua)(f,x,y,w,h)); octagon(cs,g,'monte',3.4,4.4,1.6,()=>P.barro); cs.push(cube(g,'topo',[-1.6,6,-1.6],[3.2,1.2,3.2],()=>mul(P.barro,1.2))); });
// Tina de barro do quintal: uma casa, com a borda no alcance da mão.
await prop('tina', (g,cs) => { cs.push(cube(g,'corpo',[-9.5,0,-9.5],[19,10,19],(f,x,y,w,h)=>f!=='up'&&(y===2||y===h-3)?P.metal:planks(P.madeira)(f,y,x,h,w)), cube(g,'lama',[-8,10,-8],[16,1.2,16],(f,x,y)=>(x+y*2)%7===0?mul(P.barro,1.3):P.barro));
  for(const [i,x,z,w,d] of [[0,-9.5,-9.5,19,1.6],[1,-9.5,7.9,19,1.6],[2,-9.5,-7.9,1.6,15.8],[3,7.9,-7.9,1.6,15.8]]) cs.push(cube(g,'borda'+i,[x,10,z],[w,2,d],()=>P.madeira2)); });
// A máscara com pepino. A origem é o pescoço, o pivô da cabeça das pessoas.
await prop('mascara', (g,cs) => { cs.push(cube(g,'lama',[-4.8,1.4,-5.7],[9.6,8,.8],(f,x,y,w,h)=>y>=h-3&&x>3&&x<w-4&&y<h-1?P.rosa2:P.barro)); for(const [i,x] of [[0,-4.2],[1,1]]) cs.push(cube(g,'pepino'+i,[x,4.6,-6.4],[3.2,3.2,.8],(f,a,b,w,h)=>a===0||b===0||a===w-1||b===h-1?P.verde:'#CFE8A8')); });
