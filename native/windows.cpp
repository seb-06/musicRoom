#include "windows.h"
#include "wayland-wlr-foreign-toplevel-management-unstable-v1-client-protocol.h"
#include <LayerShellQt/window.h>
#include <QGuiApplication>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QStandardPaths>
#include <QtGui/qguiapplication_platform.h>
#include <QtGui/qscreen_platform.h>
#include <wayland-client.h>

QQmlListProperty<Region> Region::regions() {
    return {this, &m_regions,
        [](QQmlListProperty<Region> *list, Region *one) {
            auto *self = static_cast<Region *>(list->object);
            self->m_regions << one;
            connect(one, &Region::changed, self, &Region::changed);
            emit self->changed();
        },
        [](QQmlListProperty<Region> *list) { return static_cast<Region *>(list->object)->m_regions.size(); },
        [](QQmlListProperty<Region> *list, qsizetype at) { return static_cast<Region *>(list->object)->m_regions.at(at); },
        nullptr};
}

QRegion Region::all() const {
    QRegion out;
    if (m_width > 0 && m_height > 0)
        out += QRectF(m_x, m_y, m_width, m_height).toAlignedRect();
    for (const Region *one : m_regions)
        out += one->all();
    return out;
}

// ---

PanelWindow::PanelWindow(QWindow *parent) : QQuickWindow(parent) {
    setFlags(Qt::FramelessWindowHint);
}

void PanelWindow::setShellScreen(QObject *screen) {
    m_screen = qobject_cast<ShellScreen *>(screen);
    emit shellScreenChanged();
}

void PanelWindow::setShown(bool shown) {
    if (shown == m_shown)
        return;
    m_shown = shown;
    emit shownChanged();
    if (m_ready)
        show();
}

void PanelWindow::componentComplete() {
    m_ready = true;
    if (m_shown)
        show();
}

void PanelWindow::show() {
    if (!m_placed && m_shown) {
        m_placed = true;
        if (m_screen) {
            setScreen(m_screen->screen);
            resize(m_screen->screen->size());
        }
        using Layer = LayerShellQt::Window;
        if (auto *layer = Layer::get(this)) {
            const auto *wish = findChild<WlrLayershell *>(Qt::FindDirectChildrenOnly);
            const WlrLayershell usual;
            if (!wish)
                wish = &usual;
            layer->setScope(wish->space);
            layer->setLayer(Layer::Layer(wish->layer));
            layer->setKeyboardInteractivity(Layer::KeyboardInteractivity(wish->keyboard));
            layer->setExclusiveZone(wish->exclusion == ExclusionMode::Ignore ? -1 : 0);
            Layer::Anchors edges;
            edges.setFlag(Layer::AnchorTop, m_anchors.top);
            edges.setFlag(Layer::AnchorBottom, m_anchors.bottom);
            edges.setFlag(Layer::AnchorLeft, m_anchors.left);
            edges.setFlag(Layer::AnchorRight, m_anchors.right);
            layer->setAnchors(edges);
        }
    }
    QQuickWindow::setVisible(m_shown);
    if (m_shown)
        cut();
}

void PanelWindow::setRegion(Region *region) {
    if (m_region)
        m_region->disconnect(this);
    m_region = region;
    if (region)
        connect(region, &Region::changed, this, &PanelWindow::cut);
    emit regionChanged();
    cut();
}

// clicks go through everywhere else, and an empty mask would mean all of it
void PanelWindow::cut() {
    if (!m_region || !m_shown)
        return;
    const QRegion all = m_region->all();
    setMask(all.isEmpty() ? QRegion(-2, -2, 1, 1) : all);
}

// ---

QVariantList ObjectList::values() const {
    QVariantList out;
    for (QObject *one : all)
        out << QVariant::fromValue(one);
    return out;
}

static wl_seat *seat() {
    const auto *app = qGuiApp->nativeInterface<QNativeInterface::QWaylandApplication>();
    return app ? app->seat() : nullptr;
}

QVariantList Toplevel::screens() const {
    QVariantList out;
    for (QScreen *screen : QGuiApplication::screens())
        if (const auto *native = screen->nativeInterface<QNativeInterface::QWaylandScreen>(); native && outputs.contains(native->output()))
            out << QVariant::fromValue<QObject *>(ShellScreen::of(screen));
    return out;
}

void Toplevel::activate() {
    if (handle && seat())
        zwlr_foreign_toplevel_handle_v1_activate(static_cast<zwlr_foreign_toplevel_handle_v1 *>(handle), seat());
}

using Handle = zwlr_foreign_toplevel_handle_v1;

static Toplevel *of(void *data) { return static_cast<Toplevel *>(data); }

static const zwlr_foreign_toplevel_handle_v1_listener handleEvents = {
    .title = [](void *data, Handle *, const char *title) { of(data)->title = QString::fromUtf8(title); },
    .app_id = [](void *data, Handle *, const char *id) { of(data)->appId = QString::fromUtf8(id); },
    .output_enter = [](void *data, Handle *, wl_output *output) { of(data)->outputs << output; },
    .output_leave = [](void *data, Handle *, wl_output *output) { of(data)->outputs.removeAll(output); },
    .state = [](void *data, Handle *, wl_array *states) {
        Toplevel *one = of(data);
        one->maximized = one->minimized = one->activated = one->fullscreen = false;
        const auto *at = static_cast<const uint32_t *>(states->data);
        for (size_t i = 0; i < states->size / sizeof(uint32_t); i++) {
            one->maximized |= at[i] == ZWLR_FOREIGN_TOPLEVEL_HANDLE_V1_STATE_MAXIMIZED;
            one->minimized |= at[i] == ZWLR_FOREIGN_TOPLEVEL_HANDLE_V1_STATE_MINIMIZED;
            one->activated |= at[i] == ZWLR_FOREIGN_TOPLEVEL_HANDLE_V1_STATE_ACTIVATED;
            one->fullscreen |= at[i] == ZWLR_FOREIGN_TOPLEVEL_HANDLE_V1_STATE_FULLSCREEN;
        }
    },
    .done = [](void *data, Handle *) { emit of(data)->changed(); },
    .closed = [](void *data, Handle *) { static_cast<ToplevelManager *>(of(data)->parent())->drop(of(data)); },
    .parent = [](void *, Handle *, Handle *) {},
};

static const zwlr_foreign_toplevel_manager_v1_listener managerEvents = {
    .toplevel = [](void *data, zwlr_foreign_toplevel_manager_v1 *, Handle *handle) { static_cast<ToplevelManager *>(data)->add(handle); },
    .finished = [](void *, zwlr_foreign_toplevel_manager_v1 *) {},
};

static const wl_registry_listener registryEvents = {
    .global = [](void *data, wl_registry *registry, uint32_t name, const char *what, uint32_t version) {
        if (qstrcmp(what, zwlr_foreign_toplevel_manager_v1_interface.name) != 0)
            return;
        auto *manager = static_cast<zwlr_foreign_toplevel_manager_v1 *>(wl_registry_bind(registry, name, &zwlr_foreign_toplevel_manager_v1_interface, qMin(version, 3u)));
        zwlr_foreign_toplevel_manager_v1_add_listener(manager, &managerEvents, data);
    },
    .global_remove = [](void *, wl_registry *, uint32_t) {},
};

ToplevelManager::ToplevelManager(QObject *parent) : QObject(parent) {
    if (const auto *app = qGuiApp->nativeInterface<QNativeInterface::QWaylandApplication>())
        wl_registry_add_listener(wl_display_get_registry(app->display()), &registryEvents, this);
}

void ToplevelManager::add(void *handle) {
    auto *one = new Toplevel(this);
    one->handle = handle;
    zwlr_foreign_toplevel_handle_v1_add_listener(static_cast<Handle *>(handle), &handleEvents, one);
    m_list.all << one;
    emit m_list.valuesChanged();
}

void ToplevelManager::drop(Toplevel *one) {
    zwlr_foreign_toplevel_handle_v1_destroy(static_cast<Handle *>(std::exchange(one->handle, nullptr)));
    m_list.all.removeOne(one);
    emit m_list.valuesChanged();
    one->deleteLater();
}

// ---

Hyprland::Hyprland(QObject *parent) : QObject(parent) {
    const QString signature = qEnvironmentVariable("HYPRLAND_INSTANCE_SIGNATURE");
    if (signature.isEmpty())
        return;
    m_folder = QStandardPaths::writableLocation(QStandardPaths::RuntimeLocation) + "/hypr/" + signature;
    m_soon.setSingleShot(true);
    m_soon.setInterval(40);
    connect(&m_soon, &QTimer::timeout, this, &Hyprland::ask);
    connect(&m_events, &QLocalSocket::readyRead, this, [this] {
        static const QList<QByteArray> moves{"openwindow", "closewindow", "movewindow", "workspace", "focusedmon", "changefloatingmode", "moveworkspace", "monitoradded", "monitorremoved", "configreloaded"};
        while (m_events.canReadLine())
            if (moves.contains(m_events.readLine().split('>').first()))
                m_soon.start();
    });
    m_events.connectToServer(m_folder + "/.socket2.sock");
    m_soon.start();
}

QObject *Hyprland::monitorFor(QObject *screen) {
    const auto *known = qobject_cast<ShellScreen *>(screen);
    if (!known)
        return nullptr;
    HyprMonitor *&monitor = m_monitors[known->name()];
    if (!monitor) {
        monitor = new HyprMonitor(this);
        m_soon.start();
    }
    return monitor;
}

void Hyprland::ask() {
    auto *socket = new QLocalSocket(this);
    connect(socket, &QLocalSocket::connected, socket, [socket] { socket->write("[[BATCH]]j/monitors;j/clients"); });
    connect(socket, &QLocalSocket::errorOccurred, socket, [socket](QLocalSocket::LocalSocketError error) {
        if (error != QLocalSocket::PeerClosedError)
            socket->deleteLater();
    });
    connect(socket, &QLocalSocket::disconnected, this, [this, socket] {
        socket->deleteLater();
        const QByteArray all = socket->readAll();
        // two lists, one after the other
        qsizetype end = 0;
        int deep = 0;
        bool quoted = false;
        for (qsizetype i = 0; i < all.size() && !end; i++) {
            const char c = all[i];
            if (c == '\\' && quoted)
                i++;
            else if (c == '"')
                quoted = !quoted;
            else if (!quoted && c == '[')
                deep++;
            else if (!quoted && c == ']' && --deep == 0)
                end = i + 1;
        }
        const QJsonArray monitors = QJsonDocument::fromJson(all.first(end)).array(), clients = QJsonDocument::fromJson(all.sliced(end).trimmed()).array();
        for (const QJsonValue &monitor : monitors) {
            HyprMonitor *known = m_monitors.value(monitor["name"].toString());
            if (!known)
                continue;
            QVariantList windows;
            for (const QJsonValue &client : clients)
                if (client["mapped"].toBool(true) && client["workspace"]["id"] == monitor["activeWorkspace"]["id"])
                    windows << QVariantMap{{"lastIpcObject", QVariantMap{{"floating", client["floating"].toBool()}}}};
            const QVariant next = QVariantMap{{"toplevels", QVariantMap{{"values", windows}}}};
            if (next == known->workspace)
                continue;
            known->workspace = next;
            emit known->changed();
        }
    });
    socket->connectToServer(m_folder + "/.socket.sock");
}

bool canLieBehind() {
    const auto *app = qGuiApp->nativeInterface<QNativeInterface::QWaylandApplication>();
    if (!app)
        return false;
    static const wl_registry_listener listener = {
        .global = [](void *data, wl_registry *, uint32_t, const char *what, uint32_t) { *static_cast<bool *>(data) |= qstrcmp(what, "zwlr_layer_shell_v1") == 0; },
        .global_remove = [](void *, wl_registry *, uint32_t) {},
    };
    bool found = false;
    wl_event_queue *queue = wl_display_create_queue(app->display());
    auto *display = static_cast<wl_display *>(wl_proxy_create_wrapper(app->display()));
    wl_proxy_set_queue(reinterpret_cast<wl_proxy *>(display), queue);
    wl_registry *registry = wl_display_get_registry(display);
    wl_registry_add_listener(registry, &listener, &found);
    wl_display_roundtrip_queue(app->display(), queue);
    wl_registry_destroy(registry);
    wl_proxy_wrapper_destroy(display);
    wl_event_queue_destroy(queue);
    return found;
}
