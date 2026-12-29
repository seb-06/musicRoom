import { existsSync, readFileSync } from "node:fs";

const read = file => readFileSync(new URL(file, import.meta.url), "utf8").replace(".pragma library", "");
const load = (file, ...names) => new Function(read(file) + `; return { ${names.join(", ")} };`)();
const { see, table, walk, step, bend, pose, on, ORDER, ARM, THIGH } = load("../scene/gait.js", "see", "table", "walk", "step", "bend", "pose", "on", "ORDER", "ARM", "THIGH");
const { walk: rig, camera, pets, layers } = load("../assets/layers.js", "data").data;
let good = 0, bad = 0;
function same(got, want, what) {
    if (JSON.stringify(got) === JSON.stringify(want))
        good++;
    else {
        bad++;
        console.log(`FAIL ${what}: got ${JSON.stringify(got)}, wanted ${JSON.stringify(want)}`);
    }
}
const near = (got, want, room, what) => same(Math.abs(got - want) <= room ? want : got, want, what);
const apart = (a, b) => Math.hypot(a[0] - b[0], a[1] - b[1]);
const legs = Object.keys(ORDER);

for (const [x, z] of [[-46, -11], [68, 6], [28.5, 10.6], [0, -23]]) {
    const at = see(camera, x, 0, z), back = table(camera, at.x, at.y);
    near(back.x, x, 1e-6, "across the table and back");
    near(back.z, z, 1e-6, "into the table and back");
}

for (const [distance, stride] of [[-29, 8.6], [16, 8.6], [120, 8.8], [3, 8.6], [0.2, 8.6]]) {
    const plan = walk(distance, stride), what = `${distance} cm`;
    let slides = 0, jumps = 0, air = 0, back = 0, off = 0, last = null;
    for (let t = 0; t <= plan.end + 0.1; t += 0.004) {
        const now = { body: plan.share(t) };
        for (const leg of legs)
            now[leg] = step(plan, leg, t);
        air = Math.max(air, legs.filter(l => now[l].high > 0).length);
        for (const leg of legs) {
            off = Math.max(off, Math.abs(now[leg].at - now.body) * Math.abs(distance));
            if (last && now[leg].high === 0 && last[leg].high === 0 && Math.abs(now[leg].at - last[leg].at) > 1e-9)
                slides++;
            if (last && Math.abs(now[leg].at - last[leg].at) * Math.abs(distance) > stride * 0.05)
                jumps++;
        }
        if (last && now.body < last.body - 1e-9)
            back++;
        last = now;
    }
    same([slides, jumps, back], [0, 0, 0], `${what}: no paw slides or jumps and he never turns back`);
    same(air <= 2, true, `${what}: two paws stay on the table`);
    same(off <= stride * 0.62, true, `${what}: paws stay under him (${off.toFixed(1)} cm)`);
    same([plan.share(0), plan.share(plan.end), ...legs.map(l => step(plan, l, plan.end).at), ...legs.map(l => step(plan, l, plan.end).high)], [0, 1, 1, 1, 1, 1, 0, 0, 0, 0], `${what}: all four arrive`);
}

for (const side of [1, -1]) {
    const joint = bend([0, 0], [30, 50], ...ARM, side);
    near(apart([0, 0], joint), ARM[0], 1e-6, "the upper bone keeps its length");
    near(apart(joint, [30, 50]), ARM[1], 1e-6, "the lower bone keeps its length");
}

const stand = (more, paws) => Object.assign({ front: 1, rear: 1, bob: 0, nod: 0, neck: [0.46, 62], head: 0, goal: [0, 0], pull: 0, mouth: 0, ear: 0, tag: 0, tail: 0,
    paws: Object.fromEntries(legs.map(l => [l, Object.assign({ x: rig.joints[/ront/.test(l) ? "front" : "back"][0] + (l.startsWith("far") ? 11 : 0), y: 0, tip: 0 }, paws?.[l])])) }, more);
// the fur covers a few units at every joint
const FUR = 4;
const gaps = out => {
    const j = rig.joints, hip = on(out.trunk, j.hip), shoulder = on(out.trunk, j.shoulder);
    return Math.max(...["", "far-"].flatMap(f => [Math.abs(apart(shoulder, on(out[f + "forearm"], j.elbow)) - ARM[0]), Math.abs(apart(hip, on(out[f + "shank"], j.knee)) - THIGH[0]), apart(on(out[f + "forearm"], j.wrist), on(out[f + "paw"], j.wrist)), apart(on(out[f + "shank"], j.hock), on(out[f + "foot"], j.hock))]));
};
const flat = pose(rig, stand({ front: 0, rear: 0 }));
same(flat.trunk.map(v => Math.round(v * 1e6) / 1e6 + 0), [1, 0, 0, 1, 0, -rig.floor], "lying he is where the picture shows him");
same(gaps(pose(rig, stand())) < FUR, true, `standing, his legs hold together (${gaps(pose(rig, stand())).toFixed(2)})`);
const cm = see(camera, 68.7, 0, 6.4).size / rig.beds.right[0];
for (const way of [-1, 1]) {
    const plan = walk(way * 30, 60 / cm);
    let worst = 0;
    for (let t = 0; t <= plan.end; t += 0.01) {
        const paws = Object.fromEntries(legs.map(l => {
            const s = step(plan, l, t), home = rig.joints[/ront/.test(l) ? "front" : "back"][0] + (l.startsWith("far") ? 11 : 0);
            return [l, { x: home + way * 30 * (s.at - plan.share(t)) * cm, y: -10 * s.high, tip: 0.5 * s.tip }];
        }));
        worst = Math.max(worst, gaps(pose(rig, stand({ bob: 1.4 * Math.sin(4 * Math.PI * t) }, paws))));
    }
    same(worst < FUR, true, `his legs reach the table ${way < 0 ? "forwards" : "backwards"} (${worst.toFixed(2)})`);
}
for (const goal of [[-190, -90], [-150, -40]]) {
    const out = pose(rig, stand({ goal: goal, pull: 1, mouth: 0.5, head: 0.2 })), at = on(out.head, rig.joints.mouth);
    near(apart(at, goal), 0, 1e-6, "his mouth gets where it should");
}

const used = read("../scene/Dog.qml").match(/model: (\["shade".*\])/)[1];
same([...new Set(JSON.parse(used).map(n => n.split(" ")[0]))].sort(), Object.keys(rig.parts).sort(), "every painted part is used");
for (const coat of pets.dachshund.coats)
    for (const side of ["left", "right"]) {
        const [, , w, h] = layers[`walk-${coat}-${side}`] ?? [0, 0, 0, 0];
        same([w > 0 && h > 0, existsSync(new URL(`../assets/walk-${coat}-${side}.png`, import.meta.url))], [true, true], `${coat}, ${side}: he can get up`);
    }
console.log(`${good} passed, ${bad} failed`);
