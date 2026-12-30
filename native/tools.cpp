// what the plugin does with shell scripts, Python and Lua, with the same commands and answers
#include "shell.h"
#include <QCoreApplication>
#include <QCryptographicHash>
#include <QDateTime>
#include <QDir>
#include <QDirIterator>
#include <QEventLoop>
#include <QFile>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QProcess>
#include <QRegularExpression>
#include <QSaveFile>
#include <QStandardPaths>
#include <QTextStream>
#include <QTimeZone>
#include <QUrlQuery>
#include <clocale>
#include <cmath>
#include <cstdio>
#include <optional>
#include <lua.hpp>

QString cache() {
    const QString set = qEnvironmentVariable("XDG_CACHE_HOME");
    return (set.isEmpty() ? QDir::homePath() + "/.cache" : set) + "/musicroom";
}

static void say(const QString &line) {
    const QByteArray out = line.toUtf8() + '\n';
    fwrite(out.constData(), 1, out.size(), stdout);
}

static void complain(const QString &line) {
    fprintf(stderr, "%s\n", qPrintable(line));
}

static std::optional<QByteArray> get(QNetworkAccessManager &net, const QUrl &url, qint64 most, int patience) {
    QNetworkRequest request(url);
    request.setHeader(QNetworkRequest::UserAgentHeader, "music-room/1");
    request.setAttribute(QNetworkRequest::RedirectPolicyAttribute, QNetworkRequest::NoLessSafeRedirectPolicy);
    request.setTransferTimeout(patience);
    QNetworkReply *reply = net.get(request);
    QEventLoop loop;
    QObject::connect(reply, &QNetworkReply::finished, &loop, &QEventLoop::quit);
    QObject::connect(reply, &QNetworkReply::downloadProgress, reply, [=](qint64 so_far, qint64 total) {
        if (so_far > most || total > most)
            reply->abort();
    });
    loop.exec();
    reply->deleteLater();
    if (reply->error() != QNetworkReply::NoError) {
        complain(reply->errorString());
        return {};
    }
    return reply->readAll();
}

// covers ------------------------------------------------------------------

static const QRegularExpression SUM("^[0-9a-f]{32}$");

static QStringList newest(const QString &folder) {
    QStringList out;
    for (const QString &name : QDir(folder).entryList(QDir::Files, QDir::Time))
        if (SUM.match(name).hasMatch())
            out << name;
    return out;
}

static void recent(const QString &store, int keep) {
    for (const QString &name : newest(store).first(qMin(keep, newest(store).size()))) {
        QFile note(store + "/" + name + ".album");
        const QString album = note.open(QIODevice::ReadOnly) ? QString::fromUtf8(note.readLine()).trimmed() : QString();
        say(store + "/" + name + "\t" + album);
    }
}

static bool write(const QString &path, const QByteArray &data) {
    QSaveFile file(path);
    return file.open(QIODevice::WriteOnly) && file.write(data) == data.size() && file.commit();
}

static void touch(const QString &path) {
    QFile file(path);
    if (file.open(QIODevice::ReadWrite))
        file.setFileTime(QDateTime::currentDateTime(), QFileDevice::FileModificationTime);
}

static const qint64 MOST = 50 << 20;

// players name all sorts of files as the cover, only real pictures of a sane size get in
bool picture(const QByteArray &data) {
    return data.size() <= MOST && (data.startsWith("\xff\xd8\xff") || data.startsWith("\x89PNG\r\n\x1a\n") || data.startsWith("GIF8") || data.startsWith("BM") || (data.startsWith("RIFF") && data.mid(8, 4) == "WEBP") || data.mid(4, 4) == "ftyp");
}

static std::optional<QByteArray> slurp(const QString &path) {
    QFile file(path);
    if (!QFileInfo(path).isFile() || !file.open(QIODevice::ReadOnly)) {
        complain(path + " cannot be read");
        return {};
    }
    const QByteArray data = file.read(MOST + 1);
    if (picture(data))
        return data;
    complain(path + " is no picture");
    return {};
}

static int covers(const QStringList &given) {
    const QString what = given.value(0), store = cache() + "/covers";
    if (what == "recent") {
        recent(store, given.value(1).toInt());
        return 0;
    }
    if (what == "remember") {
        const int keep = given.value(2).toInt();
        const auto data = slurp(given.value(1));
        if (!data || !QDir().mkpath(store))
            return 1;
        const QString sum = QCryptographicHash::hash(*data, QCryptographicHash::Md5).toHex(), path = store + "/" + sum;
        if (QFile::exists(path))
            touch(path);
        else if (!write(path, *data))
            return 1;
        if (QString album = given.value(3); !album.isEmpty())
            write(path + ".album", album.replace(QRegularExpression("[\\n\\t]"), " ").toUtf8() + '\n');
        for (const QString &old : newest(store).mid(keep)) {
            QFile::remove(store + "/" + old);
            QFile::remove(store + "/" + old + ".album");
        }
        recent(store, keep);
        return 0;
    }
    if (what == "fetch") {
        const QString from = given.value(1), now = cache() + "/now";
        std::optional<QByteArray> data;
        if (from.startsWith("http://") || from.startsWith("https://")) {
            QNetworkAccessManager net;
            data = get(net, QUrl(from), 20 << 20, 20000);
        } else if (from.startsWith("data:image/") && from.contains(";base64,")) {
            data = QByteArray::fromBase64(from.mid(from.indexOf(',') + 1).toLatin1());
        } else if (QDir::isAbsolutePath(from)) {
            data = slurp(from);
        }
        if (!data || !picture(*data) || !QDir().mkpath(now))
            return 1;
        const QString path = now + "/" + QCryptographicHash::hash(*data, QCryptographicHash::Md5).toHex();
        if (!write(path, *data))
            return 1;
        for (const QString &old : newest(now).mid(8))
            if (now + "/" + old != path)
                QFile::remove(now + "/" + old);
        say(path);
        return 0;
    }
    if (what == "folder") {
        static const QStringList kinds{"jpg", "jpeg", "png", "webp", "avif", "gif", "bmp"};
        const QString root = QDir(given.value(1)).absolutePath();
        QStringList found;
        QDirIterator all(root, QDir::Files | QDir::Hidden, QDirIterator::Subdirectories | QDirIterator::FollowSymlinks);
        while (all.hasNext() && found.size() < 20000) {
            const QFileInfo info = all.nextFileInfo();
            if (info.filePath().mid(root.size()).count('/') <= 4 && kinds.contains(info.suffix().toLower()) && info.size() < 64 << 20)
                found << info.filePath();
        }
        found.sort();
        for (const QString &one : std::as_const(found))
            say(one);
        return 0;
    }
    return 2;
}

// weather, see core/radar.py ----------------------------------------------

struct Spot {
    double x, y;
};

// on the grid of the radar, in kilometres from the north pole
static Spot spot(double latitude, double longitude) {
    const double turn = qDegreesToRadians(longitude - 10), far = 11888 * std::tan(qDegreesToRadians(90 - latitude) / 2);
    return {far * std::sin(turn), far * std::cos(turn)};
}

static QUrl address(const QString &base, const QList<std::pair<QString, QString>> &items) {
    QUrl url(base);
    QUrlQuery query;
    for (const auto &[key, value] : items)
        query.addQueryItem(key, QString::fromLatin1(QUrl::toPercentEncoding(value)));
    url.setQuery(query);
    return url;
}

static std::optional<double> measure(QNetworkAccessManager &net, double latitude, double longitude) {
    const auto stamp = [](int minutes) { return QDateTime::currentDateTimeUtc().addSecs(minutes * 60).toString("yyyy-MM-dd'T'HH:mm:'00Z'"); };
    const double north = std::round(latitude * 10) / 10, east = std::round(longitude * 10) / 10;
    const auto body = get(net, address("https://api.brightsky.dev/radar", {{"lat", QString::number(north, 'f', 1)}, {"lon", QString::number(east, 'f', 1)}, {"distance", "10000"}, {"format", "plain"}, {"date", stamp(-10)}, {"last_date", stamp(15)}}), 8 << 20, 9000);
    if (!body)
        return {};
    const QJsonObject reply = QJsonDocument::fromJson(*body).object();
    const Spot here = spot(latitude, longitude), middle = spot(north, east);
    const QJsonObject at = reply["latlon_position"].toObject();
    if (at.isEmpty())
        return {};
    const auto cell = [](double at) { return int(qBound(-10., at + .5, 100000.)); };
    const int x = cell(at["x"].toDouble() + here.x - middle.x), y = cell(at["y"].toDouble() + here.y - middle.y);
    double rates = 0, shares = 0;
    int frames = 0;
    for (const QJsonValue &frame : reply["radar"].toArray()) {
        const QJsonArray rows = frame["precipitation_5"].toArray();
        QList<QList<double>> grid;
        for (int r = qMax(0, y - 3); r < qMin(int(rows.size()), y + 4); r++) {
            const QJsonArray row = rows[r].toArray();
            QList<double> part;
            for (int c = qMax(0, x - 3); c < qMin(int(row.size()), x + 4); c++)
                part << row[c].toDouble();
            grid << part;
        }
        if (grid.isEmpty() || grid[0].isEmpty())
            continue;
        const int cy = int(grid.size()) / 2, cx = int(grid[0].size()) / 2;
        double close = 0;
        int near = 0, wet = 0, every = 0;
        for (int r = 0; r < grid.size(); r++)
            for (int c = 0; c < grid[r].size(); c++) {
                every++;
                wet += grid[r][c] > 0;
                if (std::abs(r - cy) <= 1 && std::abs(c - cx) <= 1) {
                    close += grid[r][c];
                    near++;
                }
            }
        if (!near)
            continue;
        rates += close / near;
        shares += double(wet) / every;
        frames++;
    }
    if (!frames)
        return {};
    const double rate = rates / frames * 12 / 100, share = shares / frames;
    if (share == 0)
        return 0;
    return rate >= .06 || share >= .4 ? std::optional(qMax(rate, .1)) : std::nullopt;
}

static int code(std::optional<double> rate, int was, const QJsonValue &temperature, const QJsonValue &clouds) {
    if (!rate)
        return was;
    if (*rate == 0)
        return was < 51 ? was : clouds.isNull() || clouds.isUndefined() || clouds.toDouble() > 70 ? 3 : 2;
    if (was >= 95)
        return was;
    if ((was >= 71 && was <= 77) || was == 85 || was == 86 || (temperature.isDouble() && temperature.toDouble() <= .5))
        return *rate < .5 ? 71 : *rate < 2 ? 73 : 75;
    return *rate < .3 ? 51 : *rate < .7 ? 53 : *rate < 2.5 ? 61 : *rate < 7.6 ? 63 : 65;
}

static QJsonObject find(QNetworkAccessManager &net, const QString &name) {
    const QStringList parts = QString(name).replace(',', ' ').split(' ', Qt::SkipEmptyParts);
    bool a = false, b = false;
    const double latitude = parts.value(0).toDouble(&a), longitude = parts.value(1).toDouble(&b);
    if (parts.size() == 2 && a && b)
        return {{"name", name}, {"latitude", latitude}, {"longitude", longitude}};
    const QString town = name.section(',', 0, 0).trimmed(), land = name.section(',', 1).trimmed().toLower();
    const auto body = get(net, address("https://geocoding-api.open-meteo.com/v1/search", {{"name", town}, {"count", "10"}}), 1 << 20, 9000);
    if (!body)
        return {};
    for (const QJsonValue &one : QJsonDocument::fromJson(*body)["results"].toArray()) {
        if (!land.isEmpty() && one["country"].toString().toLower() != land && one["country_code"].toString().toLower() != land && one["admin1"].toString().toLower() != land)
            continue;
        QStringList full{one["name"].toString()};
        if (!one["country"].toString().isEmpty())
            full << one["country"].toString();
        return {{"name", full.join(", ")}, {"latitude", one["latitude"]}, {"longitude", one["longitude"]}};
    }
    return {};
}

static int weather(const QStringList &given) {
    QNetworkAccessManager net;
    QJsonObject place = QJsonDocument::fromJson(given.value(0).toUtf8()).object();
    if (!place.contains("latitude"))
        place = find(net, place["name"].toString());
    if (place.isEmpty()) {
        complain("no such place");
        return 1;
    }
    const double latitude = place["latitude"].toDouble(), longitude = place["longitude"].toDouble();
    const auto body = get(net, address("https://api.open-meteo.com/v1/forecast", {{"latitude", QString::number(latitude, 'f', 2)}, {"longitude", QString::number(longitude, 'f', 2)}, {"current", "temperature_2m,weather_code,cloud_cover"}, {"daily", "sunrise,sunset"}, {"timezone", "auto"}, {"forecast_days", "7"}}), 1 << 20, 9000);
    if (!body)
        return 1;
    QJsonObject result = QJsonDocument::fromJson(*body).object(), now = result["current"].toObject();
    // the radar covers Germany and a little around it
    const bool covered = latitude > 46 && latitude < 56 && longitude > 4 && longitude < 17;
    now["weather_code"] = code(covered ? measure(net, latitude, longitude) : std::nullopt, now["weather_code"].toInt(), now["temperature_2m"], now["cloud_cover"]);
    result["current"] = now;
    result["place"] = place;
    say(QJsonDocument(result).toJson(QJsonDocument::Compact));
    return 0;
}

// lamps, through openhue --------------------------------------------------

static int hue(const QStringList &given) {
    QString cli = QStandardPaths::findExecutable("openhue");
    for (const QString &folder : {QDir::homePath() + "/.local/bin", QDir::homePath() + "/go/bin", QString("/home/linuxbrew/.linuxbrew/bin"), QString("/opt/homebrew/bin"), QString("/usr/local/bin")})
        if (cli.isEmpty())
            cli = QStandardPaths::findExecutable("openhue", {folder});
    if (cli.isEmpty())
        return 3;
    auto environment = QProcessEnvironment::systemEnvironment();
    if (!QFile::exists(environment.value("XDG_CONFIG_HOME") + "/openhue/config.yaml")) {
        environment.remove("XDG_CONFIG_HOME");
        if (!QFile::exists(QDir::homePath() + "/.openhue/config.yaml"))
            return 4;
    }
    const auto run = [&](const QStringList &command) {
        QProcess process;
        process.setProcessEnvironment(environment);
        process.setProcessChannelMode(QProcess::ForwardedChannels);
        process.start(cli, command);
        if (process.waitForFinished(12000))
            return process.exitStatus() == QProcess::NormalExit ? process.exitCode() : 1;
        process.kill();
        process.waitForFinished();
        return 1;
    };
    static const QRegularExpression good("\\A(ct [0-9]+|xy [0-9.]+ [0-9.]+)( [A-Za-z0-9_][A-Za-z0-9_-]*)+\\z");
    if (given.value(0) == "lamps")
        return run({"get", "light", "--json"});
    if (given.value(0) != "set")
        return 2;
    bool failed = false;
    for (const QString &order : given.mid(1)) {
        const QStringList part = order.split(' ', Qt::SkipEmptyParts);
        if (!good.match(order).hasMatch())
            return 2;
        if (part.value(0) == "xy")
            failed |= run(QStringList{"set", "light"} + part.mid(3) + QStringList{"--cie-x", part.value(1), "--cie-y", part.value(2), "--transition-time", "2s"}) != 0;
        else if (part.value(0) == "ct")
            failed |= run(QStringList{"set", "light"} + part.mid(2) + QStringList{"--temperature", part.value(1), "--transition-time", "2s"}) != 0;
    }
    return failed;
}

// settings.lua ------------------------------------------------------------

// where a file really is or would be, links included
static QString canonical(const QString &path, int deep = 0) {
    const QFileInfo info(path);
    if (info.exists() || info.isRoot() || deep > 60)
        return info.canonicalFilePath();
    if (info.isSymLink())
        return canonical(info.symLinkTarget(), deep + 1);
    return QDir(canonical(info.absolutePath(), deep + 1)).filePath(info.fileName());
}

static int lua(const QStringList &given) {
    // Qt takes over the locale, and with some of those a half becomes 0,5
    setlocale(LC_NUMERIC, "C");
    lua_State *state = luaL_newstate();
    luaL_openlibs(state);
    lua_createtable(state, int(given.size()), 1);
    for (int i = 0; i < given.size(); i++) {
        const QByteArray one = QFile::encodeName(given[i]);
        lua_pushlstring(state, one.constData(), one.size());
        lua_rawseti(state, -2, i);
    }
    lua_setglobal(state, "arg");
    lua_register(state, "canonical", [](lua_State *state) {
        lua_pushstring(state, QFile::encodeName(canonical(QFile::decodeName(luaL_checkstring(state, 1)))).constData());
        return 1;
    });
    const bool good = luaL_dofile(state, QFile::encodeName(given.value(0)).constData()) == LUA_OK;
    if (!good)
        complain(QString::fromUtf8(lua_tostring(state, -1)));
    lua_close(state);
    return good ? 0 : 1;
}

int tool(const QStringList &given) {
    const QString name = given.value(0);
    const QStringList rest = given.mid(1);
    return name == "covers" ? covers(rest) : name == "weather" ? weather(rest) : name == "hue" ? hue(rest) : name == "lua" ? lua(rest) : 2;
}
