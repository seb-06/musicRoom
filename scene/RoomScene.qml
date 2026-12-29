import QtQuick
import QtQuick.Shapes
import "palette.js" as Palette
import "../assets/layers.js" as Painted

Item {
    id: root

    property var settings
    property var artColors: []
    property string artUrl: ""
    property var history: []
    property var crateArt: []
    property bool playing: false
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
    property alias sleeper: sleeper
    property alias tonearm: tonearm
    property alias remote: remote
    signal toggle
    signal next
    signal previous
    signal seek(real at)

    readonly property rect sight: Qt.rect((1920 - width / unit) / 2, (1080 - height / unit) / 2, width / unit, height / unit)
    readonly property var hot: {
        const out = [deck.click ? Qt.rect(record.x, record.y, record.width, record.height) : null, nap.enabled ? Qt.rect(nap.x, nap.y, nap.width, nap.height) : null, remote.open ? Qt.rect(remote.x - 8, remote.y - 8, remote.width + 16, remote.height + 16) : null];
        if (deck.remote)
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
    readonly property string view: {
        if (views.includes(inRoom.view))
            return inRoom.view;
        const key = album || title;
        let sum = 7;
        for (let i = 0; i < key.length; i++)
            sum = (sum * 31 + key.charCodeAt(i)) % 65521;
        return views[sum % views.length];
    }
    readonly property var pet: Painted.data.pets[onDesk.pet] ?? null
    readonly property string place: onDesk.place === "left" ? "left" : "right"
    readonly property var pose: pet?.[place] ?? null
    readonly property string petName: pet ? "pet-" + onDesk.pet + "-" + (pet.coats.includes(onDesk.coat) ? onDesk.coat : pet.coats[0]) + "-" + place : ""
    readonly property bool books: onDesk.books && !(pet && place === "right" && !pet.small)
    readonly property bool crate: onDesk.crate && !(pet && place === "left")
    readonly property real drop: pet?.small && place === "right" && !books ? Painted.data.booksHigh : 0

    readonly property real unit: Math.max(width / 1920, height / 1080)
    readonly property real density: Screen.devicePixelRatio
    readonly property var palette: Palette.build(artColors, settings.colour.strength)
    readonly property bool ready: pictures.ready && masks.ready && petLayer.ready && earLayer.ready && frontLayer.ready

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
            quiet: words.busy ? 1 : 0
        })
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
    Component.onCompleted: catchUp()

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
    property real speed: playing ? 1 : 0
    Behavior on speed {
        enabled: root.moves
        NumberAnimation {
            duration: 1600
            easing.type: Easing.InOutQuad
        }
    }

    Timer {
        property real last: 0
        interval: words.gliding ? Math.min(16, root.frameInterval) : root.frameInterval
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
            root.look(dt);
            root.ease(1 - Math.exp(-3 * dt));
            root.storm(dt);
        }
    }

    readonly property var layers: ["view-" + view, "window-" + inRoom.window, "table", inRoom.lamps === "none" ? "" : "lamps-" + inRoom.lamps,
        settings.covers.sleeves === "none" ? "sleeves-one" : "sleeves-three", onDesk.plant ? "plant" : "", "turntable-" + deck.finish,
        books ? "books" : "", crate ? "crate-back" : "", crate ? "crate" : ""]

    readonly property bool drawn: settings.covers.drawn ?? false
    readonly property int printing: !drawn ? 0 : settings.covers.style === "twotone" ? 2 : 1
    readonly property int standing: settings.covers.sleeves === "none" ? 1 : 3
    function bare(tones) {
        return "plain:" + tones.map(t => String(Palette.tone(palette, t[0], t[1]))).join(":");
    }

    component Baked: ShaderEffectSource {
        visible: false
        textureSize: Qt.size(Math.ceil(1920 * root.unit * root.density), Math.ceil(1080 * root.unit * root.density))
    }

    component Sleeves: Jackets {
        z: crate ? 8.5 : 4.5
        opacity: !crate || root.crate ? 1 : 0
        covers: coverBake
        plant: greenery
        drawn: root.printing
        shaded: root.onDesk.plant
        grid: 1 / (root.unit * root.density)
        count: crate ? 8 : root.standing
    }

    Image {
        id: greenery
        visible: false
        asynchronous: true
        source: Qt.resolvedUrl("../assets/plant.png")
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
        urls: {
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
        drawn: root.drawn
        style: root.settings.covers.style ?? "painted"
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
        playing: root.playing
        resting: root.resting
        progress: root.seenProgress
        curved: root.deck.arm === "curved"
        animate: root.moves && !root.instant
        unit: root.unit * root.density
    }

    ShaderEffect {
        id: scene
        width: 1920 * root.unit
        height: 1080 * root.unit
        anchors.centerIn: parent
        blending: false

        property var room: pictureBake
        property var mask: maskBake
        property var covers: coverBake
        property var arm: tonearm.picture
        property var pet: petBake
        property var ear: earBake
        property var front: frontBake

        property real time: root.time
        property real spin: root.spin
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
        property real vinyl: Math.max(0, ["black", "coloured", "marbled", "picture"].indexOf(root.deck.vinyl))
        property real grain: root.settings.colour.grain
        property real breath: sleeper.breath * (root.pet?.swell ?? 0)
        property real quiet: 0
        property real drawn: root.printing
        property point orb: root.seenWeather.orb ?? Qt.point(398, 150)
        property vector4d armFrame: Qt.vector4d(tonearm.frame[0], tonearm.frame[1], tonearm.frame[2], tonearm.frame[3])
        property vector4d petFrame: Qt.vector4d(root.stage[0], root.stage[1], root.stage[2], root.stage[3])
        property real pets: root.petName === "" ? 0 : 1
        property vector4d chest: root.pose ? Qt.vector4d(root.pose.chest[0], root.pose.chest[1], root.pose.chest[2] + root.drop, root.pose.chest[3]) : Qt.vector4d(0, 1, 0, 0)
        property vector4d ears: root.pose?.root ? Qt.vector4d(root.pose.root[0], root.pose.root[1] + root.drop, sleeper.ear * turn, root.pose.reach) : Qt.vector4d(0, 0, 0, 0)
        property real flap: sleeper.tip * turn
        readonly property real turn: (root.pose?.twitch ?? 0) * Math.PI / 180

        property color a0: root.palette.ambient[0]
        property color a1: root.palette.ambient[1]
        property color a2: root.palette.ambient[2]
        property color a3: root.palette.ambient[3]
        property color a4: root.palette.ambient[4]
        property color g0: root.palette.glow[0]
        property color g1: root.palette.glow[1]
        property color g2: root.palette.glow[2]
        property color g3: root.palette.glow[3]
        property color g4: root.palette.glow[4]
        property color w0: root.palette.wood[0]
        property color w1: root.palette.wood[1]
        property color w2: root.palette.wood[2]
        property color w3: root.palette.wood[3]
        property color w4: root.palette.wood[4]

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

        fragmentShader: Qt.resolvedUrl("../shaders/room.frag.qsb")
    }

    Item {
        width: 1920
        height: 1080
        anchors.centerIn: parent
        scale: root.unit

        LyricsPane {
            id: words
            x: root.settings.covers.sleeves === "none" ? 990 : 1036
            y: 68
            width: Math.min(590, root.sight.x + root.sight.width - x - 24)
            height: 540
            settings: root.settings.text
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
        }

        MouseArea {
            id: record
            x: 790
            y: 625
            width: 500
            height: 270
            enabled: root.deck.click
            cursorShape: Qt.PointingHandCursor
            onClicked: root.toggle()
        }

        MouseArea {
            id: nap
            readonly property var ends: root.pose ? [root.pose.root?.[0] ?? root.pose.chest[0], root.pose.chest[0]].sort((a, b) => a - b) : [0, 0]
            x: Math.max(root.sight.x, ends[0] - 90)
            y: (root.pose?.chest[2] ?? 0) + root.drop - 150
            width: Math.min(root.sight.x + root.sight.width, ends[1] + 90) - x
            height: 150
            enabled: root.pet !== null && root.onDesk.alive
            onClicked: sleeper.twitch()
        }

        Repeater {
            model: root.deck.remote ? Object.keys(Painted.data.controls) : []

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
            playing: root.playing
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
            onToggle: root.toggle()
            onNext: root.next()
            onPrevious: root.previous()
            onSeek: at => root.seek(at)
        }
    }
}
