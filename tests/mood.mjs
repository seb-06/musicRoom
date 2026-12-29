import { readFileSync } from "node:fs";

const read = file => readFileSync(new URL(file, import.meta.url), "utf8").replace(".pragma library", "");
const load = (file, ...names) => new Function(read(file) + `; return { ${names.join(", ")} };`)();
const { choose, guess, STYLES, VIEWS } = load("../core/mood.js", "choose", "guess", "STYLES", "VIEWS");
const { toLch } = load("../scene/palette.js", "toLch");
const layers = load("../assets/layers.js", "data").data.layers;
let good = 0, bad = 0;
function same(got, want, what) {
    if (JSON.stringify(got) === JSON.stringify(want))
        good++;
    else {
        bad++;
        console.log(`FAIL ${what}: got ${JSON.stringify(got)}, wanted ${JSON.stringify(want)}`);
    }
}
// a cover as 64 equal shares of its colours
const cover = parts => parts.flatMap(([n, hex]) => Array(n).fill(hex)).map(hex => toLch({ r: parseInt(hex.slice(1, 3), 16) / 255, g: parseInt(hex.slice(3, 5), 16) / 255, b: parseInt(hex.slice(5, 7), 16) / 255 }));
const pick = parts => choose(cover(parts));
const among = (got, list, what) => same(list.includes(got), true, `${what} (${got})`);

const schema = read("../config/schema.lua"), options = key => schema.match(new RegExp(`pick\\('${key}', ([^)]*)\\)`))[1].split(", ").map(o => o.slice(1, -1));
same(Object.keys(STYLES).filter(s => !options("style").includes(s)), [], "every style can be set");
same(Object.keys(VIEWS).sort(), options("view").filter(v => v !== "album").sort(), "every view can be picked");
same(Object.keys(VIEWS).sort(), Object.keys(layers).filter(n => n.startsWith("view-")).map(n => n.slice(5)).sort(), "every painted view can be picked");

const night = pick([[50, "#0a0a0c"], [10, "#16161a"], [4, "#e8e4da"]]), sea = pick([[40, "#2f86c8"], [14, "#7cc4ea"], [10, "#f4f7fa"]]), sand = pick([[30, "#d9a566"], [20, "#c4834a"], [14, "#efd3a2"]]), pink = pick([[30, "#e85a8a"], [20, "#f7a6c0"], [14, "#fbeef2"]]);
among(night.style, ["twotone", "woodcut"], "black and white");
among(night.view, ["city", "lake"], "a dark cover");
same(sea.view, "coast", "a bright blue cover");
same(sand.view, "desert", "a sandy cover");
same(pink.view, "japan", "a pink cover");
for (const m of [night, sea, sand, pink])
    same([typeof m.styleWhy, typeof m.viewWhy, m.styleWhy.length > 0, m.viewWhy.length > 0], ["string", "string", true, true], "gives a reason");
same(pick([[50, "#0a0a0c"], [10, "#16161a"], [4, "#e8e4da"]]), night, "always the same for one cover");
same(choose([]), null, "nothing to read");
same(guess("a"), guess("a"), "a guess stays");
among(guess("anything").view, Object.keys(VIEWS), "a guess exists");
same(new Set(Array.from({ length: 60 }, (_, i) => guess("album " + i).view)).size, Object.keys(VIEWS).length, "guesses use every view");
console.log(`${good} passed, ${bad} failed`);
process.exit(bad ? 1 : 0);
