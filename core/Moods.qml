import QtQuick
import Quickshell
import "mood.js" as Mood
import "../scene/palette.js" as Palette

Item {
    id: root

    property var urls: []
    property var names: ({})
    property var pins: ({})
    property var found: ({})
    property var reading: null
    readonly property var looks: {
        const out = {};
        for (const url in found)
            out[url] = Object.assign({}, found[url], pins[names[url]] ?? {});
        return out;
    }

    onUrlsChanged: next()

    function next() {
        const url = reading ? undefined : urls.find(u => u !== "" && !found[u]);
        if (url === undefined)
            return;
        reading = reader.createObject(root, {
            source: url,
            key: url
        });
        patience.restart();
    }

    function done(shares) {
        const url = reading.key, kept = {}, full = Object.keys(found).length > 60;
        for (const known in found)
            if (!full || urls.includes(known))
                kept[known] = found[known];
        kept[url] = Mood.choose(shares) ?? Mood.guess(url);
        found = kept;
        patience.stop();
        reading.destroy();
        reading = null;
        Qt.callLater(next);
    }

    Component {
        id: reader
        ColorQuantizer {
            // the source reads differently once a path has spaces in it
            property string key
            depth: 6
            rescaleSize: 64
            onColorsChanged: if (root.reading === this)
                root.done(Array.from(colors).map(Palette.toLch))
        }
    }
    Timer {
        id: patience
        interval: 4000
        onTriggered: root.done([])
    }
}
