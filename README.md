# Music Room

While music plays, the wallpaper turns into an illustrated listening room: the album on a turntable, lyrics on the window, your weather outside, and everything lit in the colours of the cover. Ten minutes after the music stops, your own wallpaper comes back.

For macOS and for Linux on Wayland, there on its own or as a plugin for [DankMaterialShell](https://danklinux.com) (DMS). With its own settings app.

Coded by [Claude](https://claude.com/claude-code), with [seb-06](https://github.com/seb-06) supervising.

![The room](docs/room.jpg)

## What it does

- The current cover is on the sleeve and the record label. The two albums before it stand behind it, older ones move on into the record box and are still there after a restart.
- Covers can be redrawn as worn album jackets that fit the room.
- The album can decide what is outside the window and how its cover is drawn.
- The tonearm lifts, swings over and lowers by itself, moves inwards with the song and goes back to its rest when you stop.
- Lyrics follow the song, word by word where the timing exists. With DMS the timing is compared with other lyrics sources and corrected when it is off.
- Rain, snow, fog, thunder, sunset and the phase of the moon follow the real weather.
- With DMS, the whole desktop can take its colours from the cover while music plays. Your own colours come back afterwards.
- Videos run on a small television that takes the place of the turntable.
- Philips Hue lamps can join in.
- A cat, dachshund, corgi, rabbit or hedgehog sleeps on the table. The dachshund has a mind of his own.

Click the record to play or pause. The buttons, the dial, the slider and the lever open a small player with skip and seek, a second click closes it. Click a pet to tickle it.

On the Turntable page the music can be told to wait for the needle. It then stops when the arm lifts and starts when the needle lands.

## Install

The room and the settings are the same everywhere. On Linux there are two ways, the AppImage and the DMS plugin.

### macOS

For Macs with an Apple chip, tested on macOS 26 Tahoe. With [Homebrew](https://brew.sh):

```sh
brew install seb-06/tap/musicroom
musicroom
```

The first command builds Music Room on your Mac. The second opens the settings. Press **Turn it on** there, and switch on **Start when you log in** on the Behaviour page. For the weather outside, enter your town on the Room page.

The room lies behind the desktop icons on every Space. What plays comes from [media-control](https://github.com/ungive/media-control), so everything that shows up as playing in the Control Centre works, Music, Spotify and browsers for example. Desktop icons that lie on the record, the controls or the pet cannot be clicked while the room is there.

To update, run `brew upgrade musicroom`, then `musicroom stop` and `musicroom start`. To remove it, switch off the start at login, then run `musicroom stop` and `brew uninstall musicroom`.

### AppImage for Linux

For Wayland desktops that let programs draw the wallpaper. Tested on Hyprland. KDE Plasma, Sway and niri should work too, GNOME does not. Nothing else has to be installed.

Download [MusicRoom-x86_64.AppImage](https://github.com/seb-06/musicRoom/releases/latest/download/MusicRoom-x86_64.AppImage), then:

```sh
chmod +x MusicRoom-x86_64.AppImage
./MusicRoom-x86_64.AppImage
```

The settings open. Press **Turn it on** there, and switch on **Start when you log in** on the Behaviour page. Hyprland, Sway and niri may need `MusicRoom-x86_64.AppImage start` in their own config for that. For the weather outside, enter your town on the Room page.

To update, replace the file. To remove it, switch off the start at login and delete the file. All commands below work with the file in place of `musicroom`.

### DMS plugin for Linux

For [DankMaterialShell](https://danklinux.com) 2. The desktop then takes its colours from the cover as well, and more lyrics sources are compared. Needs Lua 5.4, curl, and Python 3 for the rain radar.

Download `music-room-1.2.0.tar.gz` from the [releases](https://github.com/seb-06/musicRoom/releases), then:

```sh
tar xf music-room-1.2.0.tar.gz
music-room-1.2.0/install.sh
```

Then restart DMS and switch it on:

```sh
systemctl --user restart dms.service
dms ipc call plugins enable musicRoom
```

It is copied to `~/.local/share/musicroom`, so the download can be deleted afterwards. A newer version is installed the same way and keeps your settings. To remove it, run `~/.local/share/musicroom/install.sh uninstall`.

In a git checkout `install.sh` only creates links, so that folder has to stay where it is.

With [Quickshell](https://quickshell.org) the same download also runs without DMS and without the AppImage: `install.sh alone`, then `musicroom start`.

## Settings

Open **Music Room** from the launcher or run `musicroom`. A page can be opened directly, for example `musicroom desk`.

![Settings](docs/settings.jpg)

Everything is saved in `~/.config/musicroom/settings.lua`. Edit it by hand if you like, changes show up as soon as you save. Comments stay, and values may be code. The app then leaves them alone and shows a lock:

```lua
desk = {
    pet = os.getenv("HOSTNAME") == "laptop" and "hedgehog" or "dachshund",
},
```

What stands on the table is up to you. In the corner it is a plant, a desk lamp or a glowing sphere:

![The corner](docs/corner.jpg)

Covers of the last 24 albums are kept in `~/.cache/musicroom/covers`. Pictures for the record box are only read from the folder you choose.

## Drawn covers

An experiment, on the Covers page. Covers become album jackets made for this room, with an edge, an opening and shadows, in one of eight styles:

![The eight styles](docs/covers.jpg)

Wear is a range. Every album gets its own level between the two handles and keeps it. With both handles in the same place all jackets are equally worn.

## The album decides

The view on the Room page and the drawing style on the Covers page can both be set to **Album decides**. The room then looks at the colours of the cover. A dark one gets the city, a bright blue one the coast, large flat colours become cut paper, black and white becomes a woodcut. All of this happens on your computer, nothing is looked up.

The settings show what was chosen and why. If you see it differently, give the album a look of its own there, and it keeps it.

## Videos

![The television](docs/television.jpg)

Switch on **Watch them on a small television** on the Behaviour page. While a browser or video player runs something that is not an album, the television shows its thumbnail, or static when there is none. A small player sits at the bottom of the picture, and the room wears your desktop colours. Clips under a minute are left out.

## Philips Hue

On the Colours page, choose the rooms whose lamps should join in. While music plays they take on the colours of the cover. Only lamps that are switched on and can show colours take part, and their brightness stays as it is. When the room goes, each one gets its own light back, and a lamp you change yourself in between is left alone. If DMS stops in the middle, they get it back at the next start.

This is off until you switch it on. It needs [openhue](https://www.openhue.io/cli/openhue-cli), paired with your bridge once through `openhue setup`.

## Rain radar

Forecasts often miss light rain. Music Room therefore corrects the usual forecast with what the German rain radar measures right now. On its own it always does that. With DMS it is an extra weather source: in the DMS settings under Weather, switch on **Rain radar (Germany)** and move it to the top. The weather widget then uses it too. Outside Germany it is a plain forecast.

The forecast comes from [Open-Meteo](https://open-meteo.com), which gets your place to about a kilometre. The radar comes from [Bright Sky](https://brightsky.dev), which only gets the region, about ten kilometres.

## What goes over the network

On its own, Music Room asks [LRCLIB](https://lrclib.net) for lyrics with the title, artist, album and length of the song, downloads the cover when the player only gives a link, and sends your town to Open-Meteo if you entered one. Switching off lyrics or leaving the town empty stops that. With DMS, lyrics and covers go through DMS.

## Data from strangers

Titles, covers and lyrics come from websites and databases anybody can write to. Texts are shown as plain text and have a limit, only real pictures up to 50 MB become covers, and nothing of it is ever run as a command. Everything from the network comes encrypted, except covers for which the player itself names an unencrypted address. If you find a hole, please report it under [Security](https://github.com/seb-06/musicRoom/security).

## Power

While the room is visible it is redrawn 30 times a second, and Hyprland redraws everything blurred on top of it each time. Behind a tiled window it turns into a still picture that only changes with the song. On macOS it does so while windows cover about two thirds of the desktop. The frame rate is on the Behaviour page. Drawn covers are painted once per album and cost nothing after that.

On battery it draws 12 frames a second, and on sharp displays fewer pixels. It can also stand still there, or go on as usual, see **On battery** on the Behaviour page.

With the hyprglass plugin and `hg.layer("*")`, exclude the full-screen layers. Glass behind them is never visible but costs more than the room itself:

```lua
hg.layer("music-room", { exclude = true })
hg.layer("quickshell", { exclude = true })
```

## Commands

| Command | |
| --- | --- |
| `musicroom [page]` | open the settings, pages are `room desk covers turntable text colour behaviour` |
| `musicroom start`, `musicroom stop` | room on or off for good, with or without DMS |
| `musicroom toggle` | room off or on until the next login |
| `musicroom play` | play or pause, and wait for the needle if you want that. Good for a media key |
| `musicroom status` | what it is doing right now |

## Layout

| Folder | |
| --- | --- |
| `Room.qml` | what happens when, and the wallpaper windows |
| `hosts/` | player, covers, lyrics, weather and colours, once from DMS and once without it |
| `MusicRoom.qml`, `alone.qml` | the plugin and the program of its own |
| `scene/`, `shaders/` | the room itself |
| `core/` | settings, remembered covers, moods, videos, lamps, weather, rain radar, lyrics timing |
| `config/` | the list of settings and the tool that edits the Lua file |
| `app/`, `shell.qml` | the settings app |
| `native/` | the program for macOS and inside the AppImage, with the Homebrew recipe in `mac/`. It offers the parts of Quickshell the room uses under the same names, so all other files are shared |
| `tools/` | paints the artwork, and `package.sh` packs a release |
| `tests/` | tests |

The artwork is painted by code. The pictures in `assets/` store tone, warmth and material instead of colours, and the shader turns those into the palette of the current cover. After a change in `tools/studio`, run `python3 tools/paint.py [layer ...]` (numpy, Pillow, pycairo). After a change to a shader:

```sh
qsb-qt6 --glsl "300 es,330" -o shaders/room.frag.qsb shaders/room.frag
```

The room has a second version with the light of the desk lamp and the sphere, which is only used while one of them stands there:

```sh
qsb-qt6 --glsl "300 es,330" -D LIT -o shaders/room-lit.frag.qsb shaders/room.frag
```

The AppImage is built in a container, so only podman or docker is needed:

```sh
native/appimage.sh
```

GitHub builds the macOS edition after every change, tries it on a Mac and keeps pictures of it, see `.github/workflows/macos.yml`. On a Mac, `native/mac/try.sh PROGRAM FOLDER` does the same.

Tests:

```sh
lua tests/settings.lua
python3 tests/radar.py
for t in timing mood kind hue gait lyrics; do node tests/$t.mjs; done
tests/covers.sh
tests/lamps.sh
```

The last two give strange files and orders to the scripts, or to the built-in version when a program is named after them.

## Planned for 2.0

- Look up genre and year online, only if you allow it. The album then decides better, and old records can look their age.
- A second scene that continues the room on a second monitor.

## Later

- An edition for Windows, built from source on your own computer.

## Licence

[MIT](LICENSE). The AppImage also contains Qt and a few other libraries, see [THIRD-PARTY.md](native/THIRD-PARTY.md).
