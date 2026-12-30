#include "windows.h"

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

QList<QRect> Region::rects() const {
    QList<QRect> out;
    if (m_width > 0 && m_height > 0)
        out << QRectF(m_x, m_y, m_width, m_height).toAlignedRect();
    for (const Region *one : m_regions)
        out << one->rects();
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

void PanelWindow::setRegion(Region *region) {
    if (m_region)
        m_region->disconnect(this);
    m_region = region;
    if (region)
        connect(region, &Region::changed, this, &PanelWindow::cut);
    emit regionChanged();
    cut();
}

// ---

QVariantList ObjectList::values() const {
    QVariantList out;
    for (QObject *one : all)
        out << QVariant::fromValue(one);
    return out;
}
