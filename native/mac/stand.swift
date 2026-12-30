// stand cover : a window over the whole screen
// stand player : a player as macOS knows them, with a song and a cover
import AppKit
import MediaPlayer

let app = NSApplication.shared
setvbuf(stdout, nil, _IOLBF, 0)
var window: NSWindow?
var at = 30.0
var since = Date()

func tell(_ playing: Bool) {
    let picture = NSImage(size: NSSize(width: 300, height: 300), flipped: false) { all in
        NSColor.systemOrange.setFill()
        all.fill()
        NSColor.systemBlue.setFill()
        NSBezierPath(ovalIn: all.insetBy(dx: 60, dy: 60)).fill()
        return true
    }
    let centre = MPNowPlayingInfoCenter.default()
    centre.nowPlayingInfo = [
        MPMediaItemPropertyTitle: "Yellow", MPMediaItemPropertyArtist: "Coldplay", MPMediaItemPropertyAlbumTitle: "Parachutes",
        MPMediaItemPropertyPlaybackDuration: 269.0, MPNowPlayingInfoPropertyElapsedPlaybackTime: at, MPNowPlayingInfoPropertyPlaybackRate: playing ? 1.0 : 0.0,
        MPMediaItemPropertyArtwork: MPMediaItemArtwork(boundsSize: picture.size) { _ in picture },
    ]
    centre.playbackState = playing ? .playing : .paused
    since = Date()
}

func order(_ name: String, _ playing: @escaping () -> Bool) -> (MPRemoteCommandEvent) -> MPRemoteCommandHandlerStatus {
    return { _ in
        print("order:", name)
        if MPNowPlayingInfoCenter.default().playbackState == .playing { at += Date().timeIntervalSince(since) }
        tell(playing())
        return .success
    }
}

if CommandLine.arguments.last == "cover" {
    app.setActivationPolicy(.regular)
    window = NSWindow(contentRect: NSScreen.main!.frame, styleMask: .borderless, backing: .buffered, defer: false)
    window!.backgroundColor = .darkGray
    window!.orderFrontRegardless()
} else {
    app.setActivationPolicy(.accessory)
    let orders = MPRemoteCommandCenter.shared()
    orders.playCommand.addTarget(handler: order("play") { true })
    orders.pauseCommand.addTarget(handler: order("pause") { false })
    orders.togglePlayPauseCommand.addTarget(handler: order("toggle") { MPNowPlayingInfoCenter.default().playbackState != .playing })
    tell(true)
}
app.run()
