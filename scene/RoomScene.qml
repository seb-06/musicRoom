import QtQuick
import QtQuick.Shapes
import "palette.js" as Palette
import "../assets/layers.js" as Painted
import "../core/mood.js" as Mood

Item {
    id: root

    property var settings
    property var artColors: []
    property string artUrl: ""
    property var history: []
    property var crateArt: []
    property var looks: ({})
    property bool video: false
    property bool telly: false
    property bool playing: false
    property bool leaving: false
    property bool animate: true
    property bool resting: false
    readonly property bool moves: animate && !resting
    property bool instant: false
    property real progress: 0
    property real length: 0
    property bool canNext: true
    property bool canPrevious: true
    property bool canSeek: true
    property string title: ""
    property string artist: ""
    property string album: ""
    property var lines: []
    property int activeIndex: -1
    property real lyricClock: 0
    property var weather: ({})
    property int frameInterval: 33
    property bool saving: false
    readonly property int pace: saving ? Math.max(83, frameInterval) : frameInterval
    property alias sleeper: sleeper
    property alias tonearm: tonearm
    property alias remote: remote
    signal toggle(bool on)
    signal next
    signal previous
    signal seek(real at)

    readonly property rect sight: Qt.rect((1920 - width / unit) / 2, (1080 - height / unit) / 2, width / unit, height / unit)
    readonly property var hot: {
        const area = item => item.enabled ? Qt.rect(item.x, item.y, item.width, item.height) : null;
        const out = [area(record), area(knobs), area(nap), remote.open ? Qt.rect(remote.x - 8, remote.y - 8, remote.width + 16, remote.height + 16) : null];
        if (deck.remote && !telly)
            for (const name in Painted.data.controls)
                out.push(reach(name));
        return out.filter(q => q !== null).map(q => Qt.rect((q.x - sight.x) * unit, (q.y - sight.y) * unit, q.width * unit, q.height * unit));
    }

    function reach(name) {
        const xs = Painted.data.controls[name].map(p => p[0]), ys = Painted.data.controls[name].map(p => p[1]);
        const x = Math.min(...xs) - 9, y = Math.min(...ys) - 9;
        return Qt.rect(x, y, Math.max(...xs) + 9 - x, Math.max(...ys) + 12 - y);
    }

    readonly property var inRoom: settings.room
    readonly property var onDesk: settings.desk
    readonly property var deck: settings.turntable
    readonly property var views: Object.keys(Painted.data.layers).filter(n => n.startsWith("view-") && !n.endsWith("-mask")).map(n => n.slice(5))
    readonly property string wish: views.includes(inRoom.view) ? inRoom.view : video && view !== "" ? view : video || artUrl === "" ? Mood.guess(album || title).view : looks[artUrl]?.view ?? ""
    property string view: ""
    onWishChanged: if (wish !== "")
        view = wish
    readonly property var pet: Painted.data.pets[onDesk.pet] ?? null
    readonly property string place: telly || onDesk.place === "left" ? "left" : "right"
    readonly property var pose: pet?.[place] ?? null
    readonly property string petName: pet ? "pet-" + onDesk.pet + "-" + (pet.coats.includes(onDesk.coat) ? onDesk.coat : pet.coats[0]) + "-" + place : ""
    readonly property bool books: onDesk.books && !(pet && place === "right" && !pet.small)
    readonly property bool crate: onDesk.crate && !telly && !(pet && place === "left")
    readonly property string machine: telly ? "tv" : "turntable"
    readonly property real drop: pet?.small && place === "right" && !books ? Painted.data.booksHigh : 0

    readonly property real unit: Math.max(width / 1920, height / 1080)
    readonly property real density: Screen.devicePixelRatio
    readonly property var tints: Palette.build(artColors, settings.colour.strength)
    readonly property var lights: Palette.lights(artColors, settings.colour.strength)
    readonly property bool ready: view !== "" && pictures.ready && masks.ready && petLayer.ready && earLayer.ready && frontLayer.ready

    property real seenProgress: 0
    property int seenLine: -1
    property real seenClock: 0
    property var seenWeather: ({})
    property real lastClock: -1
    property real strike: 9
    property real calm: 9
    readonly property var outside: ({
            rain: weather.rain ?? 0,
            snow: weather.snow ?? 0,
            fog: weather.fog ?? 0,
            cloud: weather.cloud ?? 0.2,
            night: weather.night ?? 0.5,
            petals: view === "japan" && !(weather.rain >= 0.1) && !(weather.snow >= 0.1) ? 1 : 0,
            beacon: view === "coast" ? 1 : 0,
            steam: onDesk.mug ? 1 : 0,
            bulb: onDesk.corner === "lamp" ? 1 : 0,
            ball: onDesk.corner === "sphere" ? 1 : 0,
            quiet: words.busy ? 1 : 0
        })
    // once in a while the dachshund takes the arm off the record himself
    property real whim: 1 / 40
    property int pastime: 3600000
    property double strolled: 0
    property real hush: 0
    readonly property Dog dog: kennel.item?.dog ?? null
    readonly property bool strolling: dog?.going ?? false

    function able() {
        return onDesk.pet === "dachshund" && onDesk.alive && playing && due === "" && moves && !leaving && visible && !instant && !video && !telly && !kennel.active && tonearm.down && petLayer.ready && !petLayer.moving;
    }

    function fancies() {
        return able() && Date.now() - strolled > pastime && Math.random() < whim;
    }

    // the music plays on until he lifts the arm; asked if somebody wanted it to stop
    function fetch(asked) {
        strolled = Date.now();
        kennel.asked = asked;
        kennel.active = true;
        sleeper.wait = Math.max(sleeper.wait, 40);
    }

    function heel() {
        if (!kennel.active)
            return;
        const asked = kennel.asked;
        kennel.active = kennel.asked = false;
        hush = 0;
        sleeper.phase = 0;
        if (tonearm.held)
            tonearm.settle();
        if (asked && turning)
            push();
    }

    function stroll(dt) {
        if (dog.lost)
            return heel();
        if (strolling)
            return dog.advance(dt);
        hush = Math.min(1, hush + dt / 0.4);
        if (hush === 1 && dog.ready && Math.abs(sleeper.ear) + Math.abs(sleeper.tip) < 0.03)
            dog.start();
    }

    function press() {
        fancies() ? fetch(true) : push();
    }

    // the music can wait for the needle: due is what somebody asked for, sent that the player knows it
    readonly property bool patient: (deck.needle ?? false) && moves && !leaving && visible && !instant && !video && !telly
    property string due: ""
    property bool sent: false
    readonly property bool turning: due === "" ? playing : due === "play"
    onDueChanged: if (due === "") {
        sent = false;
        overdue.stop();
    }
    onTurningChanged: {
        if (!turning)
            brief.restart();
        else if (!brief.running)
            spare();
    }

    // players may stop for a moment between two songs, that is nobody's wish
    Timer {
        id: brief
        interval: 1000
        onTriggered: kennel.asked = false
    }

    function spare() {
        kennel.asked = false;
        strolling ? dog.spare() : heel();
    }

    function push() {
        if (turning)
            kennel.asked = false;
        else
            spare();
        if (due !== "") {
            if (!sent)
                due = "";
        } else if (patient) {
            due = playing ? "pause" : "play";
            heed();
        } else {
            toggle(!playing);
        }
    }

    function heed() {
        if (due !== "" && !sent && (!moves || leaving || (due === "play" ? tonearm.down : tonearm.raised > tonearm.clear))) {
            sent = true;
            overdue.restart();
            toggle(due === "play");
        }
    }

    Connections {
        target: tonearm
        enabled: root.due !== ""
        function onRaisedChanged() {
            root.heed();
        }
        function onDownChanged() {
            root.heed();
        }
    }

    Timer {
        id: overdue
        interval: 5000
        onTriggered: root.due = ""
    }

    function tickle() {
        sleeper.twitch();
        if (fancies())
            fetch(false);
    }

    onMovesChanged: if (!moves) {
        heel();
        heed();
    }
    onLeavingChanged: if (leaving) {
        heel();
        heed();
    }
    onPetNameChanged: heel()
    onPlayingChanged: due = ""

    readonly property string song: [title, artist, album, view].join("\n")
    onSongChanged: if (resting)
        lookOut()
    onOutsideChanged: if (instant)
        ease(1)
    onAnimateChanged: if (moves)
        catchUp()
    onRestingChanged: {
        if (resting) {
            strike = 9;
            scene.flash = 0;
            sleeper.since = 9;
        } else {
            catchUp();
        }
        tonearm.resting = resting;
    }
    Component.onCompleted: {
        telly = video;
        view = wish;
        catchUp();
    }

    function lookOut() {
        seenWeather = weather;
        ease(1);
    }

    function catchUp() {
        look(0);
        words.jump();
        lookOut();
    }

    function look(dt) {
        seenProgress = progress;
        seenWeather = weather;
        seenClock = lyricClock !== lastClock ? lyricClock : playing ? seenClock + dt : seenClock;
        lastClock = lyricClock;
        seenLine = activeIndex;
        words.step(dt);
    }

    function ease(share) {
        for (const name in outside) {
            const gap = outside[name] - scene[name];
            if (gap !== 0)
                scene[name] = share === 1 || Math.abs(gap) < 0.003 ? outside[name] : scene[name] + gap * share;
        }
    }

    function storm(dt) {
        if (weather.thunder && (calm -= dt) <= 0) {
            calm = 7 + Math.random() * 16;
            strike = 0;
        }
        strike = Math.min(9, strike + dt);
        const t = strike, last = Math.max(0, 1 - (t - 0.24) / 0.9);
        scene.flash = t < 0.07 ? 0.55 * t / 0.07 : t < 0.18 ? 0.55 - 0.40 * (t - 0.07) / 0.11 : t < 0.24 ? 0.15 + 0.30 * (t - 0.18) / 0.06 : 0.45 * last * last;
    }

    property real time: 0
    property real spin: 0
    property real speed: turning ? 1 : 0
    Behavior on speed {
        enabled: root.moves
        NumberAnimation {
            duration: 1600
            easing.type: Easing.InOutQuad
        }
    }

    Timer {
        property real last: 0
        interval: words.gliding || root.strolling ? Math.min(root.saving ? 33 : 16, root.pace) : root.pace
        repeat: true
        running: root.moves && root.visible
        onRunningChanged: last = 0
        onTriggered: {
            const now = Date.now();
            const dt = last > 0 ? Math.min(0.1, (now - last) / 1000) : 0;
            last = now;
            root.time = (root.time + dt) % 3600;
            root.spin = (root.spin + dt * root.speed * root.deck.rpm * Math.PI / 30) % (Math.PI * 2);
            sleeper.advance(dt);
            if (kennel.active)
                root.stroll(dt);
            root.look(dt);
            root.ease(1 - Math.exp(-3 * dt));
            root.storm(dt);
        }
    }

    readonly property var layers: [view === "" ? "" : "view-" + view, "window-" + inRoom.window, "table", "shade-" + machine, inRoom.lamps === "none" ? "" : "lamps-" + inRoom.lamps,
        telly ? "" : settings.covers.sleeves === "none" ? "sleeves-one" : "sleeves-three", onDesk.corner === "none" ? "" : "corner-" + onDesk.corner, machine + "-" + deck.finish,
        books ? "books" : "", crate ? "crate-back" : "", crate ? "crate" : ""]

    readonly property bool drawn: settings.covers.drawn ?? false
    readonly property var twos: covers.twos
    readonly property int standing: settings.covers.sleeves === "none" ? 1 : 3
    function bare(tones) {
        return "plain:" + tones.map(t => String(Palette.tone(tints, t[0], t[1]))).join(":");
    }

    component Baked: ShaderEffectSource {
        visible: false
        textureSize: Qt.size(Math.ceil(1920 * root.unit * root.density), Math.ceil(1080 * root.unit * root.density))
    }

    component Sleeves: Jackets {
        z: crate ? 9.5 : 5.5
        opacity: (crate ? root.crate : !root.telly) ? 1 : 0
        covers: coverBake
        plant: greenery
        drawn: root.drawn ? 1 : 0
        two: Qt.matrix4x4(...root.twos)
        shaded: root.onDesk.corner === "plant"
        grid: 1 / (root.unit * root.density)
        count: crate ? 8 : root.standing
    }

    Image {
        id: greenery
        visible: false
        asynchronous: true
        source: Qt.resolvedUrl("../assets/corner-plant.png")
    }
    Stack {
        id: pictures
        visible: false
        names: root.layers
        Sleeves {
            light: scene
        }
        Sleeves {
            crate: true
            light: scene
        }
    }
    Stack {
        id: masks
        visible: false
        names: root.layers
        suffix: "-mask"
        Sleeves {
            mask: true
        }
        Sleeves {
            crate: true
            mask: true
        }
    }
    Baked {
        id: pictureBake
        sourceItem: pictures
    }
    Baked {
        id: maskBake
        sourceItem: masks
    }

    readonly property var stage: [0, 516, 1920, 564]

    component LowStage: Item {
        property alias name: sheet.name
        property alias ready: sheet.ready
        property alias moving: sheet.moving
        property real drop: root.drop
        width: root.stage[2]
        height: root.stage[3]
        visible: false
        Layer {
            id: sheet
            y: drop - root.stage[1]
        }
    }
    component LowBake: ShaderEffectSource {
        visible: false
        textureSize: Qt.size(Math.ceil(root.stage[2] * root.unit * root.density), Math.ceil(root.stage[3] * root.unit * root.density))
    }
    LowStage {
        id: petLayer
        name: root.petName
    }
    LowStage {
        id: earLayer
        name: root.pose?.root ? root.petName + "-ear" : ""
    }
    LowStage {
        id: frontLayer
        name: root.onDesk.mug ? "mug" : ""
        drop: 0
    }
    LowBake {
        id: petBake
        sourceItem: petLayer
    }
    LowBake {
        id: earBake
        sourceItem: earLayer
    }

    LowBake {
        id: frontBake
        sourceItem: frontLayer
    }

    Sleeper {
        id: sleeper
        period: root.pet?.breath ?? 3
        tempo: root.pet?.flick ?? [1, 1]
        awake: root.moves && root.onDesk.alive && root.pet !== null
    }

    Covers {
        id: covers
        visible: false
        cell: Math.min(640, Math.ceil(480 * root.unit * root.density))
        readonly property var wanted: {
            const behind = root.settings.covers.sleeves === "history" ? root.history : [];
            const crated = root.crate ? root.crateArt : [];
            const seen = [root.artUrl, behind[0] ?? "", behind[1] ?? "", root.drawn ? root.artUrl : ""].concat(Array.from({
                length: 8
            }, (_, i) => crated[i] ?? ""));
            if (!root.drawn)
                return seen;
            const plain = Painted.data.plain;
            return seen.map((url, i) => url !== "" || i === 3 ? url : i === 0 ? root.bare([[0.50, 0], [0.50, 0.9]]) : i < root.standing ? root.bare([plain.standing[i], plain.standing[i]]) : i > 3 && root.crate ? root.bare([plain.boxed[i - 4], plain.boxed[i - 4]]) : "");
        }
        onWantedChanged: take()
        Component.onCompleted: take()
        function take() {
            if (!root.video && !root.telly)
                urls = wanted;
        }
        drawn: root.drawn
        style: root.settings.covers.style ?? "painted"
        looks: root.looks
        wear: root.settings.covers.wear ?? [0, 0]
    }
    ShaderEffectSource {
        id: coverBake
        visible: false
        sourceItem: covers
        mipmap: true
        textureSize: Qt.size(covers.width, covers.height)
    }

    Tonearm {
        id: tonearm
        playing: root.turning && !root.video
        resting: root.resting
        progress: root.seenProgress
        curved: root.deck.arm === "curved"
        animate: root.moves && !root.instant
        unit: root.unit * root.density
    }

    Loader {
        id: kennel
        property bool asked: false
        active: false
        visible: false
        sourceComponent: Item {
            readonly property alias dog: walker
            readonly property alias picture: portrait
            Dog {
                id: walker
                visible: false
                coat: root.pet?.coats.includes(root.onDesk.coat) ? root.onDesk.coat : root.pet?.coats[0] ?? ""
                mirrored: root.place === "left"
                asleep: root.petName
                arm: tonearm
                onLifted: {
                    kennel.asked = false;
                    if (root.playing && !root.sent)
                        root.toggle(false);
                }
                onHome: root.heel()
            }
            ShaderEffectSource {
                id: portrait
                visible: false
                sourceItem: walker
                textureSize: Qt.size(Math.ceil(walker.width * root.unit * root.density), Math.ceil(walker.height * root.unit * root.density))
            }
        }
    }

    Loader {
        id: screen
        active: root.video || root.telly
        visible: false
        sourceComponent: Item {
            readonly property alias picture: glass
            readonly property alias player: set
            Telly {
                id: set
                visible: false
                picture: root.video ? root.artUrl : ""
                title: root.title
                channel: root.artist
                family: root.settings.text.font
                playing: root.playing
                canNext: root.canNext
                canPrevious: root.canPrevious
                canSeek: root.canSeek
                usable: root.deck.remote
                still: !root.moves
                progress: root.seenProgress
                length: root.length
                back: scene.a0
                ink: scene.a4
                lit: scene.g2
                onToggle: root.toggle(!root.playing)
                onNext: root.next()
                onPrevious: root.previous()
                onSeek: at => root.seek(at)
            }
            ShaderEffectSource {
                id: glass
                visible: false
                sourceItem: set
                mipmap: true
                textureSize: {
                    const wide = Math.min(1280, Math.ceil(600 * root.unit * root.density));
                    return Qt.size(wide, Math.ceil(wide * 0.75));
                }
            }
        }
    }

    // from turntable to television and back under a picture of what was there
    readonly property bool settled: ready && !pictures.moving && !masks.moving && !petLayer.moving
    onVideoChanged: {
        kennel.asked = false;
        heel();
        if (instant || !moves || !visible) {
            telly = video;
            return;
        }
        remote.hide();
        old.sourceItem = scene;
        old.opacity = 1;
        old.scheduleUpdate();
    }
    onTellyChanged: covers.take()

    ShaderEffect {
        id: scene
        width: 1920 * root.unit
        height: 1080 * root.unit
        anchors.centerIn: parent
        blending: false
        // fewer pixels on battery, the lyrics lie above it and stay sharp
        readonly property real fine: Math.max(1, root.density * 0.6)
        layer.enabled: root.saving && fine < root.density
        layer.smooth: true
        layer.textureSize: Qt.size(Math.ceil(width * fine), Math.ceil(height * fine))

        property var room: pictureBake
        property var mask: maskBake
        property var covers: coverBake
        property var arm: tonearm.picture
        property var pet: root.strolling ? kennel.item.picture : petBake
        property var ear: earBake
        property var front: frontBake
        property var screen: root.telly && screen.item ? screen.item.picture : coverBake

        property real time: root.time
        property real spin: root.spin
        property real sweep: root.speed * root.deck.rpm * Math.PI / 30 * root.pace / 1000
        property real lamp: 0.5 * Math.sin(root.time * 0.7) + 0.3 * Math.sin(root.time * 1.9 + 1)
        property real rain: 0
        property real snow: 0
        property real fog: 0
        property real cloud: 0
        property real night: 0
        property real moon: root.seenWeather.moon ?? 0.5
        property real flash: 0
        property real petals: 0
        property real beacon: 0
        property real steam: 0
        property real bulb: 0
        property real ball: 0
        property real tv: root.telly && screen.item ? 1 : 0
        property real vinyl: Math.max(0, ["black", "coloured", "marbled", "picture"].indexOf(root.deck.vinyl))
        property real grain: root.settings.colour.grain
        property real breath: sleeper.breath * (root.pet?.swell ?? 0) * (1 - root.hush)
        property real quiet: 0
        property real drawn: root.drawn ? 1 + root.twos[3] : 0
        property point orb: root.seenWeather.orb ?? Qt.point(398, 150)
        property vector4d armFrame: Qt.vector4d(tonearm.frame[0], tonearm.frame[1], tonearm.frame[2], tonearm.frame[3])
        property vector4d petFrame: root.strolling ? Qt.vector4d(root.dog.stage[0], root.dog.stage[1], root.dog.stage[2], root.dog.stage[3]) : frontFrame
        property vector4d frontFrame: Qt.vector4d(root.stage[0], root.stage[1], root.stage[2], root.stage[3])
        property real ahead: root.strolling && root.dog.ahead ? 1 : 0
        property vector4d bite: root.strolling ? Qt.vector4d(root.dog.bite[0], root.dog.bite[1], root.dog.bite[2], root.dog.bite[3]) : Qt.vector4d(0, 0, 0, 0)
        property real pets: root.petName === "" ? 0 : 1
        property vector4d chest: root.pose ? Qt.vector4d(root.pose.chest[0], root.pose.chest[1], root.pose.chest[2] + root.drop, root.pose.chest[3]) : Qt.vector4d(0, 1, 0, 0)
        property vector4d ears: root.pose?.root && !root.strolling ? Qt.vector4d(root.pose.root[0], root.pose.root[1] + root.drop, sleeper.ear * turn, root.pose.reach) : Qt.vector4d(0, 0, 0, 0)
        property real flap: sleeper.tip * turn
        readonly property real turn: (root.pose?.twitch ?? 0) * Math.PI / 180

        property color a0: root.tints.ambient[0]
        property color a1: root.tints.ambient[1]
        property color a2: root.tints.ambient[2]
        property color a3: root.tints.ambient[3]
        property color a4: root.tints.ambient[4]
        property color g0: root.tints.glow[0]
        property color g1: root.tints.glow[1]
        property color g2: root.tints.glow[2]
        property color g3: root.tints.glow[3]
        property color g4: root.tints.glow[4]
        property color w0: root.tints.wood[0]
        property color w1: root.tints.wood[1]
        property color w2: root.tints.wood[2]
        property color w3: root.tints.wood[3]
        property color w4: root.tints.wood[4]
        property color l0: root.lights[0]
        property color l1: root.lights[1]
        property color l2: root.lights[2]

        component Drift: ColorAnimation {
            duration: root.instant ? 0 : 1800
            easing.type: Easing.InOutQuad
        }
        Behavior on a0 {
            Drift {}
        }
        Behavior on a1 {
            Drift {}
        }
        Behavior on a2 {
            Drift {}
        }
        Behavior on a3 {
            Drift {}
        }
        Behavior on a4 {
            Drift {}
        }
        Behavior on g0 {
            Drift {}
        }
        Behavior on g1 {
            Drift {}
        }
        Behavior on g2 {
            Drift {}
        }
        Behavior on g3 {
            Drift {}
        }
        Behavior on g4 {
            Drift {}
        }
        Behavior on w0 {
            Drift {}
        }
        Behavior on w1 {
            Drift {}
        }
        Behavior on w2 {
            Drift {}
        }
        Behavior on w3 {
            Drift {}
        }
        Behavior on w4 {
            Drift {}
        }
        Behavior on l0 {
            Drift {}
        }
        Behavior on l1 {
            Drift {}
        }
        Behavior on l2 {
            Drift {}
        }

        fragmentShader: Qt.resolvedUrl(bulb + ball > 0 ? "../shaders/room-lit.frag.qsb" : "../shaders/room.frag.qsb")
    }

    ShaderEffectSource {
        id: old
        anchors.fill: scene
        live: false
        opacity: 0
        visible: opacity > 0
        onScheduledUpdateCompleted: {
            root.telly = root.video;
            uncover.restart();
        }
        NumberAnimation on opacity {
            id: away
            running: false
            to: 0
            duration: 900
            easing.type: Easing.InOutQuad
            onStopped: if (old.opacity === 0)
                old.sourceItem = null
        }
        Timer {
            id: uncover
            property int tries: 0
            interval: 120
            repeat: true
            onRunningChanged: tries = 0
            onTriggered: if (root.settled || ++tries > 25) {
                stop();
                away.restart();
            }
        }
    }

    Item {
        width: 1920
        height: 1080
        anchors.centerIn: parent
        scale: root.unit

        LyricsPane {
            id: words
            x: root.telly ? 1318 : root.settings.covers.sleeves === "none" ? 990 : 1036
            y: root.telly ? 40 : 68
            readonly property bool tight: root.telly && root.inRoom.lamps === "globes"
            width: tight ? 372 : Math.min(590, root.sight.x + root.sight.width - x - 24)
            height: 540
            tall: root.telly ? 350 : 400
            settings: root.telly ? Object.assign({}, root.settings.text, {
                title: false,
                size: root.settings.text.size * (tight ? 0.78 : 0.9)
            }) : root.settings.text
            lines: root.lines
            activeIndex: root.seenLine
            clock: root.seenClock
            still: !root.moves
            resting: root.resting
            title: root.title
            artist: [root.artist, root.album].filter(t => t).join(" · ")
            progress: root.seenProgress
            ink: Qt.lighter(scene.a4, 1.12)
            lit: Qt.lighter(scene.g4, 1.04)
            shade: Qt.alpha(scene.a0, 0.55)
            edge: Qt.tint(scene.a1, Qt.alpha(scene.a0, 0.45))
            unit: root.unit * root.density
        }

        MouseArea {
            id: record
            x: 790
            y: 625
            width: 500
            height: 270
            enabled: root.deck.click && !root.telly
            cursorShape: Qt.PointingHandCursor
            onClicked: root.press()
        }

        MouseArea {
            id: knobs
            readonly property Telly player: screen.item?.player ?? null
            readonly property var box: Painted.data.tube.box
            x: box[0]
            y: box[1]
            width: box[2]
            height: box[3]
            enabled: root.telly && root.deck.remote && player !== null
            hoverEnabled: true
            cursorShape: player?.over ? Qt.PointingHandCursor : Qt.ArrowCursor
            onPressed: mouse => player.press(player.locate(x + mouse.x, y + mouse.y))
            onPositionChanged: mouse => player.move(player.locate(x + mouse.x, y + mouse.y))
            onReleased: mouse => player.release(player.locate(x + mouse.x, y + mouse.y))
            onExited: player?.leave()
        }

        MouseArea {
            id: nap
            readonly property var ends: root.pose ? [root.pose.root?.[0] ?? root.pose.chest[0], root.pose.chest[0]].sort((a, b) => a - b) : [0, 0]
            x: Math.max(root.sight.x, ends[0] - 90)
            y: (root.pose?.chest[2] ?? 0) + root.drop - 150
            width: Math.min(root.sight.x + root.sight.width, ends[1] + 90) - x
            height: 150
            enabled: root.pet !== null && root.onDesk.alive && !kennel.active
            onClicked: root.tickle()
        }

        Repeater {
            model: root.deck.remote && !root.telly ? Object.keys(Painted.data.controls) : []

            Item {
                id: control
                required property string modelData
                readonly property var outline: Painted.data.controls[modelData]
                readonly property rect box: root.reach(modelData)

                Shape {
                    visible: control.modelData !== "lever" && opacity > 0
                    opacity: finger.pressed ? 0.45 : finger.containsMouse ? 0.24 : 0
                    preferredRendererType: Shape.CurveRenderer
                    Behavior on opacity {
                        NumberAnimation {
                            duration: 130
                        }
                    }
                    ShapePath {
                        fillColor: scene.g4
                        strokeWidth: -1
                        PathPolyline {
                            path: control.outline.concat([control.outline[0]]).map(p => Qt.point(p[0], p[1]))
                        }
                    }
                }
                MouseArea {
                    id: finger
                    x: control.box.x
                    y: control.box.y
                    width: control.box.width
                    height: control.box.height
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (remote.open)
                            return remote.hide();
                        remote.from = control.box;
                        remote.show();
                    }
                }
            }
        }

        Remote {
            id: remote
            property rect from: Qt.rect(780, 844, 82, 56)
            readonly property bool beside: from.x > 1200
            readonly property real wantX: beside ? 1386 - width : Math.min(1018 - width, from.x + (from.width - width) / 2)
            readonly property real wantY: beside ? 586 : 836 - height
            x: Math.max(root.sight.x + 16, Math.min(root.sight.x + root.sight.width - width - 16, wantX))
            y: Math.max(root.sight.y + 16, Math.min(root.sight.y + root.sight.height - height - 16, wantY))
            transformOrigin: beside ? Item.Right : Item.Bottom
            room: scene
            unit: root.unit
            playing: root.turning
            canNext: root.canNext
            canPrevious: root.canPrevious
            canSeek: root.canSeek
            progress: root.seenProgress
            length: root.length
            title: root.title
            artist: root.artist
            cover: root.artUrl
            family: root.settings.text.font
            ink: scene.a0
            pop: scene.g1
            onToggle: root.push()
            onNext: root.next()
            onPrevious: root.previous()
            onSeek: at => root.seek(at)
        }
    }
}
