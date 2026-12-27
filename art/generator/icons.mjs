// Exporta os ícones de design/prototypes/icones.js em PNG de 16 x 16, para o jogo usar
// os mesmos desenhos aprovados. Uso: node art/generator/icons.mjs
import {readFileSync, writeFileSync} from "node:fs";
import {crc32, deflateSync} from "node:zlib";

const root = new URL("../../", import.meta.url);
const source = readFileSync(new URL("design/prototypes/icones.js", root), "utf8");
const {INK, ICONS} = new Function(source + "; return {INK, ICONS};")();

const chunk = (type, data) => {
  const body = Buffer.concat([Buffer.from(type), data]);
  const out = Buffer.alloc(body.length + 8);
  out.writeUInt32BE(data.length);
  body.copy(out, 4);
  out.writeUInt32BE(crc32(body), body.length + 4);
  return out;
};
const HEADER = Buffer.from([0, 0, 0, 16, 0, 0, 0, 16, 8, 6, 0, 0, 0]);

for (const [id, drawing] of Object.entries(ICONS)) {
  const rows = drawing.split("|");
  // Cada linha do PNG começa com um byte de filtro, aqui sempre zero. O que passar de
  // 16 colunas ou linhas fica de fora, como no protótipo.
  const raw = Buffer.alloc(16 * (1 + 16 * 4));
  rows.slice(0, 16).forEach((row, y) => [...row].slice(0, 16).forEach((letter, x) => {
    if (INK[letter]) Buffer.from(INK[letter].slice(1) + "ff", "hex").copy(raw, y * 65 + 1 + x * 4);
  }));
  const png = Buffer.concat([Buffer.from("89504e470d0a1a0a", "hex"), chunk("IHDR", HEADER), chunk("IDAT", deflateSync(raw)), chunk("IEND", Buffer.alloc(0))]);
  writeFileSync(new URL(`assets/ui/icons/${id}.png`, root), png);
}
