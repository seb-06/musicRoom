// the few parts of Quickshell that Music Room uses, under the same names
#pragma once
#include <QColor>
#include <QObject>
#include <QPointer>
#include <QProcess>
#include <QQmlComponent>
#include <QQmlListProperty>
#include <QQmlParserStatus>
#include <QScreen>
#include <QUrl>
#include <QVariant>
#include <QtQmlIntegration/qqmlintegration.h>

QString self();
QStringList translated(const QStringList &command);
QString cache();
bool picture(const QByteArray &data);
QString appName(const QString &bundle);

class Bag : public QObject {
    Q_OBJECT
    Q_PROPERTY(QQmlListProperty<QObject> data READ data CONSTANT)
    Q_CLASSINFO("DefaultProperty", "data")
public:
    using QObject::QObject;
    QQmlListProperty<QObject> data() { return {this, &m_data}; }
private:
    QList<QObject *> m_data;
};

class ShellScreen : public QObject {
    Q_OBJECT
    Q_PROPERTY(QString name READ name CONSTANT)
    Q_PROPERTY(QString model READ model CONSTANT)
public:
    explicit ShellScreen(QScreen *s) : QObject(s), screen(s) {}
    QString name() const { return screen->name(); }
    QString model() const { return screen->model(); }
    QScreen *const screen;
    static ShellScreen *of(QScreen *screen);
};

class Shell : public QObject {
    Q_OBJECT
    Q_PROPERTY(QVariantList screens READ screens NOTIFY screensChanged)
    Q_PROPERTY(bool watchFiles MEMBER m_watch NOTIFY watchFilesChanged)
public:
    explicit Shell(QObject *parent = nullptr);
    QVariantList screens() const;
    Q_INVOKABLE QVariant env(const QString &name) const;
    Q_INVOKABLE void execDetached(const QStringList &command) const;
signals:
    void screensChanged();
    void watchFilesChanged();
private:
    bool m_watch = false;
};

class Variants : public QObject, public QQmlParserStatus {
    Q_OBJECT
    Q_INTERFACES(QQmlParserStatus)
    Q_PROPERTY(QVariant model READ model WRITE setModel NOTIFY modelChanged)
    Q_PROPERTY(QQmlComponent *delegate MEMBER m_delegate NOTIFY delegateChanged)
    Q_PROPERTY(QVariantList instances READ instances NOTIFY instancesChanged)
    Q_CLASSINFO("DefaultProperty", "delegate")
public:
    using QObject::QObject;
    QVariant model() const { return m_model; }
    void setModel(const QVariant &model);
    QVariantList instances() const;
    void classBegin() override {}
    void componentComplete() override;
signals:
    void modelChanged();
    void delegateChanged();
    void instancesChanged();
private:
    void sync();
    QVariant m_model;
    QQmlComponent *m_delegate = nullptr;
    QList<std::pair<QVariant, QPointer<QObject>>> m_made;
    bool m_ready = false;
};

class ColorQuantizer : public QObject, public QQmlParserStatus {
    Q_OBJECT
    Q_INTERFACES(QQmlParserStatus)
    Q_PROPERTY(QUrl source READ source WRITE setSource NOTIFY sourceChanged)
    Q_PROPERTY(qreal depth MEMBER m_depth NOTIFY depthChanged)
    Q_PROPERTY(qreal rescaleSize MEMBER m_size NOTIFY rescaleSizeChanged)
    Q_PROPERTY(QList<QColor> colors READ colors NOTIFY colorsChanged)
public:
    using QObject::QObject;
    QUrl source() const { return m_source; }
    void setSource(const QUrl &source);
    QList<QColor> colors() const { return m_colors; }
    void classBegin() override {}
    void componentComplete() override { m_ready = true; read(); }
signals:
    void sourceChanged();
    void depthChanged();
    void rescaleSizeChanged();
    void colorsChanged();
private:
    void read();
    QUrl m_source;
    qreal m_depth = 0, m_size = 0;
    QList<QColor> m_colors;
    bool m_ready = false;
    int m_turn = 0;
};
