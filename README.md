# Music Room

While music plays, the wallpaper turns into an illustrated listening room: the album on a turntable, lyrics on the window, your weather outside, and everything lit in the colours of the cover. When the music stops, your own wallpaper comes back.

A plugin for [DankMaterialShell](https://danklinux.com) on Hyprland, with its own settings app.

![The room](docs/room.jpg)

## What it does

- The current cover is on the sleeve and the record label, the two sleeves behind it show the albums before.
- The tonearm lifts, swings over and lowers by itself, moves inwards with the song and goes back to its rest when you stop.
- Lyrics follow the song, word by word where the timing exists.
- Rain, snow, fog, thunder, sunset and the phase of the moon follow the real weather through DMS.
- While music plays, DMS can take its colours from the cover. Your own colours come back afterwards.
- A cat, dachshund, corgi, rabbit or hedgehog sleeps on the table.

Click the record to play or pause. The buttons, the dial, the slider and the lever open a small player with skip and seek. Click a pet to tickle it.

## Install

Needs DMS 2, Quickshell and Lua 5.4.

```sh
./install.sh
systemctl --user restart dms.service
dms ipc call plugins enable musicRoom
```

`install.sh` only creates links, so this folder has to stay where it is.

## Settings

Open **Music Room** from the launcher or run `musicroom`. A page can be opened directly, for example `musicroom desk`.

![Settings](docs/settings.jpg)

Everything is saved in `~/.config/musicroom/settings.lua`. Edit it by hand if you like, changes show up as soon as you save. Comments stay, and values may be code. The app then leaves them alone and shows a lock:

```lua
desk = {
    pet = os.getenv("HOSTNAME") == "laptop" and "hedgehog" or "dachshund",
},
```

Covers of the last 24 albums are kept in `~/.cache/musicroom/covers`. Pictures for the record box are only read from the folder you choose.

## Power

While the room is visible it is redrawn 30 times a second, and Hyprland redraws everything blurred on top of it each time. Behind a tiled window it turns into a still picture that only changes with the song. The frame rate is on the Behaviour page.

With the hyprglass plugin and `hg.layer("*")`, exclude the full-screen layers. Glass behind them is never visible but costs more than the room itself:

```lua
hg.layer("music-room", { exclude = true })
hg.layer("quickshell", { exclude = true })
```

## Commands

| Command | |
| --- | --- |
| `musicroom [page]` | open the settings, pages are `room desk covers turntable text colour behaviour` |
| `dms ipc call musicRoom toggle` | room off or on until DMS restarts |
| `dms ipc call musicRoom status` | what it is doing right now |

## Layout

| Folder | |
| --- | --- |
| `MusicRoom.qml` | the plugin: player, lyrics, weather, theme, wallpaper windows |
| `scene/`, `shaders/` | the room itself |
| `core/` | settings, remembered covers, weather |
| `config/` | the list of settings and the tool that edits the Lua file |
| `app/`, `shell.qml` | the settings app |
| `tools/` | paints the artwork |
| `tests/` | tests |

The artwork is painted by code. The pictures in `assets/` store tone, warmth and material instead of colours, and the shader turns those into the palette of the current cover. After a change in `tools/studio`, run `python3 tools/paint.py [layer ...]` (numpy, Pillow, pycairo). After a change to a shader:

```sh
qsb-qt6 --glsl "300 es,330" -o shaders/room.frag.qsb shaders/room.frag
```
