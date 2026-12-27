/* Ícones de 16 x 16 do DESIGN.md §4.4. Cada letra é uma cor; ponto é vazio.
   O jogo usa os mesmos desenhos em PNG, tirados deste arquivo. */
const INK = {k:"#5B2333", r:"#D97F8D", d:"#B3152B", y:"#F2C14E", g:"#5FB7A8", w:"#FFFCF6", b:"#2C6E8F", o:"#8A5200", m:"#C9BFC2", l:"#8FD6DC", t:"#C98F55"};
const ICONS = {
cadeado:"................|.....kkkkkk.....|....k......k....|...k..kkkk..k...|...k.k....k.k...|...k.k....k.k...|..kkkkkkkkkkkk..|.kmmmmmmmmmmmmk.|.kmmmmmkkmmmmmk.|.kmmmmkkkkmmmmk.|.kmmmmmkkmmmmmk.|.kmmmmmkkmmmmmk.|.kmmmmmmmmmmmmk.|..kkkkkkkkkkkk..|................|................",
ok:".....kkkkkk.....|...kkggggggkk...|..kggggggggggk..|.kgggggggggwwgk.|.kggggggggwwwgk.|kggggggggwwwgggk|kgwwggggwwwggggk|kgwwwggwwwgggggk|kggwwwwwwggggggk|kgggwwwwgggggggk|kggggwwggggggggk|.kggggggggggggk.|.kggggggggggggk.|..kggggggggggk..|...kkggggggkk...|.....kkkkkk.....",
erro:"....kkkkkkkk....|...kddddddddk...|..kddddddddddk..|.kddwwddddwwddk.|kdddwwwddwwwdddk|kddddwwwwwwddddk|kdddddwwwwdddddk|kdddddwwwwdddddk|kddddwwwwwwddddk|kdddwwwddwwwdddk|kdddwwddddwwdddk|kddddddddddddddk|.kddddddddddddk.|..kddddddddddk..|...kddddddddk...|....kkkkkkkk....",
aviso:".......kk.......|......kyyk......|......kyyk......|.....kyyyyk.....|.....kyyyyk.....|....kyykkyyk....|....kyykkyyk....|...kyyykkyyyk...|...kyyykkyyyk...|..kyyyykkyyyyk..|..kyyyykkyyyyk..|.kyyyyyyyyyyyyk.|.kyyyyykkyyyyyk.|kyyyyyykkyyyyyyk|kyyyyyyyyyyyyyyk|kkkkkkkkkkkkkkkk",
info:".....kkkkkk.....|...kkbbbbbbkk...|..kbbbbbbbbbbk..|.kbbbbbwwbbbbbk.|.kbbbbbwwbbbbbk.|kbbbbbbbbbbbbbbk|kbbbbbwwwbbbbbbk|kbbbbbbwwbbbbbbk|kbbbbbbwwbbbbbbk|kbbbbbbwwbbbbbbk|kbbbbbbwwbbbbbbk|.kbbbbwwwwbbbbk.|.kbbbbbbbbbbbbk.|..kbbbbbbbbbbk..|...kkbbbbbbkk...|.....kkkkkk.....",
relogio:"..kkkkkkkkkkkk..|...kwwwwwwwwk...|...kwyyyyyywk...|...kwyyyyyywk...|....kwyyyywk....|.....kwyywk.....|......kyyk......|......kwyk......|......kyyk......|.....kwwywk.....|....kwwwywwk....|...kwwwyywwwk...|...kwwyyyywwk...|...kwyyyyyywk...|..kkkkkkkkkkkk..|................",
vazio:"................|kkkkkkkkkkkkkkkk|.k............k.|.k............k.|................|.k............k.|.k............k.|................|.k............k.|.k............k.|......kk........|.k...k..k....k..|.k..k....k...k..|...k......k.....|.kk........kkk..|................",
fogo:"................|.......kk.......|......krk.......|......krrk......|..k..krrrk..k...|.krk.krrrrkkrk..|.krrkrrryrrkrk..|.krrrrryyrrrrk..|krrrrryyyyrrrrk.|krrryryyyyryrrk.|krryyyywwyyyrrk.|krryyywwwwyyrrk.|.krryywwwwyyrk..|..krryywwyyrk...|...kkkkkkkkk....|................",
toalha:"|||..kkkkkkkkkkkk|.kwwrwwwwwwrwwk|.kwwrwwwwwwrwwk|.kmmmmmmmmmmmmk|.kwwrwwwwwwrwwk|.kwwrwwwwwwrwwk|.kmmmmmmmmmmmmk|.kwwrwwwwwwrwwk|.kwwrwwwwwwrwwk|..kkkkkkkkkkkk",
toalha_usada:"|||....kkkkk|...kttttokkk|..ktttottttok|.kttottttotttk|.ktottkkttttok|kttttkttottttk|kttottttttotttk|kotttttottttotk|.kkkkkkkkkkkkk",
toalha_molhada:"||..kkkkkkkkkkkk|.kllbllllllbllk|.kllbllllllbllk|.kbbbbbbbbbbbbk|.kllbllllllbllk|.kllbllllllbllk|..kkkkkkkkkkkk||...b....b...b|..bbb..bbb.bbb|...b....b...b",
sais:"||.....kkkkkk|....kyyyyyyk|....kkkkkkkk|...krrrrrrrrk|..krrrrrrrrrrk|..krwwwwwwwwrk|..krwrwrwrwwrk|..krwwwwwwwwrk|..krrrrrrrrrrk|..krrrrrrrrrrk|...kkkkkkkkkk",
banheira:"....w...w..w|...w...w..w|....w...w..w|...w...w..w||kkkkkkkkkkkkkkkk|kwwwwwwwwwwwwwwk|kkkkkkkkkkkkkkkk|.krrrrrrrrrrrrk|.krrrrrrrrrrrrk|.krrrrrrrrrrrrk|..krrrrrrrrrrk|...kkkkkkkkkk|...kyk....kyk|....k......k",
sauna:"................|...w....w....w..|..w....w....w...|...w....w....w..|..w....w....w...|................|...kkkk.kkkk....|..kmmmmkmmmmk...|.kmmmmkmmmmmmk..|.kkkkkkkkkkkkkk.|.ktkttkttkttktk.|.ktkryrryrryktk.|.ktkyyyyyyyyktk.|.kkkkkkkkkkkkkk.",
massagem:"......kkkk|.....kttttk|......kkkk|......kwwk|.....kwwwwk|....kwwwwwwk|...kyyyyyyyyk|...kyyygyyyyk|...kyygggyyyk|...kyyygyyyyk|...kyyygyyyyk|...kyyyyyyyyk|...kyyyyyyyyk|....kkkkkkkk",
lama:"||.......kk|......kttk.....k|.....kttk.....kk|.kkkkttkkkkkkktk|kooooooooooooook|kkkkkkkkkkkkkkkk|.kllllllllllllk|.klwllllllllwlk|..kllllllllllk|..kllllllllllk|...kkkkkkkkkk",
dinheiro:"|....kkkkkkkk|...kyyyyyyyyk|..kyywwwwwwyyk|.kyywyykkyywyyk|.kyywykyyyywyyk|.kyywyykkyywyyk|.kyywyyyykywyyk|.kyywyykkyywyyk|..kyywwwwwwyyk|...kyyyyyyyyk|....kkkkkkkk",
porta:"..kkkkkkkkkkkk|..kooooooooook|..kottttttttok|..kottttttttok|..kottttttttok|..kottttttttok|..kottttttttok|..kotttttykook|..kotttttykook|..kottttttttok|..kottttttttok|..kottttttttok|..kottttttttok|.kkkkkkkkkkkkkk",
prancheta:".....kkkkkk|..kkkkmmmmkkkk|..kttkkkkkkttk|..ktwwwwwwwwtk|..ktwbbbbbbwtk|..ktwwwwwwwwtk|..ktwbbbbwwwtk|..ktwwwwwwwwtk|..ktwbbbbbbwtk|..ktwwwwwwwwtk|..ktwbbbwwwwtk|..ktwwwwwwwwtk|..kttttttttttk|..kkkkkkkkkkkk",
bermuda:"||..kkkkkkkkkkkk|..kyyyyyyyyyyk|..kkkkkkkkkkkk|..kyrryyyyyryk|..kyrryyrryyyk|..kyyyyyrryyyk|..kryyykkyyrrk|..krryykkyyrrk|..kyyyyk.kyyyyk|.kyyyyk..kyyyyk|.kyrryk..kyyryk|.kkkkkk..kkkkkk",
galocha:"..kkkkkk|..kgwggk|..kggggk|..kgwggk|..kggggk|..kgwggk|..kggggk|..kgwggk|..kggggkkkk|..kgwgggggkkk|..kggggggggggk|..kggggggggggk|..kkkkkkkkkkkkk|..kgggkkkkgggk|..kkkk....kkk",
gravata:"....kkkkkkkk|....krrrrrrk|.....krrrrk|......kkkk|......krrk|.....krrrrk|.....kwrrrk|....krrwrrrk|....krrrwrrk|...kwrrrrwrrk|...krwrrrrwrk|...krrwrrrrrk|....krrwrrk|.....krrrk|......krk|.......k",
feliz:"....kkkkkkkk|...kggggggggk|..kggggggggggk|.kgggggggggggk|.kggkkggggkkggk|.kggkkggggkkggk|.kggggggggggggk|.kggggggggggggk|.kgkgggggggkggk|.kggkgggggkgggk|.kgggkkkkkggggk|..kggggggggggk|...kggggggggk|....kkkkkkkk",
neutro:".kkkkkkkkkkkkkk|.kyyyyyyyyyyyyk|.kyyyyyyyyyyyyk|.kyyyyyyyyyyyyk|.kyykkyyyykkyyk|.kyykkyyyykkyyk|.kyyyyyyyyyyyyk|.kyyyyyyyyyyyyk|.kyyyyyyyyyyyyk|.kyykkkkkkkkyyk|.kyyyyyyyyyyyyk|.kyyyyyyyyyyyyk|.kyyyyyyyyyyyyk|.kkkkkkkkkkkkkk",
bravo:"kk............kk|kdkk........kkdk|kdddkkkkkkkkdddk|.kddddddddddddk|.kdwwddddddwwdk|.kddwwddddwwddk|.kdddwddddwdddk|.kddddddddddddk|.kddddwwwwddddk|.kdddwddddwdddk|.kddwddddddwddk|..kddddddddddk|...kkkkkkkkkk",
martelo:"||...kkkkkkkkk|..kmmmmmmmmmk|..kmmmmmmmmmmk|..kmmmmmmmmmk|...kkkkttkkkk|......ktk|......ktk|......ktk|......ktk|......ktk|......ktk|......kkk",
torneira:"|......kkkkk|.......kyk|...kkkkkykkkk|...kyyyyyyyyyk|...kyyyyyyyyyyk|...kkkkkkkkyyyk|...........kyyk|...........kkkk||............b|...........bbb|...........blb|............b",
pano:"..........kkk|.........ktk|........ktk|.......ktk|......ktk|.....ktk|....kgggk|...kgggggk|..kwmwmwmwk|..kwmwmwmwk|.kwmwmwmwmwk|.kwmwmwmwmwk|.kmwmwmwmwmk|.kkkkkkkkkkk",
tanque:"......kk|......kyk|......kykk|kkkkkkkkkkkkkkkk|klllwllllwllllmk|kllllllllllllmmk|kkkkkkkkkkkkkkkk|.kgwggwggwggwgk|.kgwggwggwggwgk|.kgggggggggggk|.kgwggwggwggwgk|.kkkkkkkkkkkkkk",
lenha:"|||.....kkkkkk|....kttttttk|...kyokttttttk|...koykkkkkkkk|..kkkkkkkkkkkkk|.kyokttttkyoktttk|.koykttttkoyktttk|..kkkkkkkkkkkkkk",
balde:"||....kkkkkkk|...k.......k|..k.........k|..k.........k|.kkkkkkkkkkkkk|.kllllwlllllbk|.kkkkkkkkkkkkk|..ktttttttttk|..kmmmmmmmmmk|..ktttttttttk|...ktttttttk|...kmmmmmmmk|...ktttttttk|...kkkkkkkkk",
calendario:"|...kk....kk|.kkkkkkkkkkkkkk|.krrrrrrrrrrrrk|.krrrrrrrrrrrrk|.kkkkkkkkkkkkkk|.kwwwwwwwwwwwwk|.kwbbwbbwbbwbwk|.kwwwwwwwwwwwwk|.kwbbwbbwrrwbwk|.kwwwwwwwwwwwwk|.kwbbwbbwbbwwwk|.kkkkkkkkkkkkkk"
};
const icon = (id, size = 32) => `<svg aria-hidden="true" width="${size}" height="${size}" viewBox="0 0 16 16" shape-rendering="crispEdges" style="flex:none;vertical-align:middle">${ICONS[id].split("|").map((r, y) => [...r].map((c, x) => INK[c] ? `<path fill="${INK[c]}" d="M${x} ${y}h1v1h-1z"/>` : "").join("")).join("")}</svg>`;
