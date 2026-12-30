# What the AppImage brings along

| | Licence | Source |
| --- | --- | --- |
| Qt 6 | LGPL 3 | https://download.qt.io |
| LayerShellQt | LGPL 3 | https://github.com/KDE/layer-shell-qt |
| Lua 5.4 | MIT | https://www.lua.org |
| OpenSSL 3 | Apache 2 | https://www.openssl.org |
| ICU | Unicode | https://icu.unicode.org |
| MIT Kerberos, libxkbcommon, Brotli | MIT | Ubuntu 22.04 |
| e2fsprogs (libcom_err) | MIT | Ubuntu 22.04 |
| keyutils | LGPL 2.1 | Ubuntu 22.04 |
| Inter | OFL 1.1 | https://github.com/rsms/inter |
| wlr-foreign-toplevel-management protocol | MIT style | https://gitlab.freedesktop.org/wlroots/wlr-protocols |

The libraries are unchanged and lie as separate files in `usr/lib`. `MusicRoom-x86_64.AppImage --appimage-extract` unpacks them, so they can be replaced by your own builds. `Containerfile` and `appimage.sh` show how everything is put together.
