// usage: node tests/timing.mjs
import { readFileSync } from "node:fs";

const source = readFileSync(new URL("../core/timing.js", import.meta.url), "utf8").replace(".pragma library", "");
const { gap, late } = new Function(source + "; return { gap, late };")();

let good = 0, bad = 0;
function near(got, wanted, what) {
    if (got === wanted || got !== null && wanted !== null && Math.abs(got - wanted) < 0.001)
        return good++;
    bad++;
    console.log(`FAIL ${what}: got ${got}, wanted ${wanted}`);
}

const words = ["Somewhere a door", "is left ajar", "and all the rain", "comes walking in", "to sit with me", "until the morning", "until the morning"];
const song = (by, change = (t, i) => t) => words.map((x, i) => ({ t: change(10 + i * 4, i) + by, x }));
const from = (source, by, change) => ({ source, lines: song(by, change) });
const other = (by, change) => from("other", by, change);

near(gap(song(0), song(0)), 0, "the same");
near(gap(song(0), song(1.5)), 1.5, "later");
near(gap(song(0), song(0).map(l => ({ t: l.t, x: l.x.toUpperCase() + "!" }))), 0, "other spelling");
near(gap(song(0), song(0).slice(0, 3)), null, "too few lines");
near(gap(song(0), song(0, (t, i) => t * 1.4)), null, "another recording");
near(gap(song(0), words.map((x, i) => ({ t: i, x: "la " + i + " " + i * 7 }))), null, "another text");
near(gap([], song(0)), null, "nothing");
near(gap(["春の雨が降る", "窓の向こうで", "君を待ってる", "朝が来るまで", "静かな部屋で"].map((x, i) => ({ t: i * 3, x })), ["春の雨が降る", "窓の向こうで", "君を待ってる", "朝が来るまで", "静かな部屋で"].map((x, i) => ({ t: i * 3 + 0.5, x }))), 0.5, "Japanese");

near(late("mine", song(0), []), 0, "nobody to ask");
near(late("mine", song(0), [other(2)]), 0, "one against one");
near(late("mine", song(0), [other(1), other(1.1)]), -1.1, "two agree that it comes later");
near(late("mine", song(0), [other(-1), other(-1.1)]), 1, "two agree that it comes earlier");
near(late("mine", song(0), [other(0.05), other(1), other(1.1)]), 0, "two against two");
near(late("mine", song(0), [other(0.05), other(1), other(1.1), other(1.2)]), -1.1, "three against two");
near(late("mine", song(0), [other(2), other(-3)]), 0, "no agreement");
near(late("mine", song(0), [other(0.05), other(0.1)]), 0, "close enough");
near(late("kugou", song(0), []), 0.23, "a source that is always late");
near(late("kugou", song(0), [other(-0.23), other(-0.2)]), 0.23, "as late as usual");
near(late("kugou", song(0), [other(0.6), other(0.65)]), -0.65, "for once too early");
near(late("mine", song(0), [from("kugou", 0.23), other(0)]), 0, "a late one agrees");

console.log(`${good} passed, ${bad} failed`);
process.exit(bad ? 1 : 0);
