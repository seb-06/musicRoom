import QtQuick
import qs.Common
import qs.Services

Host {
    id: root
    name: "dms"

    player: MprisController.activePlayer
    length: MprisController.activePlayerStableLength || (player?.lengthSupported ? player.length : 0)
    preview: !!player && MprisController.isFirefoxYoutubeHoverPreview(player)

    art: TrackArtService.resolvedArtUrl
    artColors: TrackArtService.artwork.colors
    artLoading: TrackArtService.loading
    Connections {
        target: TrackArtService
        function onArtworkChanged() {
            root.artworkChanged();
        }
    }

    property bool positionHeld: false
    onShowingChanged: {
        holdPosition(showing);
        retheme.restart();
    }
    function holdPosition(hold) {
        if (hold === positionHeld)
            return;
        positionHeld = hold;
        hold ? MprisController.addPositionRef() : MprisController.removePositionRef();
    }

    // lyrics ----------------------------------------------------------------
    LyricsSubscription {
        active: root.wantsLyrics
    }
    words: LyricsService.controller
    function otherLyrics(then) {
        const source = words.source, others = [];
        const ask = (method, more, use) => DMSService.sendRequest(method, Object.assign({}, words.requestedQuery, {
                allowNetwork: false
            }, more), reply => use(reply.error ? {} : reply.result ?? {}));
        ask("lyrics.choices", {}, known => {
            const rest = known.chosen ? [] : (known.choices ?? []).filter(c => c.source !== source && !c.problem);
            let open = rest.length;
            for (const choice of rest)
                ask("lyrics.get", {
                    providers: [choice.source]
                }, found => {
                    others.push({
                        source: choice.source,
                        lines: found.synced ?? []
                    });
                    if (--open === 0)
                        then(others);
                });
        });
    }

    // weather ---------------------------------------------------------------
    property bool weatherHeld: false
    onWantsWeatherChanged: holdWeather(wantsWeather)
    function holdWeather(hold) {
        if (hold === weatherHeld)
            return;
        weatherHeld = hold;
        hold ? WeatherService.addRef() : WeatherService.removeRef();
    }
    sky: WeatherService.weather?.available ? WeatherService.weather.wCode : null
    function sun(date) {
        return WeatherService.getSunTimes(date);
    }

    // system colours --------------------------------------------------------
    colors: [Theme.primary, Theme.secondary, Theme.tertiary, Theme.surfaceContainer, Theme.surface]
    property string themedKey: ""
    onArtChanged: retheme.restart()
    onRecolorChanged: retheme.restart()

    Timer {
        id: retheme
        interval: 2200
        onTriggered: root.syncTheme()
    }

    function syncTheme() {
        const want = showing && recolor && Theme.currentTheme === Theme.dynamic && art.startsWith("file://") ? decodeURIComponent(art.slice(7)) : "";
        if (want === themedArt || (showing && recolor && want === ""))
            return;
        if (Theme.workerRunning) {
            retheme.restart();
            return;
        }
        themedArt = want;
        if (want === "") {
            themedKey = "";
            Theme.generateSystemThemesFromCurrentTheme();
            return;
        }
        Theme.setDesiredTheme("image", want, Theme.isLightMode, SettingsData.iconTheme, SettingsData.matugenScheme, null);
        themedKey = Theme.workerRunning ? Theme._matugenRunKey : CacheData.matugenAppliedKey;
    }

    Connections {
        target: Theme
        function onMatugenCompleted(mode, result) {
            if (root.themedArt === "" || result === "error" || Theme._matugenRunKey === root.themedKey)
                return;
            root.themedArt = "";
            retheme.restart();
        }
    }

    Component.onDestruction: {
        holdPosition(false);
        holdWeather(false);
        if (themedArt !== "")
            Theme.generateSystemThemesFromCurrentTheme();
    }

    function asleep(screen) {
        return IdleService.isShellLocked || IdleService.monitorsOff || CompositorService.fullscreenToplevelOnScreen(screen);
    }
}
