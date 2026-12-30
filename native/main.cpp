#include "io.h"
#include "mpris.h"
#include "power.h"
#include "shell.h"
#include "windows.h"
#ifdef Q_OS_MACOS
#include "mac/mac.h"
#endif
#include <QDir>
#include <QFontDatabase>
#include <QGuiApplication>
#include <QLoggingCategory>
#include <QProcess>
#include <QQmlApplicationEngine>
#include <QSaveFile>
#include <QStandardPaths>
#include <cstdio>
#include <dlfcn.h>

int tool(const QStringList &given);

static const char *HELP = R"(musicroom [room|desk|covers|turntable|text|colour|behaviour]   the settings
musicroom run                                                  the room, until it is closed
musicroom start|stop|toggle|play|fetch|status                  the room in the background
musicroom autostart on|off|status                              start it at login
)";

#ifndef Q_OS_MACOS
// the system's OpenSSL gets security updates, the one in the AppImage is only for systems without
static void encrypt() {
    if (dlopen("libssl.so.3", RTLD_NOW | RTLD_GLOBAL))
        return;
    const QString spare = QFileInfo(QFile::symLinkTarget("/proc/self/exe")).path() + "/../lib/spare/";
    for (const char *name : {"libcrypto.so.3", "libssl.so.3"})
        dlopen(QFile::encodeName(spare + name).constData(), RTLD_NOW | RTLD_GLOBAL);
}
#endif

static int fail(const char *why) {
    fprintf(stderr, "%s\n", why);
    return 1;
}

static QString share() {
    const QString set = qEnvironmentVariable("MUSICROOM_SHARE");
#ifdef Q_OS_MACOS
    const QString usual = "/../Resources/share";
#else
    const QString usual = "/../share/musicroom";
#endif
    return set.isEmpty() ? QDir::cleanPath(QCoreApplication::applicationDirPath() + usual) : set;
}

// somebody may run the plugin in DankMaterialShell instead
static bool dms(const QStringList &call, QString *answer) {
#ifdef Q_OS_MACOS
    return false;
#endif
    const QString cli = QStandardPaths::findExecutable("dms");
    if (cli.isEmpty())
        return false;
    QProcess process;
    process.setStandardErrorFile(QProcess::nullDevice());
    process.start(cli, QStringList{"ipc", "call"} + call);
    if (!process.waitForFinished(4000)) {
        process.kill();
        process.waitForFinished();
        return false;
    }
    QStringList lines;
    for (const QString &line : QString::fromUtf8(process.readAllStandardOutput()).split('\n'))
        if (!line.contains("Target not found") && !line.contains(" INFO "))
            lines << line;
    *answer = lines.join('\n').trimmed();
    return true;
}
static bool dmsRuns() {
    QString answer;
    return dms({"musicRoom", "status"}, &answer) && answer.contains("\"showing\"");
}
static bool ownRuns() {
    return IpcHandler::ask("room", {"musicRoom", "status"});
}

#ifdef Q_OS_MACOS
static QString startFile() {
    return QDir::homePath() + "/Library/LaunchAgents/io.github.seb-06.musicroom.plist";
}

static QByteArray startText() {
    return R"(<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>io.github.seb-06.musicroom</string>
    <key>ProgramArguments</key>
    <array>
        <string>)" + self().toHtmlEscaped().toUtf8() + R"(</string>
        <string>run</string>
    </array>
    <key>RunAtLoad</key>
    <true/>
    <key>ProcessType</key>
    <string>Interactive</string>
</dict>
</plist>
)";
}
#else
static QString startFile() {
    return QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation) + "/autostart/musicroom.desktop";
}

static QByteArray startText() {
    const QString program = QString(self()).replace('\\', "\\\\\\\\").replace('"', "\\\\\"").replace('`', "\\\\`").replace('$', "\\\\$").replace('%', "%%");
    return "[Desktop Entry]\nType=Application\nName=Music Room\nExec=\"" + program.toUtf8() + "\" start\nIcon=musicroom\nNoDisplay=true\n";
}
#endif

static int autostart(const QString &how, bool quiet = false) {
    if (how == "on") {
        QDir().mkpath(QFileInfo(startFile()).path());
        QSaveFile file(startFile());
        const QByteArray text = startText();
        if (!file.open(QIODevice::WriteOnly) || file.write(text) != text.size() || !file.commit())
            return fail("could not write the autostart file");
    } else if (how == "off") {
        QFile::remove(startFile());
    } else if (how != "status") {
        return fail(HELP);
    }
    if (!quiet)
        puts(QFile::exists(startFile()) ? "on" : "off");
    return 0;
}

// the AppImage may have been moved or replaced since
static void follow() {
    QFile file(startFile());
    if (self().endsWith(".AppImage") && file.open(QIODevice::ReadOnly) && file.readAll().contains(".AppImage\" start"))
        autostart("on", true);
}

static int command(const QString &what, const QStringList &rest) {
    if (what == "autostart")
        return autostart(rest.value(0, "status"));
    if (what == "start") {
        if (ownRuns() || dmsRuns())
            return 0;
        QProcess room;
        room.setProgram(self());
        room.setArguments({"run"});
        room.setStandardInputFile(QProcess::nullDevice());
        room.setStandardOutputFile(QProcess::nullDevice());
        room.setStandardErrorFile(QProcess::nullDevice());
        return room.startDetached() ? 0 : fail("could not start");
    }
    if (what == "stop") {
        if (ownRuns()) {
            IpcHandler::ask("room", {"quit"});
            return 0;
        }
        QString answer;
        if (dmsRuns())
            dms({"plugins", "disable", "musicRoom"}, &answer);
        return 0;
    }
    QString answer;
    if (!IpcHandler::ask("room", {"musicRoom", what}, &answer) && !(dmsRuns() && dms({"musicRoom", what}, &answer)))
        return fail("Music Room is not running, start it with: musicroom start");
    if (!answer.isEmpty())
        puts(qPrintable(answer));
    return 0;
}

static void teach() {
    const auto one = [](auto *made) { return [made](QQmlEngine *, QJSEngine *) -> QObject * { QQmlEngine::setObjectOwnership(made, QQmlEngine::CppOwnership); return made; }; };
    const QUrl parts = QUrl::fromLocalFile(share() + "/native/");
    qmlRegisterType<Bag>("Quickshell", 1, 0, "ShellRoot");
    qmlRegisterType<Bag>("Quickshell", 1, 0, "Singleton");
    qmlRegisterType<Variants>("Quickshell", 1, 0, "Variants");
    qmlRegisterType<Region>("Quickshell", 1, 0, "Region");
    qmlRegisterType<ColorQuantizer>("Quickshell", 1, 0, "ColorQuantizer");
    qmlRegisterType<PanelWindow>("Quickshell", 1, 0, "PanelWindow");
    qmlRegisterType(parts.resolved(QUrl("FloatingWindow.qml")), "Quickshell", 1, 0, "FloatingWindow");
    qmlRegisterSingletonType<Shell>("Quickshell", 1, 0, "Quickshell", one(new Shell(qApp)));
    qmlRegisterUncreatableMetaObject(ExclusionMode::staticMetaObject, "Quickshell", 1, 0, "ExclusionMode", "");
    qmlRegisterType<Process>("Quickshell.Io", 1, 0, "Process");
    qmlRegisterType<StdioCollector>("Quickshell.Io", 1, 0, "StdioCollector");
    qmlRegisterType<FileView>("Quickshell.Io", 1, 0, "FileView");
    qmlRegisterType<IpcHandler>("Quickshell.Io", 1, 0, "IpcHandler");
    qmlRegisterType(parts.resolved(QUrl("ClippingRectangle.qml")), "Quickshell.Widgets", 1, 0, "ClippingRectangle");
    qmlRegisterUncreatableType<WlrLayershell>("Quickshell.Wayland", 1, 0, "WlrLayershell", "");
    qmlRegisterUncreatableMetaObject(WlrLayer::staticMetaObject, "Quickshell.Wayland", 1, 0, "WlrLayer", "");
    qmlRegisterUncreatableMetaObject(WlrKeyboardFocus::staticMetaObject, "Quickshell.Wayland", 1, 0, "WlrKeyboardFocus", "");
    qmlRegisterSingletonType<ToplevelManager>("Quickshell.Wayland", 1, 0, "ToplevelManager", one(new ToplevelManager(qApp)));
    qmlRegisterSingletonType<Hyprland>("Quickshell.Hyprland", 1, 0, "Hyprland", one(new Hyprland(qApp)));
    qmlRegisterSingletonType<UPower>("Quickshell.Services.UPower", 1, 0, "UPower", one(new UPower(qApp)));
    qmlRegisterSingletonType<Mpris>("Quickshell.Services.Mpris", 1, 0, "Mpris", one(new Mpris(qApp)));
    qmlRegisterUncreatableMetaObject(MprisPlaybackState::staticMetaObject, "Quickshell.Services.Mpris", 1, 0, "MprisPlaybackState", "");
    qRegisterMetaType<Edges *>();
    qRegisterMetaType<ObjectList *>();
}

int main(int argc, char **argv) {
    static const QStringList pages{"room", "desk", "covers", "turntable", "text", "colour", "behaviour"}, commands{"start", "stop", "toggle", "play", "fetch", "status", "autostart"};
#ifndef Q_OS_MACOS
    encrypt();
#else
    if (qEnvironmentVariableIsEmpty("XDG_RUNTIME_DIR")) {
        const QString folder = QDir::homePath() + "/Library/Caches/musicroom";
        QDir().mkpath(folder);
        QFile::setPermissions(folder, QFile::ReadOwner | QFile::WriteOwner | QFile::ExeOwner);
        qputenv("XDG_RUNTIME_DIR", folder.toLocal8Bit());
    }
#endif
    const QString what = argc > 1 ? QString::fromLocal8Bit(argv[1]) : QString();
    if (what == "--tool" || commands.contains(what)) {
        QCoreApplication app(argc, argv);
        const QStringList rest = app.arguments().mid(2);
        return what == "--tool" ? tool(rest) : command(what, rest);
    }
    const bool room = what == "run";
    if (!room && !what.isEmpty() && !pages.contains(what)) {
        const bool asked = what == "--help" || what == "-h" || what == "help";
        fputs(HELP, asked ? stdout : stderr);
        return asked ? 0 : 2;
    }

#ifdef Q_OS_MACOS
    QGuiApplication app(argc, argv);
    QQmlApplicationEngine engine;
    if (room)
        hideFromDock([] { QProcess::startDetached(self(), {}); });
    else
        showInDock();
#else
    if (qEnvironmentVariableIsEmpty("WAYLAND_DISPLAY") && qEnvironmentVariableIsEmpty("WAYLAND_SOCKET"))
        return fail("Music Room needs a Wayland session, this one is X11 or has no screen");

    // Qt parts of the desktop do not fit this one, but programs opened from here still want them
    static const QList<QByteArray> foreign{"QT_PLUGIN_PATH", "QT_QPA_PLATFORM_PLUGIN_PATH", "QML_IMPORT_PATH", "QML2_IMPORT_PATH", "QT_QPA_PLATFORM"};
    QHash<QByteArray, QByteArray> before;
    for (const QByteArray &name : foreign)
        if (qEnvironmentVariableIsSet(name)) {
            before[name] = qgetenv(name);
            qunsetenv(name);
        }
    qputenv("QT_QPA_PLATFORM", "wayland");
    QLoggingCategory::setFilterRules("qt.qpa.services=false");
    QGuiApplication app(argc, argv);
    QQmlApplicationEngine engine;
    qunsetenv("QT_QPA_PLATFORM");
    for (auto one = before.cbegin(); one != before.cend(); ++one)
        qputenv(one.key(), one.value());
#endif
    app.setApplicationName("musicroom");
    app.setApplicationDisplayName("Music Room");
    app.setDesktopFileName(room ? "musicroom-room" : "musicroom");
    app.setQuitOnLastWindowClosed(false);

    if (room) {
        if (ownRuns())
            return fail("Music Room is already running");
        if (dmsRuns())
            return fail("Music Room already runs in DMS");
        if (!canLieBehind())
            return fail("This desktop does not let programs draw the wallpaper (it has no layer shell). GNOME is one of them.");
    } else {
        if (IpcHandler::ask("app", {"app", "open", what}))
            return 0;
        qputenv("MUSICROOM_SECTION", what.toLocal8Bit());
        qputenv("MUSICROOM_BARRED", canLieBehind() || dmsRuns() ? "no" : "yes");
    }
    IpcHandler::listen(room ? "room" : "app");
    follow();

    for (const QFileInfo &font : QDir(share() + "/fonts").entryInfoList({"*.ttf"}))
        QFontDatabase::addApplicationFont(font.filePath());
    teach();
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app, [] { QCoreApplication::exit(1); }, Qt::QueuedConnection);
    engine.load(QUrl::fromLocalFile(share() + (room ? "/alone.qml" : "/shell.qml")));
    return app.exec();
}
