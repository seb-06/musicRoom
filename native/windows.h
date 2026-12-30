#pragma once
#include "shell.h"
#include <QLocalSocket>
#include <QQmlListProperty>
#include <QQuickWindow>
#include <QTimer>
#include <qqml.h>

namespace ExclusionMode { Q_NAMESPACE enum Enum { Normal, Ignore, Auto }; Q_ENUM_NS(Enum) }
namespace WlrLayer { Q_NAMESPACE enum Enum { Background, Bottom, Top, Overlay }; Q_ENUM_NS(Enum) }
namespace WlrKeyboardFocus { Q_NAMESPACE enum Enum { None, Exclusive, OnDemand }; Q_ENUM_NS(Enum) }

class Region : public QObject {
    Q_OBJECT
    Q_PROPERTY(qreal x MEMBER m_x NOTIFY changed)
    Q_PROPERTY(qreal y MEMBER m_y NOTIFY changed)
    Q_PROPERTY(qreal width MEMBER m_width NOTIFY changed)
    Q_PROPERTY(qreal height MEMBER m_height NOTIFY changed)
    Q_PROPERTY(QQmlListProperty<Region> regions READ regions CONSTANT)
    Q_CLASSINFO("DefaultProperty", "regions")
public:
    using QObject::QObject;
    QQmlListProperty<Region> regions();
    QList<QRect> rects() const;
signals:
    void changed();
private:
    qreal m_x = 0, m_y = 0, m_width = 0, m_height = 0;
    QList<Region *> m_regions;
};

class Edges : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool top MEMBER top NOTIFY changed)
    Q_PROPERTY(bool bottom MEMBER bottom NOTIFY changed)
    Q_PROPERTY(bool left MEMBER left NOTIFY changed)
    Q_PROPERTY(bool right MEMBER right NOTIFY changed)
public:
    using QObject::QObject;
    bool top = false, bottom = false, left = false, right = false;
signals:
    void changed();
};

class WlrLayershell : public QObject {
    Q_OBJECT
    QML_ATTACHED(WlrLayershell)
    Q_PROPERTY(QString namespace MEMBER space NOTIFY changed)
    Q_PROPERTY(int layer MEMBER layer NOTIFY changed)
    Q_PROPERTY(int exclusionMode MEMBER exclusion NOTIFY changed)
    Q_PROPERTY(int keyboardFocus MEMBER keyboard NOTIFY changed)
public:
    using QObject::QObject;
    static WlrLayershell *qmlAttachedProperties(QObject *object) { return new WlrLayershell(object); }
    QString space = "musicroom";
    int layer = WlrLayer::Background, exclusion = ExclusionMode::Ignore, keyboard = WlrKeyboardFocus::None;
signals:
    void changed();
};

// a window that lies behind everything
class PanelWindow : public QQuickWindow, public QQmlParserStatus {
    Q_OBJECT
    Q_INTERFACES(QQmlParserStatus)
    Q_PROPERTY(QObject *screen READ shellScreen WRITE setShellScreen NOTIFY shellScreenChanged)
    Q_PROPERTY(bool visible READ shown WRITE setShown NOTIFY shownChanged)
    Q_PROPERTY(Edges *anchors READ anchors CONSTANT)
    Q_PROPERTY(Region *mask READ region WRITE setRegion NOTIFY regionChanged)
public:
    explicit PanelWindow(QWindow *parent = nullptr);
    QObject *shellScreen() const { return m_screen; }
    void setShellScreen(QObject *screen);
    bool shown() const { return m_shown; }
    void setShown(bool shown);
    Edges *anchors() { return &m_anchors; }
    Region *region() const { return m_region; }
    void setRegion(Region *region);
    void classBegin() override {}
    void componentComplete() override;
signals:
    void shellScreenChanged();
    void shownChanged();
    void regionChanged();
private:
    void show();
    void cut();
    QPointer<ShellScreen> m_screen;
    Edges m_anchors;
    QPointer<Region> m_region;
    QTimer *m_watch = nullptr;
    bool m_shown = true, m_ready = false, m_placed = false;
};

class Toplevel : public QObject {
    Q_OBJECT
    Q_PROPERTY(QString appId MEMBER appId NOTIFY changed)
    Q_PROPERTY(QString title MEMBER title NOTIFY changed)
    Q_PROPERTY(bool maximized MEMBER maximized NOTIFY changed)
    Q_PROPERTY(bool minimized MEMBER minimized NOTIFY changed)
    Q_PROPERTY(bool activated MEMBER activated NOTIFY changed)
    Q_PROPERTY(bool fullscreen MEMBER fullscreen NOTIFY changed)
    Q_PROPERTY(QVariantList screens READ screens NOTIFY changed)
public:
    using QObject::QObject;
    QVariantList screens() const;
    Q_INVOKABLE void activate();
    QString appId, title;
    bool maximized = false, minimized = false, activated = false, fullscreen = false;
    QList<void *> outputs;
    void *handle = nullptr;
signals:
    void changed();
};

class ObjectList : public QObject {
    Q_OBJECT
    Q_PROPERTY(QVariantList values READ values NOTIFY valuesChanged)
public:
    using QObject::QObject;
    QVariantList values() const;
    QList<QObject *> all;
signals:
    void valuesChanged();
};

class ToplevelManager : public QObject {
    Q_OBJECT
    Q_PROPERTY(ObjectList *toplevels READ toplevels CONSTANT)
public:
    explicit ToplevelManager(QObject *parent = nullptr);
    ObjectList *toplevels() { return &m_list; }
    void add(void *handle);
    void drop(Toplevel *one);
    void cover(QScreen *screen, bool covered);
private:
    ObjectList m_list;
};

class HyprMonitor : public QObject {
    Q_OBJECT
    Q_PROPERTY(QVariant activeWorkspace MEMBER workspace NOTIFY changed)
public:
    using QObject::QObject;
    QVariant workspace;
signals:
    void changed();
};

class Hyprland : public QObject {
    Q_OBJECT
public:
    explicit Hyprland(QObject *parent = nullptr);
    Q_INVOKABLE QObject *monitorFor(QObject *screen);
private:
    void ask();
    QString m_folder;
    QLocalSocket m_events;
    QTimer m_soon;
    QHash<QString, HyprMonitor *> m_monitors;
};

bool canLieBehind();
