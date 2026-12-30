import QtQuick
import "gait.js" as Gait
import "../assets/layers.js" as Painted

// Once in a while the dachshund gets up and takes the arm off the record himself.
Item {
    id: root

    property string coat: "red"
    property bool mirrored: false
    property string asleep: ""
    property Tonearm arm
    signal lifted
    signal home

    readonly property var stage: [0, 380, 1920, 700]
    readonly property bool ready: loaded === parts.model.length + 1
    property int loaded: 0
    property bool lost: false
    property bool going: false
    property bool taken: false
    property bool given: false
    property bool ahead: false
    property var bite: [0, 0, 0, 0]
    readonly property string act: going ? acts[turn]?.name ?? "" : ""

    readonly property var rig: Painted.data.walk
    readonly property var camera: Painted.data.camera
    readonly property string sheet: "walk-" + coat + "-" + (mirrored ? "left" : "right")
    readonly property var cut: Painted.data.layers[sheet] ?? [0, 0, 0, 0]
    readonly property int face: mirrored ? -1 : 1

    // he lies where the picture shows him, and that says how large he is
    readonly property var bed: rig.beds[mirrored ? "left" : "right"]
    readonly property var den: Gait.table(camera, bed[1], bed[2] + rig.floor * bed[0])
    readonly property real cm: Gait.see(camera, den.x, 0, den.z).size / bed[0]
    readonly property real stride: 60 / cm

    readonly property var down: [0.091, 22.1]
    readonly property var awake: [0.38, 48]
    readonly property var easy: [0.46, 62]
    readonly property var proud: [0.72, 62]

    property var acts: []
    property int turn: 0
    property real since: 0
    property var s: ({})
    property var shape: ({})
    property var seen: ({})

    function mix(a, b, k) {
        return a + (b - a) * k;
    }

    function start() {
        s = {
            spot: den,
            paws: planted(den),
            front: 0,
            rear: 0,
            tuck: 0,
            bob: 0,
            nod: 0,
            neck: down,
            head: 0,
            goal: [0, 0],
            pull: 0,
            mouth: 0,
            open: false,
            wag: 0,
            cover: 1,
            ear: 0,
            earSpeed: 0,
            tag: 0,
            tagSpeed: 0,
            lobe: null,
            pace: 0,
            clock: 0
        };
        acts = script();
        turn = 0;
        since = 0;
        taken = given = false;
        going = true;
        acts[0].enter?.();
        draw();
    }

    function advance(dt) {
        if (!going)
            return;
        since += dt;
        s.clock += dt;
        const act = acts[turn];
        act.play?.(act.time ? Math.min(1, since / act.time) : 0);
        if (act.time ? since >= act.time : act.until()) {
            act.leave?.();
            do {
                if (++turn === acts.length) {
                    going = false;
                    home();
                    return;
                }
            } while (acts[turn].skip?.());
            since = 0;
            acts[turn].enter?.();
        }
        dangle(dt);
        draw();
    }

    // somebody wants to go on listening
    function spare() {
        if (going && !taken)
            given = true;
    }

    // the way ---------------------------------------------------------------
    function planted(at) {
        const out = {};
        for (const leg of ["back", "front", "farBack", "farFront"])
            out[leg] = {
                at: at,
                high: 0,
                tip: 0
            };
        return out;
    }

    // to a place on the table; what changes on the way gets the share he has covered
    function trip(name, where, pace, more) {
        let plan, from, to, across;
        return Object.assign({
            name: name,
            enter: () => {
                from = s.spot;
                to = where();
                across = Math.min(1, 24 / Math.max(1, Math.abs(to.x - from.x)));
                plan = Gait.walk(to.x - from.x, stride);
            },
            play: () => {
                const t = since * pace, at = share => ({
                            x: mix(from.x, to.x, share),
                            z: mix(from.z, to.z, Gait.ease(share / across))
                        });
                const done = plan.share(t), busy = Math.max(0, Math.min(1, 3 * t, 3 * (plan.end - t)));
                for (const leg in s.paws) {
                    const step = Gait.step(plan, leg, t);
                    s.paws[leg] = {
                        at: at(step.at),
                        high: step.high,
                        tip: step.tip * face * Math.sign(from.x - to.x)
                    };
                }
                s.spot = at(done);
                s.bob = 1.4 * busy * Math.sin(4 * Math.PI * t);
                s.nod = 0.011 * busy * Math.sin(2 * Math.PI * t + 0.6);
                s.sway = 0.035 * busy * Math.sin(4 * Math.PI * t + 1.2);
                more?.(done);
            },
            until: () => since * pace >= plan.end,
            leave: () => {
                s.spot = to;
                s.paws = planted(to);
                s.bob = s.nod = s.sway = 0;
                more?.(1);
            }
        });
    }

    // he takes the tube from beside, or the head shell from in front
    function grip(angle, high) {
        const p = arm.point(mirrored ? 25 : 12.4, angle, high), at = Gait.see(camera, p.x, p.y, p.z);
        return [at.x, at.y];
    }

    // where his mouth gets there with an easy neck
    function beside(angle) {
        const z = mirrored ? -23 : den.z, size = Gait.see(camera, 0, 0, z).size, middle = Gait.see(camera, 0, 0, z).x;
        return {
            x: (grip(angle, 1)[0] + face * (mirrored ? 194 : 203) * size / cm - middle) / size,
            z: z
        };
    }

    // what he does ----------------------------------------------------------
    function script() {
        const ease = Gait.ease, level = mirrored ? 0.40 : -0.05;
        let from = 0, high = 0, silent = false;
        const follow = () => s.goal = grip(arm.angle, arm.raised);
        const off = () => given;
        const neck = (a, b, k) => s.neck = [mix(a[0], b[0], k), mix(a[1], b[1], k)];
        const all = [
            {
                name: "wake",
                time: 0.75,
                play: () => {
                    s.cover = 1 - ease(since / 0.16);
                    s.open = since > 0.22;
                    const k = ease((since - 0.24) / 0.5);
                    neck(down, awake, k);
                    s.head = 0.12 * k;
                }
            },
            {
                name: "rise",
                time: 0.95,
                play: k => {
                    s.front = ease(k / 0.62);
                    s.rear = ease((k - 0.34) / 0.66);
                    s.tuck = ease(k / 0.5);
                    neck(awake, easy, ease(k));
                    s.head = mix(0.12, -0.03, ease(k));
                }
            },
            trip("go", () => beside(arm.angle), mirrored ? 1.65 : 1.3),
            {
                name: "aim",
                time: 0.55,
                play: k => {
                    follow();
                    s.pull = ease(k);
                    s.mouth = ease((k - 0.35) / 0.65);
                    s.head = mix(-0.03, level, ease(k));
                }
            },
            {
                name: "wait",
                until: () => since > 5 || given || !arm.moving,
                play: follow
            },
            {
                name: "take",
                time: 0.2,
                skip: off,
                enter: () => {
                    given = arm.moving || Math.abs(arm.angle - arm.parked) < 3;
                    if (given)
                        return;
                    arm.seize();
                    taken = true;
                    from = arm.angle;
                    high = arm.raised;
                },
                play: k => {
                    follow();
                    s.mouth = given ? 1 : 1 - 0.55 * ease(k);
                }
            },
            {
                name: "lift",
                time: 0.5,
                skip: off,
                enter: () => silent = false,
                play: k => {
                    arm.raised = mix(high, 2.3, ease(k));
                    follow();
                    if (!silent && arm.raised > arm.clear) {
                        silent = true;
                        root.lifted();
                    }
                }
            },
            Object.assign(trip("carry", () => beside(arm.parked), 0.95, done => {
                arm.angle = mix(from, arm.parked, done);
                follow();
            }), {
                skip: off
            }),
            {
                name: "lower",
                time: 0.45,
                skip: off,
                play: k => {
                    arm.raised = mix(2.3, arm.cradle, ease(k));
                    follow();
                }
            },
            {
                name: "let go",
                time: 0.45,
                play: k => {
                    s.mouth = k < 0.4 ? mix(given ? 1 : 0.45, 1, ease(k / 0.4)) : 1 - ease((k - 0.4) / 0.6);
                    s.pull = 1 - ease((k - 0.3) / 0.7);
                    s.head = mix(level, 0.05, ease((k - 0.3) / 0.7));
                    neck(easy, proud, ease((k - 0.3) / 0.7));
                },
                leave: () => {
                    if (taken)
                        arm.release();
                    taken = false;
                }
            },
            {
                name: "look",
                time: 0.9,
                play: k => {
                    s.open = k < 0.42 || k > 0.54;
                    s.wag = Math.sin(Math.PI * k);
                    s.head = 0.05 + 0.07 * Math.sin(Math.PI * k);
                }
            }
        ];
        const settle = () => {
            neck(s.neck, easy, 0.12);
            s.head += (-0.03 - s.head) * 0.12;
        };
        if (mirrored)
            all.push(trip("leave", () => ({
                        x: 92,
                        z: s.spot.z
                    }), 1.75, settle), {
                name: "round",
                time: 0.5,
                leave: () => {
                    s.spot = {
                        x: den.x - 48,
                        z: den.z
                    };
                    s.paws = planted(s.spot);
                }
            }, trip("return", () => den, 1.5, settle));
        else
            all.push(trip("return", () => den, 1.25, settle));
        all.push({
            name: "lie down",
            time: 1.05,
            play: k => {
                s.rear = 1 - ease(k / 0.66);
                s.front = 1 - ease((k - 0.30) / 0.70);
                s.tuck = 1 - ease((k - 0.42) / 0.58);
                neck(easy, awake, ease(k));
                s.head = mix(-0.03, 0.10, ease(k));
            }
        }, {
            name: "sleep",
            time: 1.15,
            play: () => {
                const k = ease(since / 0.62);
                neck(awake, down, k);
                s.head = 0.10 * (1 - k);
                s.open = since < 0.70;
                s.cover = ease((since - 0.90) / 0.22);
            }
        });
        return all;
    }

    // picture ---------------------------------------------------------------
    function hang(angle, speed, rate, damp, dt) {
        const next = speed - (rate * rate * angle + 2 * damp * rate * speed) * dt;
        return [Math.max(-0.7, Math.min(0.7, angle + next * dt)), next];
    }

    function dangle(dt) {
        const lobe = shape.lobe;
        if (!lobe || dt <= 0)
            return;
        const pace = s.lobe ? (lobe[0] - s.lobe[0]) / dt : 0, push = Math.max(-60, Math.min(60, pace - s.pace));
        s.lobe = lobe;
        s.pace = pace;
        [s.ear, s.earSpeed] = hang(s.ear, s.earSpeed + push / 95, 11, 0.24, dt);
        [s.tag, s.tagSpeed] = hang(s.tag, s.tagSpeed + push / 26, 21, 0.16, dt);
    }

    function draw() {
        const ease = Gait.ease, here = Gait.see(camera, s.spot.x, 0, s.spot.z), size = here.size / cm, joints = rig.joints;
        const local = p => [(p[0] - here.x) * face / size, (p[1] - here.y) / size];
        const paws = {};
        for (const leg in s.paws) {
            const far = leg.startsWith("far"), p = s.paws[leg], stand = (/ront/.test(leg) ? joints.front : joints.back)[0] + (far ? 11 : 0);
            const spot = Gait.see(camera, p.at.x + face * stand / cm, 0, p.at.z + (far ? 1.4 : -0.9)), at = local([spot.x, spot.y]);
            paws[leg] = {
                x: at[0],
                y: at[1] - 10 * p.high,
                tip: 0.5 * p.tip,
                ground: at[1],
                high: p.high
            };
        }
        const up = (s.front + s.rear) / 2;
        const out = Gait.pose(rig, {
            front: s.front,
            rear: s.rear,
            bob: s.bob,
            nod: s.nod,
            paws: paws,
            neck: [s.neck[0] + (s.sway ?? 0), s.neck[1]],
            head: s.head - 0.5 * (s.sway ?? 0),
            goal: local(s.goal),
            pull: s.pull,
            mouth: s.mouth,
            ear: s.ear,
            tag: s.tag,
            tail: mix(0.95, 0, s.rear) + 0.20 * s.wag * Math.sin(s.clock * 17)
        });
        out.forelegs = [1, 0, 0, 1, 108 * s.tuck, -rig.floor];
        out.shade = Gait.pin([0, 0], [mix(-20, 30, up), mix(-3, 0, up)], 0, mix(1, 0.82, up), mix(1, 0.78, up));
        const alpha = {
            cover: s.cover,
            shade: mix(1, 0.75, up),
            forelegs: 1 - ease((s.tuck - 0.55) / 0.45),
            eye: s.open ? 1 : 0,
            lid: s.open ? 0 : 1,
            jaw: s.mouth > 0.03 ? 1 : 0,
            tag: ease((s.neck[1] - 30) / 18)
        };
        for (const part of ["forearm", "paw", "far-forearm", "far-paw"])
            alpha[part] = ease((s.front - 0.10) / 0.30);
        for (const leg in paws) {
            out["print " + leg] = Gait.pin([0, 0], [paws[leg].x - 4, paws[leg].ground - 1], 0);
            alpha["print " + leg] = up * (1 - 0.75 * paws[leg].high);
        }
        const world = [face * size, 0, 0, size, here.x - stage[0], here.y - stage[1]];
        for (const name in out)
            if (out[name].length === 6)
                out[name] = Gait.times(world, out[name]);
        seen = alpha;
        shape = out;
        ahead = mirrored && s.spot.z < -17;
        if (taken && !mirrored) {
            const a = grip(arm.angle, arm.raised), p = arm.point(14.4, arm.angle, arm.raised), b = Gait.see(camera, p.x, p.y, p.z), reach = Math.hypot(b.x - a[0], b.y - a[1]);
            bite = [a[0], a[1], (b.x - a[0]) / reach, (b.y - a[1]) / reach];
        } else {
            bite = [0, 0, 0, 0];
        }
    }

    function arrived(status) {
        if (status === Image.Ready)
            loaded++;
        else if (status === Image.Error)
            lost = true;
    }

    width: stage[2]
    height: stage[3]

    Repeater {
        id: parts
        model: ["shade", "print farBack", "print farFront", "print back", "print front", "tail", "far-shank", "far-foot", "far-forearm", "far-paw", "forelegs", "trunk", "foot", "shank", "haunch", "paw", "forearm", "neck", "tag", "jaw", "head", "eye", "lid", "ear"]

        Image {
            required property string modelData
            readonly property var cell: root.rig.parts[modelData.split(" ")[0]]
            readonly property real sharp: Painted.data.sharp
            readonly property var m: root.shape[modelData] ?? [0, 0, 0, 0, 0, 0]
            // the sheet for the other side is painted the other way round
            readonly property real x0: root.mirrored ? cell[5] + cell[2] / cell[4] : cell[5]
            readonly property int way: root.mirrored ? -1 : 1
            width: cell[2] / cell[4]
            height: cell[3] / cell[4]
            source: Qt.resolvedUrl("../assets/" + root.sheet + ".png")
            sourceClipRect: Qt.rect(Math.round((cell[0] - root.cut[0]) * sharp), Math.round((cell[1] - root.cut[1]) * sharp), Math.round(cell[2] * sharp), Math.round(cell[3] * sharp))
            asynchronous: true
            cache: false
            mipmap: true
            opacity: root.seen[modelData] ?? 1
            z: modelData === "ear" ? 2 : 0
            onStatusChanged: root.arrived(status)
            transform: Matrix4x4 {
                matrix: Qt.matrix4x4(m[0] * way, m[2], 0, m[0] * x0 + m[2] * cell[6] + m[4], m[1] * way, m[3], 0, m[1] * x0 + m[3] * cell[6] + m[5], 0, 0, 1, 0, 0, 0, 0, 1)
            }
        }
    }

    Image {
        readonly property var box: Painted.data.layers[root.asleep] ?? [0, 0, 0, 0]
        x: box[0] - root.stage[0]
        y: box[1] - root.stage[1]
        width: box[2]
        height: box[3]
        source: root.asleep === "" ? "" : Qt.resolvedUrl("../assets/" + root.asleep + ".png")
        asynchronous: true
        opacity: root.seen.cover ?? 1
        z: 1
        onStatusChanged: root.arrived(status)
    }
}
