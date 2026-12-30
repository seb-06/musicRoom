#include "shell.h"
#include <QCoreApplication>
#include <QDesktopServices>
#include <QFileInfo>
#include <QGuiApplication>
#include <QImage>
#include <QJSValue>
#include <QQmlContext>
#include <QQmlEngine>
#include <QRegularExpression>
#include <QThreadPool>
#include <algorithm>
#include <array>

// inside an AppImage the program lives in a place that goes away with it
QString self() {
#ifdef Q_OS_MACOS
    // Homebrew keeps every version in a folder of its own, this one always leads to the newest
    static const QRegularExpression version("/Cellar/([^/]+)/[^/]+/");
    return QCoreApplication::applicationFilePath().replace(version, "/opt/\\1/");
#else
    const QString image = qEnvironmentVariable("APPIMAGE");
    return image.isEmpty() ? QCoreApplication::applicationFilePath() : image;
#endif
}

static QString helper() {
#ifdef Q_OS_MACOS
    return self();
#else
    return QCoreApplication::applicationFilePath();
#endif
}

// the scripts of the plugin are built into this program
QStringList translated(const QStringList &command) {
    const QString me = helper(), name = QFileInfo(command.value(0)).fileName();
    if (name == "covers.sh")
        return QStringList{me, "--tool", "covers"} + command.mid(1);
    if (name == "hue.sh")
        return QStringList{me, "--tool", "hue"} + command.mid(1);
    if (name == "lua")
        return QStringList{me, "--tool", "lua"} + command.mid(1);
    if (name == "python3" && command.value(1).endsWith("radar.py"))
        return QStringList{me, "--tool", "weather"} + command.mid(2);
    if (name == "musicroom")
        return QStringList{me} + command.mid(1);
    return command;
}

ShellScreen *ShellScreen::of(QScreen *screen) {
    auto *known = screen->findChild<ShellScreen *>(Qt::FindDirectChildrenOnly);
    if (!known) {
        known = new ShellScreen(screen);
        QQmlEngine::setObjectOwnership(known, QQmlEngine::CppOwnership);
    }
    return known;
}

Shell::Shell(QObject *parent) : QObject(parent) {
    connect(qApp, &QGuiApplication::screenAdded, this, &Shell::screensChanged);
    connect(qApp, &QGuiApplication::screenRemoved, this, &Shell::screensChanged, Qt::QueuedConnection);
}

QVariantList Shell::screens() const {
    QVariantList all;
    for (QScreen *screen : QGuiApplication::screens())
        if (!screen->name().isEmpty())
            all << QVariant::fromValue<QObject *>(ShellScreen::of(screen));
    return all;
}

QVariant Shell::env(const QString &name) const {
    const QByteArray key = name.toLocal8Bit();
    return qEnvironmentVariableIsSet(key) ? QVariant(qEnvironmentVariable(key)) : QVariant::fromValue(nullptr);
}

void Shell::execDetached(const QStringList &command) const {
    if (command.value(0) == "xdg-open") {
#ifdef Q_OS_MACOS
        // hardly anything there is registered for Lua files
        if (command.value(1).startsWith('/')) {
            QProcess::startDetached("/usr/bin/open", {"-t", command[1]});
            return;
        }
#endif
        QDesktopServices::openUrl(QUrl::fromUserInput(command.value(1), QString(), QUrl::AssumeLocalFile));
        return;
    }
    QStringList all = translated(command);
    if (all.value(0) == helper())
        all[0] = self();
    if (!all.isEmpty())
        QProcess::startDetached(all.takeFirst(), all);
}

// ---

void Variants::setModel(const QVariant &model) {
    m_model = model.metaType() == QMetaType::fromType<QJSValue>() ? model.value<QJSValue>().toVariant() : model;
    emit modelChanged();
    sync();
}

QVariantList Variants::instances() const {
    QVariantList all;
    for (const auto &[value, made] : m_made)
        if (made)
            all << QVariant::fromValue<QObject *>(made.data());
    return all;
}

void Variants::componentComplete() {
    m_ready = true;
    sync();
}

void Variants::sync() {
    if (!m_ready || !m_delegate)
        return;
    const QVariantList wanted = m_model.toList();
    QList<std::pair<QVariant, QPointer<QObject>>> next;
    for (const QVariant &value : wanted) {
        const auto old = std::find_if(m_made.begin(), m_made.end(), [&](const auto &m) { return m.first == value; });
        if (old != m_made.end()) {
            next << *old;
            m_made.erase(old);
            continue;
        }
        QObject *made = m_delegate->beginCreate(m_delegate->creationContext() ? m_delegate->creationContext() : qmlContext(this));
        if (!made) {
            qWarning() << m_delegate->errors();
            continue;
        }
        made->setParent(this);
        m_delegate->setInitialProperties(made, {{"modelData", value}});
        m_delegate->completeCreate();
        next << std::pair{value, QPointer(made)};
    }
    const auto old = std::exchange(m_made, next);
    emit instancesChanged();
    for (const auto &[value, made] : old)
        if (made)
            made->deleteLater();
}

// ---

using Pixels = QList<QColor>;

static void split(Pixels &pixels, qsizetype from, qsizetype to, int deep, int depth, QList<QColor> &out) {
    const qsizetype count = to - from;
    if (count <= 0)
        return;
    if (deep >= depth) {
        std::array<qint64, 3> sum{};
        for (qsizetype i = from; i < to; i++) {
            sum[0] += pixels[i].red();
            sum[1] += pixels[i].green();
            sum[2] += pixels[i].blue();
        }
        out << QColor(qRound(double(sum[0]) / count), qRound(double(sum[1]) / count), qRound(double(sum[2]) / count));
        return;
    }
    std::array<int, 3> low{255, 255, 255}, high{0, 0, 0};
    const auto part = [](const QColor &c, int i) { return i == 0 ? c.red() : i == 1 ? c.green() : c.blue(); };
    for (qsizetype i = from; i < to; i++)
        for (int k = 0; k < 3; k++) {
            low[k] = std::min(low[k], part(pixels[i], k));
            high[k] = std::max(high[k], part(pixels[i], k));
        }
    int widest = 0;
    for (int k = 1; k < 3; k++)
        if (high[k] - low[k] > high[widest] - low[widest])
            widest = k;
    std::sort(pixels.begin() + from, pixels.begin() + to, [&](const QColor &a, const QColor &b) { return part(a, widest) < part(b, widest); });
    const qsizetype middle = from + count / 2;
    split(pixels, from, middle, deep + 1, depth, out);
    split(pixels, middle, to, deep + 1, depth, out);
}

void ColorQuantizer::setSource(const QUrl &source) {
    if (source == m_source)
        return;
    m_source = source;
    emit sourceChanged();
    read();
}

void ColorQuantizer::read() {
    if (!m_ready || m_source.isEmpty())
        return;
    const int turn = ++m_turn, size = int(m_size), depth = int(m_depth);
    const QString file = m_source.toLocalFile();
    QPointer<ColorQuantizer> guard(this);
    QThreadPool::globalInstance()->start([=] {
        QImage image(file);
        if (size > 0 && (image.width() > size || image.height() > size))
            image = image.scaled(size, size, Qt::KeepAspectRatio, Qt::SmoothTransformation);
        Pixels pixels;
        for (int y = 0; y < image.height(); y++)
            for (int x = 0; x < image.width(); x++)
                if (const QColor c = image.pixelColor(x, y); c.alpha() > 0)
                    pixels << c;
        QList<QColor> found;
        split(pixels, 0, pixels.size(), 0, depth, found);
        QMetaObject::invokeMethod(qApp, [=] {
            if (!guard || guard->m_turn != turn)
                return;
            guard->m_colors = found;
            emit guard->colorsChanged();
        });
    });
}
