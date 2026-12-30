import QtQuick

// what the room asks of the desktop it runs on
Item {
    property string name: ""

    // what the room wants, set by the room
    property bool showing: false
    property bool wantsLyrics: false
    property bool wantsWeather: false
    property bool recolor: false
    property string place: ""

    // player
    property var player: null
    property real length: 0
    property bool preview: false

    // cover, artworkChanged comes when it is complete
    property string art: ""
    property var artColors: []
    property bool artLoading: false
    signal artworkChanged

    // synced, state, lines, source, attributionName, shownTime(), and activeIndex if somebody counts already
    property var words: null
    function otherLyrics(then) {
        then([]);
    }

    // weather code of the WMO
    property var sky: null
    property string placeName: ""
    function sun(date) {
        return null;
    }

    // primary, secondary, tertiary and two backgrounds
    property list<color> colors
    property string themedArt: ""

    function asleep(screen) {
        return false;
    }
}
