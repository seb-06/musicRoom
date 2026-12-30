#pragma once
#include <QObject>
#include <QVariantMap>

class UPower : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool onBattery READ onBattery NOTIFY onBatteryChanged)
public:
    explicit UPower(QObject *parent = nullptr);
    bool onBattery() const { return m_low; }
    void setOnBattery(bool low);
private slots:
    void onProperties(const QString &interface, const QVariantMap &values);
signals:
    void onBatteryChanged();
private:
    bool m_low = false;
};
