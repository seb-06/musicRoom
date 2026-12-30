// usage: node tests/lyrics.mjs
import { readFileSync } from "node:fs";

const source = readFileSync(new URL("../core/lyrics.js", import.meta.url), "utf8").replace(".pragma library", "");
const { stamped, timed, read, plain, best } = new Function(source + "; return { stamped, timed, read, plain, best };")();

let good = 0, bad = 0;
function same(got, wanted, what) {
    if (JSON.stringify(got) === JSON.stringify(wanted))
        return good++;
    bad++;
    console.log(`FAIL ${what}: got ${JSON.stringify(got)}, wanted ${JSON.stringify(wanted)}`);
}
const short = lines => lines.map(l => [l.t, l.x]);

same(short(stamped("[ar:Somebody]\n[00:01.50] One\n[01:02.25]Two\r\n[00:30]\n")), [[1.5, "One"], [30, ""], [62.25, "Two"]], "stamps");
same(short(stamped("[00:10.00][00:20.00] Again")), [[10, "Again"], [20, "Again"]], "one line, two times");
same(short(stamped("[offset:500]\n[00:01.50] One")), [[1, "One"]], "offset");
same(short(stamped("[00:01.00] <00:01.00> Word <00:01.50> by word")), [[1, "Word by word"]], "word stamps");
same(short(stamped("Only words\nno times")), [], "no times");
same(stamped(undefined), [], "nothing at all");

const file = `version: '1.0'
metadata:
  title: 'lines: a trap'
lines:
- text: I can't, she said
  start_ms: 1000
  end_ms: 2000
  words:
  - text: 'I '
    start_ms: 1000
  - text: 'can''t, '
    start_ms: 1200
    end_ms: 1300
  - text: she said
    start_ms: 1500
- text: 'No: words'
  start_ms: 3000
- text: "Caf\\u00e9"
  start_ms: 2500
  words: []
- text: Not all there
  start_ms: 4000
  words:
  - text: 'Not '
    start_ms: 4000
plain: |
  - text: no line
    start_ms: 1
`;
const lines = timed(file);
same(short(lines), [[1, "I can't, she said"], [2.5, "Café"], [3, "No: words"], [4, "Not all there"]], "word file");
same(lines[0].parts[0].w, [{ x: "I ", t: 1 }, { x: "can't, ", t: 1.2 }, { x: "she said", t: 1.5 }], "words");
same(lines[3].parts[0].w, [], "words that miss something are left out");
same(short(read({ lyricsfile: "", syncedLyrics: "[00:01.00] One" })), [[1, "One"]], "falls back to stamps");
same(read({ instrumental: true, syncedLyrics: "[00:01.00] One" }), [], "instrumental");
same(read(null), [], "not found");

same(["Song (feat. Her)", "Song - Remastered 2011", "Song - 2009 Remaster", "Anti-Hero", "Live", "Song (Part 2)"].map(plain), ["Song", "Song", "Song", "Anti-Hero", "Live", "Song (Part 2)"], "titles");
const found = [{ id: 1, duration: 200, syncedLyrics: "a" }, { id: 2, duration: 211, syncedLyrics: "a" }, { id: 3, duration: 210 }, { id: 4, duration: 209.5, syncedLyrics: "a" }];
same([best(found, { length: 210 })?.id, best(found, { length: 300 }), best({ error: 1 }, { length: 1 })], [4, null, null], "closest length");

// lyrics come from strangers: whatever they are, the answer is quick and small
const since = Date.now();
same([stamped("[00:01.00]".repeat(400000) + "x"), read({ syncedLyrics: "[00:01.00] a\n".repeat(300000) }), read({ lyricsfile: "lines:\n" + "- text: a\n  start_ms: 1\n".repeat(200000) }), stamped(("[1:1]" + " ".repeat(5000) + "\n").repeat(200))].map(l => l.length <= 3000), [true, true, true, true], "far too many lines");
same(plain("(".repeat(100000) + " - ".repeat(50000)).length <= 400, true, "endless title");
same([read({ syncedLyrics: { a: 1 }, lyricsfile: 5 }), read([]), read("x"), read(7)], [[], [], [], []], "wrong types");
same([best([null, 5, "x", {}], { length: 1 })], [null], "wrong entries");
same(Date.now() - since < 3000, true, "quick");

console.log(`${good} passed, ${bad} failed`);
process.exit(bad ? 1 : 0);
