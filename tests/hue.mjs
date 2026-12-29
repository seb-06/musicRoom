import { execFileSync } from "node:child_process";
import { chmodSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { fileURLToPath } from "node:url";

const load = (file, ...names) => new Function(readFileSync(new URL(file, import.meta.url), "utf8").replace(".pragma library", "") + `; return { ${names.join(", ")} };`)();
const { point, read, rooms, orders, dress, undress } = load("../core/hue.js", "point", "read", "rooms", "orders", "dress", "undress");
let good = 0, bad = 0;
function same(got, want, what) {
    if (JSON.stringify(got) === JSON.stringify(want))
        good++;
    else {
        bad++;
        console.log(`FAIL ${what}: got ${JSON.stringify(got)}, wanted ${JSON.stringify(want)}`);
    }
}

const gamut = { red: { x: 0.6915, y: 0.3083 }, green: { x: 0.17, y: 0.7 }, blue: { x: 0.1532, y: 0.0475 } };
const id = n => "0000000" + n + "-aaaa-4bbb-8ccc-0123456789ab";
const lamp = (n, room, more = {}) => ({ Id: id(n), Name: "Lamp " + n, Parent: { Name: "Device", Parent: { Name: room } }, HueData: Object.assign({ on: { on: true }, mode: "normal", color: { xy: { x: 0.4573, y: 0.41 }, gamut: gamut }, color_temperature: { mirek: 366, mirek_valid: true }, dynamics: { status: "none" }, effects: { status: "no_effect" } }, more) });
const home = (...lamps) => read(JSON.stringify(lamps));
const red = { r: 0.9, g: 0.2, b: 0.15 }, blue = { r: 0.2, g: 0.35, b: 0.95 }, green = { r: 0.2, g: 0.8, b: 0.3 };
// what the bridge says after the orders were carried out
const after = (lamps, list) => lamps.map(l => {
    const order = list.map(o => o.split(" ")).find(o => o.includes(l.id));
    return !order || !l.on ? l : Object.assign({}, l, { now: order[0] === "xy" ? { x: Number(order[1]), y: Number(order[2]) } : { x: 0.4573, y: 0.41, mirek: Number(order[1]) } });
});

same(point({ r: 1, g: 1, b: 1 }, null), { x: 0.3127, y: 0.329 }, "white");
same(point({ r: 0, g: 0, b: 0 }, gamut), { x: 0.3127, y: 0.329 }, "black has no colour");
same(point({ r: 1, g: 0, b: 0 }, null), { x: 0.6401, y: 0.33 }, "red");
const far = point({ r: 0, g: 1, b: 0 }, { red: gamut.red, green: { x: 0.2151, y: 0.7106 }, blue: gamut.blue });
same(far, point({ r: 0, g: 1, b: 0 }, null), "a green within reach stays");
const poor = { red: { x: 0.704, y: 0.296 }, green: { x: 0.4, y: 0.5 }, blue: { x: 0.138, y: 0.08 } }, near = point({ r: 0, g: 1, b: 0 }, poor);
same([near.x > 0.3 && near.x <= 0.4, near.y <= 0.5], [true, true], "moved to what the lamp can show");

same(read("null"), [], "no lamps at all");
same(home({ Id: "$(reboot)", HueData: {} }), [], "only real names of lamps reach the shell");
same(home(lamp(1, "Study"), lamp(2, "Hall", { color: null })).map(l => [l.room, l.on, l.busy, l.now]), [["Study", true, false, { x: 0.4573, y: 0.41, mirek: 366 }], ["Hall", true, false, null]], "reads the answer");
same(home(lamp(1, "A", { mode: "streaming" }), lamp(2, "A", { effects: { status: "candle" } }), lamp(3, "A", { dynamics: { status: "dynamic_palette" } }), lamp(4, "A", { gradient: { points: [{}, {}] } })).map(l => l.busy), [true, true, true, true], "lamps with a show of their own");
same(home(lamp(1, "A", { color_temperature: { mirek: null, mirek_valid: false } }))[0].now, { x: 0.4573, y: 0.41 }, "a coloured lamp");
same(rooms(home(lamp(1, "Study"), lamp(2, "Hall", { color: null }), lamp(3, "Study"), lamp(4, "Den"))), [{ name: "Den", lamps: 1 }, { name: "Study", lamps: 2 }], "rooms with lamps that can show colours");
same(orders([[id(1), { x: 0.1, y: 0.2 }], [id(2), { x: 0.4, y: 0.4, mirek: 90 }], [id(3), { x: 0.1, y: 0.2 }]]), [`xy 0.1 0.2 ${id(1)} ${id(3)}`, `ct 153 ${id(2)}`], "one order for each colour");
same(orders(Array.from({ length: 23 }, (_, i) => ["l" + i, { x: 0.1, y: 0.2 }])).map(o => o.split(" ").length - 3), [10, 10, 3], "ten lamps at a time");

let lamps = home(lamp(1, "Study"), lamp(2, "Study"), lamp(3, "Study", { on: { on: false } }), lamp(4, "Study"), lamp(5, "Hall"), lamp(6, "Study", { mode: "streaming" }));
const one = dress(lamps, ["Study"], [red, blue], {});
same(Object.keys(one.notes), [id(1), id(2), id(4)], "only lamps that are on, free and in the room");
same(one.notes[id(1)].was, { x: 0.4573, y: 0.41, mirek: 366 }, "remembers their own light");
same(one.orders.length, 2, "two colours");
same([one.notes[id(1)].set, one.notes[id(2)].set], [point(red, gamut), point(blue, gamut)], "take turns");
lamps = after(lamps, one.orders);
same(one.later[id(1)], { was: one.notes[id(1)].was, set: one.notes[id(1)].set }, "done means done");
same(dress(lamps, ["Study"], [red, blue], one.later), { notes: one.later, later: one.later, orders: [] }, "nothing to do twice");
const two = dress(lamps, ["Study"], [green], one.later);
same([undress(lamps, two.notes).orders.length, dress(lamps, ["Study"], [blue], two.notes).notes[id(1)].was.mirek], [1, 366], "an order that never arrived loses nothing");
same([two.notes[id(1)].was, two.orders.length], [{ x: 0.4573, y: 0.41, mirek: 366 }, 1], "the next song keeps the first light in mind");
lamps = after(lamps, two.orders);

const hand = lamps.map(l => l.id === id(2) ? Object.assign({}, l, { now: { x: 0.3, y: 0.31 } }) : l);
const three = dress(hand, ["Study"], [red], two.later);
same([three.notes[id(2)], three.orders.some(o => o.includes(id(2)))], [{ left: true }, false], "a lamp changed by hand is left alone");
same(dress(after(hand, three.orders), ["Study"], [blue], three.notes).notes[id(2)], { left: true }, "and stays so");
const end = undress(after(hand, three.orders), three.notes);
same(Object.keys(end.notes), [id(1), id(4)], "noted until it worked");
same({ notes: end.later, orders: end.orders }, { notes: {}, orders: [`ct 366 ${id(1)} ${id(4)}`] }, "the others get their own light back");

const off = lamps.map(l => l.id === id(1) ? Object.assign({}, l, { on: false }) : l), dark = undress(off, two.notes);
same([dark.orders[0].includes(id(1)), Object.keys(dark.later)], [true, [id(1)]], "a lamp that is off is asked, but not forgotten");
same(undress(off, dark.later).orders, [], "asked only once while it is off");
same(undress(lamps, dark.later).orders[0].includes(id(1)), true, "and again when it is on");
same(undress(lamps.map(l => Object.assign({}, l, { busy: true })), two.later), { notes: {}, later: {}, orders: [] }, "a show of their own is not disturbed");
same(dress(lamps, ["Study"], [red], dark.later).notes[id(1)].was.mirek, 366, "so its own light is still known later");
const moved = dress(lamps, ["Hall"], [red], two.later);
same([moved.orders[0], Object.keys(moved.later)], [`ct 366 ${id(1)} ${id(2)} ${id(4)}`, [id(5)]], "a room that leaves gets its light back at once");
same(undress(lamps, {}), { notes: {}, later: {}, orders: [] }, "nothing noted, nothing touched");

// the script, with a stand-in for openhue
const dir = mkdtempSync(join(tmpdir(), "hue-")), script = fileURLToPath(new URL("../core/hue.sh", import.meta.url));
try {
    mkdirSync(join(dir, "bin"));
    writeFileSync(join(dir, "bin/openhue"), '#!/bin/sh\necho "${XDG_CONFIG_HOME:-home} $*"\n');
    chmodSync(join(dir, "bin/openhue"), 0o755);
    const run = (env, ...args) => {
        try {
            return execFileSync(script, args, { env: Object.assign({ PATH: join(dir, "bin") + ":/usr/bin:/bin", HOME: dir }, env), encoding: "utf8" }).trim().split("\n");
        } catch (e) {
            return e.status;
        }
    };
    const config = join(dir, "config");
    same([run({}, "lamps"), run({ XDG_CONFIG_HOME: config }, "lamps")], [4, 4], "not paired");
    mkdirSync(join(dir, ".openhue"));
    writeFileSync(join(dir, ".openhue/config.yaml"), "");
    same([run({}, "lamps"), run({ XDG_CONFIG_HOME: config }, "lamps")], [["home get light --json"], ["home get light --json"]], "paired in the home folder");
    mkdirSync(join(config, "openhue"), { recursive: true });
    writeFileSync(join(config, "openhue/config.yaml"), "");
    same(run({ XDG_CONFIG_HOME: config }, "lamps"), [config + " get light --json"], "paired in the config folder");
    same(run({}, "set", "xy 0.1 0.2 a b", "ct 366 c"), ["home set light a b --cie-x 0.1 --cie-y 0.2 --transition-time 2s", "home set light c --temperature 366 --transition-time 2s"], "colours and whites");
    same(run({}, "set"), [""], "nothing to set");
    writeFileSync(join(dir, "bin/openhue"), '#!/bin/sh\n[ "$3" != a ]\n');
    same([run({}, "set", "xy 0.1 0.2 a", "ct 366 c"), run({}, "set", "ct 366 c")], [1, [""]], "says when an order failed");
} finally {
    rmSync(dir, { recursive: true });
}
console.log(`${good} passed, ${bad} failed`);
process.exit(bad ? 1 : 0);
