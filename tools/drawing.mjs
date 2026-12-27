// Draws docs/at-work.svg, the places with their lines on the move, and docs/nameplates.svg, the same over nameplates,
// and docs/nameplate-start.svg, choosing where the text starts there.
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
    whirlwind: icon("Ability_Whirlwind"),
    // The debuffs of the example nameplate (Core/Example.lua).
    gouge: icon("Ability_Gouge"),
    pain: icon("Spell_Shadow_ShadowWordPain"),
    immolation: icon("Spell_Fire_Immolation"),
    faerie: icon("Spell_Nature_FaerieFire"),
};
// The letters of a name from one colour to another, as Core/React.lua makes them.
const blend = (name, from, to) => [...name].map((letter, at) =>
    `<tspan fill="rgb(${from.map((part, i) => Math.round(255 * (part + ((to[i] - part) * at) / (name.length - 1)))).join(",")})">${letter}</tspan>`).join("");
const percent = (seconds) => `${((seconds / ROUND) * 100).toFixed(2)}%`;

// places: where a line starts, how far it goes, its title and, when not above it, where that stands.
// lines: place, when, text, colour, size, icon, what is special.
function draw({ out, label, top, width, height, places, lines, behind }) {
    const moves = Object.entries(places).map(([name, { go }]) => `
@keyframes ${name}{0%{transform:translateY(0);opacity:1}${percent(1.8)}{opacity:1}${percent(2.2)}{transform:translateY(${go}px);opacity:0}100%{transform:translateY(${go}px);opacity:0}}`).join("");
    const drawn = lines.map(([place, at, text, color, size, art, special]) => {
        const { x, y } = places[place];
        const wide = text.replace(/<[^>]*>/g, "").length * size * 0.56;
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
    label: "Numbers going up on the right for what you deal, down on the left for what you take, heals and buffs above your character, the killing blow on it, and a Whirlwind on four enemies as one number under it",
    top: -96,
    width: 720,
    height: 514,
    behind: figure(360, 196, "#343a4d"),
    places: {
        dealt: { x: 590, y: 262, go: -160, title: "What you deal" },
        taken: { x: 130, y: 82, go: 160, title: "What you take" },
        heals: { x: 360, y: 150, go: -90, title: "Heals" },
        kills: { x: 360, y: 250, go: 0, title: "Killing blows", titleY: 312 },
        sweeps: { x: 360, y: 372, go: 0, title: "One blow on several", titleY: 400 },
        auras: { x: 360, y: 0, go: -38, title: "Buffs and debuffs in combat" },
    },
    lines: [
        ["dealt", 0.0, "143", "#fff", 22, "sword"],
        ["taken", 0.4, "-87", "#ff4033", 20],
        ["auras", 0.6, "Blessing of Freedom", "#8ce6ff", 18, "freedom"],
        ["dealt", 0.8, "612", "#ff8000", 33, "fire", "crit"],
        ["heals", 1.2, "+240", "#4dff4d", 18, "heal"],
        ["sweeps", 1.4, "Whirlwind 1,830 x4", "#fff", 28, "whirlwind", "wallop"],
        ["dealt", 1.7, `187 ${blend("Shadowflame", [1, 0.5, 0], [0.6, 0.4, 0.9])}`, "#9966e6", 20, null, "crit"],
        ["taken", 2.0, "Parry", "#bfbfbf", 16],
        ["dealt", 2.4, "114 x3", "#4dd94d", 22],
        ["dealt", 3.0, "95", "#9966e6", 22, null, "dim"],
        ["taken", 3.2, "-204", "#66ccff", 30, null, "crit"],
        ["auras", 3.4, "Hamstring", "#ff73bf", 18],
        ["dealt", 3.8, "2,380", "#fff", 46, "sword", "wallop"],
        ["kills", 3.9, "2,380 ☠ K.O.","#ffd100", 36, "sword", "wallop"],
        ["heals", 4.1, "+377 [Uther]", "#4dff4d", 27, null, "crit"],
    ],
});

const WIDE = 132; // a nameplate
// health: when it changes -> how full the bar is from then on.
function plate({ x, name, who, bar, body, health, special = "", target }) {
    const id = `health${x}`;
    const steps = Object.entries(health).map(([at, full], index, all) => {
        const from = `${percent(Number(at))}{transform:scaleX(${full})}`;
        const next = all[index + 1];
        return from + (next ? `${percent(Number(next[0]) - 0.1)}{transform:scaleX(${full})}` : `98%{transform:scaleX(${full})}`);
    }).join("");
    const first = Object.values(health)[0];
    const edge = target ? `<rect x="${x - WIDE / 2 - 3}" y="147" width="${WIDE + 6}" height="20" fill="none" stroke="#fff" stroke-width="2"/>` : "";
    return `<style>@keyframes ${id}{${steps}100%{transform:scaleX(${first})}}</style>
<g class="${special}">${figure(x, 196, body)}${edge}<rect x="${x - WIDE / 2 - 1}" y="149" width="${WIDE + 2}" height="16"/><rect x="${x - WIDE / 2}" y="150" width="${WIDE}" height="14" fill="#333"/><rect x="${x - WIDE / 2}" y="150" width="${WIDE}" height="14" fill="${bar}" style="transform-origin:${x - WIDE / 2}px 0;animation:${id} ${ROUND}s linear infinite"/><text x="${x}" y="142" font-size="14" fill="${bar}">${name}</text></g>
<text class="title" x="${x}" y="318">${who}</text>`;
}

draw({
    out: "docs/nameplates.svg",
    label: "Numbers going up from the nameplates of your target and another enemy, and a heal from that of a friend. The other enemy dies and its nameplate goes; its last number goes on in the place of what you deal, and the killing blow shows over you",
    top: 0,
    width: 800,
    height: 336,
    behind: [
        plate({ x: 110, name: "Defias Pillager", who: "Your target", bar: "#e0523f", body: "#3d3036", target: true, health: { 0: 0.9, 0.1: 0.8, 1.5: 0.74, 4.7: 0.62 } }),
        plate({ x: 300, name: "Defias Looter", who: "Another enemy", bar: "#e0523f", body: "#3d3036", special: "dies", health: { 0: 0.55, 0.5: 0.4, 3.6: 0 } }),
        `${figure(490, 196, "#343a4d")}<text class="title" x="490" y="318">You</text>`,
        plate({ x: 680, name: "Friend", who: "Who you heal", bar: "#4cc24c", body: "#2f3d33", health: { 0: 0.35, 1.0: 0.6, 5.0: 0.95 } }),
    ].join("\n"),
    places: {
        left: { x: 110, y: 120, go: -80 },
        right: { x: 300, y: 120, go: -80 },
        own: { x: 405, y: 280, go: -80, title: "What you deal", titleY: 318 },
        kills: { x: 490, y: 130, go: 0, title: "Killing blows", titleY: 84 },
        friend: { x: 680, y: 120, go: -70 },
    },
    lines: [
        ["left", 0.0, "143", "#fff", 22, "sword"],
        ["right", 0.4, "151", "#fff", 22, "sword"],
        ["friend", 0.9, "+240", "#4dff4d", 18, "heal"],
        ["left", 1.4, "38", "#4dd94d", 22],
        ["right", 2.0, "Dodge", "#bfbfbf", 18, "sword"],
        ["left", 2.8, "Parry", "#bfbfbf", 18, "sword"],
        ["own", 3.7, "612", "#ff8000", 33, "fire", "crit"],
        ["kills", 3.7, "612 ☠ K.O.", "#ffd100", 30, "fire", "wallop"],
        ["left", 4.6, "139", "#fff", 22, "sword"],
        ["friend", 4.9, "+377", "#4dff4d", 27, "heal", "crit"],
    ],
});

// The example nameplate: the handle goes from over the debuffs to above them, and the numbers go along.
const LOW = 176, HIGH = 128, MIDDLE = 210;
const debuffs = ["gouge", "pain", "immolation", "faerie"].map((name, index) =>
    `<rect x="${MIDDLE - 55 + index * 28}" y="136" width="27" height="27"/><image x="${MIDDLE - 54 + index * 28}" y="137" width="25" height="25" href="${icons[name]}"/>`).join("");
draw({
    out: "docs/nameplate-start.svg",
    label: "An example nameplate with four debuffs. Numbers start in the middle of them, until a handle is dragged above the debuffs; from then on the numbers start there",
    top: 0,
    width: 420,
    height: 250,
    behind: `<style>
.handle{animation:handle ${ROUND}s ease-in-out infinite}
@keyframes handle{0%,${percent(2.4)}{transform:translateY(0)}${percent(3.4)},96%{transform:translateY(${HIGH - LOW}px)}100%{transform:translateY(0)}}
</style>
<rect x="${MIDDLE - 84}" y="169" width="168" height="22"/><rect x="${MIDDLE - 83}" y="170" width="166" height="20" fill="#cc3326"/><text x="${MIDDLE}" y="185" font-size="13" fill="#fff">Enemy</text>${debuffs}
<g class="handle"><rect x="${MIDDLE - 75}" y="${LOW - 22}" width="150" height="16" fill-opacity=".8"/><rect x="${MIDDLE - 75}" y="${LOW - 22}" width="150" height="2" fill="#ffd100"/><text x="${MIDDLE}" y="${LOW - 9}" font-size="11" fill="#ffd100">Drag: text starts here</text></g>
<text class="title" x="${MIDDLE}" y="226">The example nameplate</text>`,
    places: {
        low: { x: MIDDLE, y: LOW - 26, go: -80 },
        high: { x: MIDDLE, y: HIGH - 26, go: -80 },
    },
    lines: [
        ["low", 0.0, "143", "#fff", 22, "sword"],
        ["low", 0.7, "151", "#fff", 22, "sword"],
        ["low", 1.4, "38", "#4dd94d", 22],
        ["high", 3.5, "143", "#fff", 22, "sword"],
        ["high", 4.4, "612", "#ff8000", 33, "fire", "crit"],
        ["high", 5.2,"187", "#9966e6", 22],
    ],
});
