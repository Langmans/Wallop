// Writes Core/SweepSpells.lua: the class spells whose damage lands on several enemies at once, with their school. Left out
// are those that fly or tick, as their hits come later than the cast.
//
// Reads the newest build of ../.spelldata/wowf that has each table. After a patch, from the repository:
//
//   node tools/sweeps.mjs
import { existsSync, readdirSync, readFileSync, writeFileSync } from "node:fs";

const FROM = "../.spelldata/wowf";
const CLASS = "7"; // SkillLineCategory
const DAMAGE = new Set(["2", "9", "17", "31", "58", "121"]); // SpellEffect.Effect: of a school, a leech, and a weapon's
const AREAS = new Set(["15", "16", "24", "53", "54", "104"]); // ImplicitTarget: the enemies around a place, or in a cone

const number = (build) => build.split(".").at(-1);
const builds = readdirSync(FROM).sort((a, b) => number(b) - number(a));

function* read(table) {
    const build = builds.find((name) => existsSync(`${FROM}/${name}/${table}.csv`));
    const [head, ...lines] = readFileSync(`${FROM}/${build}/${table}.csv`, "utf8").split(/\r?\n/).filter(Boolean);
    const names = head.split(",");
    for (const line of lines) {
        const values = [...line.matchAll(/("(?:[^"]|"")*"|[^,]*)(?:,|$)/g)].map(([, value]) => value.replace(/^"|"$/g, "").replace(/""/g, '"'));
        yield Object.fromEntries(names.map((name, index) => [name, values[index]]));
    }
}

const lines = new Set([...read("SkillLine")].filter((line) => line.CategoryID === CLASS).map((line) => line.ID));
const known = new Set([...read("SkillLineAbility")].filter((row) => lines.has(row.SkillLine)).map((row) => row.Spell));
const wide = new Set([...read("SpellEffect")].filter((row) => known.has(row.SpellID) && DAMAGE.has(row.Effect)
    && (Number(row.EffectChainTargets) > 1 || AREAS.has(row.ImplicitTarget_0) || AREAS.has(row.ImplicitTarget_1))).map((row) => row.SpellID));
const names = new Map([...read("SpellName")].filter((row) => wide.has(row.ID)).map((row) => [row.ID, row.Name_lang]));
const schools = new Map([...read("SpellMisc")].filter((row) => wide.has(row.SpellID) && Number(row.Speed) === 0).map((row) => [row.SpellID, row.SchoolMask]));

const spells = [...schools].sort(([a], [b]) => names.get(a).localeCompare(names.get(b)) || a - b);
writeFileSync("Core/SweepSpells.lua", `local _, ns = ...

-- Made by tools/sweeps.mjs. The class spells whose damage lands on several enemies at once, by ID: their school.

---@type Addon
local Addon = ns

---@type table<number, number>
Addon.SWEEP_SPELLS = {
${spells.map(([id, school]) => `    [${id}] = ${school}, -- ${names.get(id)}`).join("\n")}
}
`);
console.log(`${spells.length} spells: ${[...new Set(spells.map(([id]) => names.get(id)))].join(", ")}`);
