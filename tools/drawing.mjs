// Draws docs/at-work.svg, the places with their lines on the move, and docs/nameplates.svg, the same over nameplates.
// ICONS is a folder with the game's icons as .tga; ImageMagick makes them small.
//
//   ICONS="C:/.../Interface/Icons" node tools/drawing.mjs
import { execFileSync } from "node:child_process";
import { writeFileSync } from "node:fs";

const ROUND = 7; // the seconds until it starts again
const icon = (name) => {
    const args = [`${process.env.ICONS}/${name}.tga`, "-gravity", "center", "-crop", "84%x84%+0+0", "+repage", "-resize", "40x40", "-quality", "80", "webp:-"];
    return `data:image/webp;base64,${execFileSync("magick", args).toString("base64")}`;
};
const icons = {
    sword: icon("INV_Sword_04"),
    fire: icon("Spell_Fire_FlameBolt"),
    heal: icon("Spell_Holy_FlashHeal"),
    freedom: icon("Spell_Holy_SealOfValor"),
};
const percent = (seconds) => `${((seconds / ROUND) * 100).toFixed(2)}%`;

// places: where a line starts, how far it goes, its title and, when not above it, where that stands.
// lines: place, when, text, colour, size, icon, what is special.
function draw({ out, label, top, width, height, places, lines, behind }) {
    const moves = Object.entries(places).map(([name, { go }]) => `
@keyframes ${name}{0%{transform:translateY(0);opacity:1}${percent(1.8)}{opacity:1}${percent(2.2)}{transform:translateY(${go}px);opacity:0}100%{transform:translateY(${go}px);opacity:0}}`).join("");
    const drawn = lines.map(([place, at, text, color, size, art, special]) => {
        const { x, y } = places[place];
        const wide = text.length * size * 0.56;
        const image = art ? `<rect x="${-wide / 2 - size - 6}" y="${-size + 3}" width="${size + 2}" height="${size + 2}"/><image x="${-wide / 2 - size - 5}" y="${-size + 4}" width="${size}" height="${size}" href="${icons[art]}"/>` : "";
        const inner = `<g class="${special ?? ""}" style="animation-delay:${at}s"><text font-size="${size}" fill="${color}">${text}</text>${image}</g>`;
        return `<g transform="translate(${x} ${y})"><g class="line" style="animation-name:${place};animation-delay:${at}s">${inner}</g></g>`;
    }).join("\n");
    const titles = Object.values(places).filter(({ title }) => title).map(({ x, go, title, y, titleY }) =>
        `<text class="title" x="${x}" y="${titleY ?? Math.min(y, y + go) - 34}">${title}</text>`).join("");
    writeFileSync(out, `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 ${top} ${width} ${height}" role="img" aria-label="${label}">
<style>
text{font-family:"Arial Narrow",Arial,sans-serif;font-weight:700;text-anchor:middle;paint-order:stroke;stroke:#000;stroke-width:3px;stroke-linejoin:round}
.title{font-size:13px;font-weight:400;fill:#8b93a7;stroke:none}
.line{opacity:0;animation:${ROUND}s linear infinite}
.dim{opacity:.45}
.dies{animation:dies ${ROUND}s linear infinite}
.crit{animation:crit ${ROUND}s infinite both}
.wallop{animation:wallop ${ROUND}s infinite both}${moves}
@keyframes dies{0%,${percent(3.6)}{opacity:1}${percent(3.8)},96%{opacity:0}100%{opacity:1}}
@keyframes crit{0%{transform:scale(.3)}3%{transform:scale(1.15)}5%{transform:scale(.95)}7%,100%{transform:scale(1)}}
@keyframes wallop{0%{transform:scale(1)}2%{transform:scale(.9) rotate(-4deg)}4%{transform:scale(1.15) rotate(4deg)}6%{transform:scale(1.15) rotate(-4deg)}8%,100%{transform:scale(1)}}
</style>
<rect y="${top}" width="${width}" height="${height}" rx="10" fill="#1a1d26"/>
${behind}
${titles}
${drawn}
</svg>
`);
}

const figure = (x, y, color) => `<g fill="${color}" transform="translate(${x} ${y})"><circle r="17"/><path d="M-32 100c0-52 10-78 32-78s32 26 32 78z"/></g>`;

draw({
    out: "docs/at-work.svg",
    label: "Numbers going up on the right for what you deal, down on the left for what you take, heals and buffs above your character, and the killing blow on it",
    top: -96,
    width: 720,
    height: 426,
    behind: figure(360, 196, "#343a4d"),
    places: {
        dealt: { x: 590, y: 262, go: -160, title: "What you deal" },
        taken: { x: 130, y: 82, go: 160, title: "What you take" },
        heals: { x: 360, y: 150, go: -90, title: "Heals" },
        kills: { x: 360, y: 250, go: 0, title: "Killing blows", titleY: 318 },
        auras: { x: 360, y: 0, go: -38, title: "Buffs and debuffs in combat" },
    },
    lines: [
        ["dealt", 0.0, "143", "#fff", 22, "sword"],
        ["taken", 0.4, "-87", "#ff4033", 20],
        ["auras", 0.6, "Blessing of Freedom", "#8ce6ff", 18, "freedom"],
        ["dealt", 0.8, "612", "#ff8000", 33, "fire", "crit"],
        ["heals", 1.2, "+240", "#4dff4d", 18, "heal"],
        ["dealt", 1.7, "Dodge", "#bfbfbf", 18, "sword"],
        ["taken", 2.0, "Parry", "#bfbfbf", 16],
        ["dealt", 2.4, "114 x3", "#4dd94d", 22],
        ["dealt", 3.0, "95", "#b380ff", 22, null, "dim"],
        ["taken", 3.2, "-204", "#66ccff", 30, null, "crit"],
        ["auras", 3.4, "Hamstring", "#ff73bf", 18],
        ["dealt", 3.8, "2,380", "#fff", 46, "sword", "wallop"],
        ["kills", 3.9, "2,380 ☠ K.O.","#ffd100", 36, "sword", "wallop"],
        ["heals", 4.1, "+377", "#4dff4d", 27, "heal", "crit"],
    ],
});

const plate = (x, full, kind) => `<g class="${kind}"><rect x="${x - 61}" y="149" width="122" height="14"/><rect x="${x - 60}" y="150" width="${120 * full}" height="12" fill="#c0392b"/>${figure(x, 196, "#3d3036")}</g>`;

draw({
    out: "docs/nameplates.svg",
    label: "Numbers going up from the nameplates of two enemies. One dies and its nameplate goes; its last number stays, and shows in the middle too",
    top: 0,
    width: 720,
    height: 300,
    behind: plate(140, 0.8, "") + plate(360, 0.3, "dies"),
    places: {
        left: { x: 140, y: 140, go: -90 },
        right: { x: 360, y: 140, go: -90 },
        kills: { x: 590, y: 160, go: 0, title: "Killing blows, in the middle", titleY: 104 },
    },
    lines: [
        ["left", 0.0, "143", "#fff", 22, "sword"],
        ["right", 0.4, "151", "#fff", 22, "sword"],
        ["left", 1.4, "38", "#4dd94d", 22],
        ["right", 2.0, "Dodge", "#bfbfbf", 18, "sword"],
        ["left", 2.8, "Parry", "#bfbfbf", 18, "sword"],
        ["right", 3.6, "612", "#ff8000", 33, "fire", "crit"],
        ["kills", 3.7, "612 ☠ K.O.","#ffd100", 36, "fire", "wallop"],
        ["left", 4.6, "139", "#fff", 22, "sword"],
    ],
});
