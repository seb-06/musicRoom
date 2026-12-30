import QtQuick

Page {
    id: root

    readonly property bool words: Hub.value("text.lyrics") ?? false

    section: "text"
    title: "Lyrics"
    note: "The words on the window and the song below them"

    Group {
        title: "Show"
        Toggle {
            path: "text.lyrics"
            label: "Lyrics"
        }
        Toggle {
            path: "text.karaoke"
            label: "Light up word by word"
            note: "For songs that have the timing of every word"
            usable: root.words
        }
        Toggle {
            path: "text.title"
            label: "Song, artist and album"
        }
        Toggle {
            path: "text.progress"
            label: "Progress line"
        }
    }
    Group {
        title: "Text"
        Slide {
            path: "text.size"
            label: "Size"
            from: 0.7
            to: 1.4
            step: 0.05
            show: v => Math.round(v * 100) + " %"
        }
        Slide {
            path: "text.depth"
            label: "Depth"
            note: "Turns the letters into solid blocks"
            from: 0
            to: 1
            step: 0.05
            show: v => v === 0 ? "flat" : Math.round(v * 100) + " %"
        }
        Chips {
            path: "text.align"
            label: "Alignment"
            options: [["left", "Left"], ["centre", "Centre"], ["right", "Right"]].map(o => ({
                        value: o[0],
                        label: o[1]
                    }))
        }
        FontPick {
            path: "text.font"
        }
    }
    Group {
        title: "Timing"
        span: 2
        Toggle {
            path: "text.match"
            visible: !Hub.alone
            label: "Compare the lyrics sources"
            note: "When most of them agree on a different time, the words move there"
            usable: root.words
        }
        Label {
            width: parent.width
            visible: root.words && text !== ""
            text: {
                const from = Hub.news.words ?? "", late = Hub.news.late ?? 0;
                return from === "" ? "" : "This song: " + from + (Math.abs(late) < 0.05 ? "" : ", moved " + Math.abs(late).toFixed(2).replace(/0$/, "") + " s " + (late > 0 ? "earlier" : "later"));
            }
            font.pixelSize: 13
            color: Hub.dim
        }
        Slide {
            path: "text.offset"
            label: "Lyrics come"
            note: "Helps when the words are always a little early or late, for example with Bluetooth headphones"
            from: -3000
            to: 3000
            step: 50
            show: v => v === 0 ? "in time" : (Math.abs(v) / 1000).toFixed(2).replace(/0$/, "") + (v > 0 ? " s earlier" : " s later")
            usable: root.words
        }
    }
}
