// Draws docs/moves-in.svg and docs/moves-attention.svg: every move a crit or a wallop can come in with, over and over.
// The keyframes are LibAnimate's own, with the distance and the smoothing LibComeAlive gives them in the game.
//
//   node tools/moves.mjs
import { readFileSync, writeFileSync } from "node:fs";

const SECONDS = 0.5; // that a move takes, as in Core/Punch.lua
const ROUND = 2.5; // the seconds until it starts again
const alive = readFileSync("Libs/LibComeAlive-1.0/LibComeAlive-1.0.lua", "utf8");
const FARTHEST = Number(alive.match(/^local FARTHEST = ([\d.]+)/m)[1]);
const TILE = { w: 176, h: 104 }, ACROSS = 4;

const smooth = (easing) => {
    if (!easing) return "linear";
    if (easing.startsWith("{")) {
        const [, from, , to] = easing.match(/[\d.-]+/g).map(Number);
        return to > from ? "ease-out" : "ease-in";
    }
    return easing.startsWith('"easeInOut') ? "ease-in-out" : easing.startsWith('"easeIn') ? "ease-in" : easing.startsWith('"easeOut') ? "ease-out" : "linear";
};
const value = (step, key, usual) => Number(step.match(new RegExp(`${key} = (-?[\\d.]+)`))?.[1] ?? usual);

const code = readFileSync("Libs/LibAnimate/Animations.lua", "utf8");
const moves = [...code.matchAll(/lib:RegisterAnimation\("(\w+)", \{([\s\S]*?)\n\}\)/g)].map(([, name, body]) => {
    const distance = Math.min(Number(body.match(/defaultDistance = ([\d.]+)/)?.[1] ?? 0), FARTHEST);
    const steps = body.split("\n").filter((line) => line.includes("progress =")).map((step) => ({
        at: value(step, "progress", 0),
        x: value(step, "translateX", 0) * distance,
        y: -value(step, "translateY", 0) * distance,
        scale: value(step, "scale", 1),
        alpha: value(step, "alpha", 1),
        easing: smooth(step.match(/easing = (\{[^}]*\}|"\w+")/)?.[1]),
    }));
    return { name, type: body.match(/type = "(\w+)"/)[1], steps };
});

const title = (name) => name.replace(/[A-Z]/g, (letter) => ` ${letter.toLowerCase()}`).replace(/^./, (letter) => letter.toUpperCase());

const ofType = (type) => moves.filter((move) => move.type === type).sort((a, b) => a.name.localeCompare(b.name));
const keyframes = (chosen) => chosen.map(({ name, steps }) => {
    const parts = steps.map(({ at, x, y, scale, alpha, easing }) =>
        `${(at * SECONDS / ROUND * 100).toFixed(2)}%{transform:translate(${x.toFixed(1)}px,${y.toFixed(1)}px) scale(${scale});opacity:${alpha};animation-timing-function:${easing}}`);
    // It stands for a while, and is gone before it comes again.
    return `@keyframes ${name}{${parts.join("")}80%{transform:none;opacity:1}88%,100%{transform:none;opacity:0}}`;
}).join("\n");

function draw(out, type, label) {
    const chosen = ofType(type);
    const frames = keyframes(chosen);
    const tiles = chosen.map(({ name }, index) => {
        const column = index % ACROSS, row = Math.floor(index / ACROSS);
        return `<svg x="${column * TILE.w}" y="${row * TILE.h}" width="${TILE.w}" height="${TILE.h}"><rect class="tile" x="4" y="4" width="${TILE.w - 8}" height="${TILE.h - 8}" rx="6"/><g transform="translate(${TILE.w / 2} 52)"><text class="hit" style="animation-name:${name}">1,234</text></g><text class="title" x="${TILE.w / 2}" y="${TILE.h - 13}">${title(name)}</text></svg>`;
    }).join("\n");
    const width = ACROSS * TILE.w, height = Math.ceil(chosen.length / ACROSS) * TILE.h;
    writeFileSync(out, `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${width} ${height}" role="img" aria-label="${label}">
<style>
text{font-family:"Arial Narrow",Arial,sans-serif;text-anchor:middle}
.tile{fill:#232734}
.title{font-size:13px;fill:#a9b1c4}
.hit{font-size:32px;font-weight:700;fill:#ff8000;paint-order:stroke;stroke:#000;stroke-width:3px;stroke-linejoin:round;transform-box:fill-box;transform-origin:center;animation:${ROUND}s linear infinite}
${frames}
</style>
<rect width="${width}" height="${height}" rx="10" fill="#1a1d26"/>
${tiles}
</svg>
`);
    return chosen.length;
}

const count = draw("docs/moves-in.svg", "entrance", "Every way a number can come in, each with its name, over and over")
    + draw("docs/moves-attention.svg", "attention", "Every way a number can call for attention, each with its name, over and over");
console.log(`${count} moves`);

// docs/moves.svg shows one move for a crit and one for a wallop, by what follows the #: moves.svg#fadeIn-tada, or one of
// the two alone. The site makes dropdowns of the lines of links in the README, which this prints.
const crits = ofType("entrance"), wallops = ofType("attention");
const first = (chosen, name) => [chosen.find((move) => move.name === name), ...chosen.filter((move) => move.name !== name)];
const ways = [...crits, ...wallops].map(({ name }) => name).concat(crits.flatMap((crit) => wallops.map((wallop) => `${crit.name}-${wallop.name}`)));
writeFileSync("docs/moves.svg", `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 704 200" role="img" aria-label="A crit and a wallop that come in, over and over, each with the move chosen for it">
<style>
text{font-family:"Arial Narrow",Arial,sans-serif;text-anchor:middle}
.tile{fill:#232734}
.title{font-size:15px;fill:#a9b1c4}
.hit{font-weight:700;paint-order:stroke;stroke:#000;stroke-width:3px;stroke-linejoin:round;transform-box:fill-box;transform-origin:center;animation:${ROUND}s linear infinite}
.scene{--crit:bounceIn;--wallop:tada}
${crits.map(({ name }) => `:is(#${name},[id^=${name}-]):target~.scene{--crit:${name}}`).join("")}
${wallops.map(({ name }) => `:is(#${name},[id$=-${name}]):target~.scene{--wallop:${name}}`).join("")}
${keyframes([...crits, ...wallops])}
</style>
${ways.map((way) => `<g id="${way}"/>`).join("")}
<g class="scene">
<rect width="704" height="200" rx="10" fill="#1a1d26"/>
<rect class="tile" x="10" y="10" width="337" height="180" rx="6"/><rect class="tile" x="357" y="10" width="337" height="180" rx="6"/>
<g transform="translate(178 104)"><text class="hit" style="animation-name:var(--crit)" font-size="46" fill="#ff8000">612</text></g>
<g transform="translate(526 108)"><text class="hit" style="animation-name:var(--wallop)" font-size="62" fill="#fff">2,380</text></g>
<text class="title" x="178" y="172">A crit</text><text class="title" x="526" y="172">A wallop</text>
</g>
</svg>
`);
const links = (chosen) => chosen.map(({ name }) => `[${title(name)}](docs/moves.svg#${name})`).join(" · ");
console.log(`\nA crit comes in with: ${links(first(crits, "bounceIn"))}\n\nA wallop comes in with: ${links(first(wallops, "tada"))}`);
