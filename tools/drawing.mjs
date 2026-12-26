// Draws docs/at-work.svg: the three places with their lines on the move. ICONS is a folder with the game's icons as
// .tga; ImageMagick makes them small.
//
//   ICONS="C:/.../Interface/Icons" node tools/drawing.mjs
import { execFileSync } from "node:child_process";
import { writeFileSync } from "node:fs";

const W = 720, H = 330, ROUND = 7; // the size, and the seconds until it starts again
const icon = (name) => {
    const args = [`${process.env.ICONS}/${name}.tga`, "-gravity", "center", "-crop", "84%x84%+0+0", "+repage", "-resize", "40x40", "-quality", "80", "webp:-"];
    return `data:image/webp;base64,${execFileSync("magick", args).toString("base64")}`;
};
const icons = { sword: icon("INV_Sword_04"), fire: icon("Spell_Fire_FlameBolt"), heal: icon("Spell_Holy_FlashHeal") };

// place, when, text, colour, size, icon, what is special
const lines = [
    ["dealt", 0.0, "143", "#fff", 22, "sword"],
    ["taken", 0.4, "-87", "#ff4033", 20],
    ["dealt", 0.8, "612", "#ff8000", 33, "fire", "crit"],
    ["heals", 1.2, "+240", "#4dff4d", 18, "heal"],
    ["dealt", 1.7, "Dodge", "#bfbfbf", 18, "sword"],
    ["taken", 2.0, "Parry", "#bfbfbf", 16],
    ["dealt", 2.4, "114 x3", "#4dd94d", 22],
    ["dealt", 3.0, "95", "#b380ff", 22, null, "dim"],
    ["taken", 3.2, "-204", "#66ccff", 30, null, "crit"],
    ["dealt", 3.8, "2,380", "#fff", 46, "sword", "wallop"],
    ["heals", 4.1, "+377", "#4dff4d", 27, "heal", "crit"],
];
const places = {
    dealt: { x: 540, y: 262, go: -160, title: "What you deal" },
    taken: { x: 180, y: 82, go: 160, title: "What you take" },
    heals: { x: 360, y: 150, go: -90, title: "Heals" },
};

const percent = (seconds) => `${((seconds / ROUND) * 100).toFixed(2)}%`;
const moves = Object.entries(places).map(([name, { go }]) => `
@keyframes ${name}{0%{transform:translateY(0);opacity:1}${percent(1.8)}{opacity:1}${percent(2.2)}{transform:translateY(${go}px);opacity:0}100%{transform:translateY(${go}px);opacity:0}}`).join("");

const drawn = lines.map(([place, at, text, color, size, art, special]) => {
    const { x, y } = places[place];
    const wide = text.length * size * 0.56;
    const image = art ? `<rect x="${-wide / 2 - size - 6}" y="${-size + 3}" width="${size + 2}" height="${size + 2}"/><image x="${-wide / 2 - size - 5}" y="${-size + 4}" width="${size}" height="${size}" href="${icons[art]}"/>` : "";
    const inner = `<g class="${special ?? ""}" style="animation-delay:${at}s"><text font-size="${size}" fill="${color}">${text}</text>${image}</g>`;
    return `<g transform="translate(${x} ${y})"><g class="line" style="animation-name:${place};animation-delay:${at}s">${inner}</g></g>`;
}).join("\n");

const titles = Object.values(places).map(({ x, go, title, y }) => {
    const top = Math.min(y, y + go) - 34;
    return `<text class="title" x="${x}" y="${top}">${title}</text>`;
}).join("");

writeFileSync("docs/at-work.svg", `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${W} ${H}" role="img" aria-label="Numbers going up on the right for what you deal, down on the left for what you take, and heals above your character">
<style>
text{font-family:"Arial Narrow",Arial,sans-serif;font-weight:700;text-anchor:middle;paint-order:stroke;stroke:#000;stroke-width:3px;stroke-linejoin:round}
.title{font-size:13px;font-weight:400;fill:#8b93a7;stroke:none}
.line{opacity:0;animation:${ROUND}s linear infinite}
.dim{opacity:.45}
.crit{animation:crit ${ROUND}s infinite both}
.wallop{animation:wallop ${ROUND}s infinite both}${moves}
@keyframes crit{0%{transform:scale(.3)}3%{transform:scale(1.15)}5%{transform:scale(.95)}7%,100%{transform:scale(1)}}
@keyframes wallop{0%{transform:scale(1)}2%{transform:scale(.9) rotate(-4deg)}4%{transform:scale(1.15) rotate(4deg)}6%{transform:scale(1.15) rotate(-4deg)}8%,100%{transform:scale(1)}}
</style>
<rect width="${W}" height="${H}" rx="10" fill="#1a1d26"/>
<g fill="#343a4d"><circle cx="360" cy="196" r="17"/><path d="M328 296c0-52 10-78 32-78s32 26 32 78z"/></g>
${titles}
${drawn}
</svg>
`);
