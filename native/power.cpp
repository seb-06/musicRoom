#include "power.h"

void UPower::setOnBattery(bool low) {
    // for tests on machines without a battery
    if (qEnvironmentVariableIsSet("MUSICROOM_BATTERY"))
        low = qEnvironmentVariableIntValue("MUSICROOM_BATTERY") != 0;
    if (low == m_low)
        return;
    m_low = low;
    emit onBatteryChanged();
}

#ifdef Q_OS_MACOS
#include <IOKit/ps/IOPowerSources.h>

static void look(void *power) {
    CFTypeRef all = IOPSCopyPowerSourcesInfo();
    CFStringRef from = all ? IOPSGetProvidingPowerSourceType(all) : nullptr;
    static_cast<UPower *>(power)->setOnBattery(from && CFEqual(from, CFSTR("Battery Power")));
    if (all)
        CFRelease(all);
}

UPower::UPower(QObject *parent) : QObject(parent) {
    if (CFRunLoopSourceRef source = IOPSNotificationCreateRunLoopSource(look, this))
        CFRunLoopAddSource(CFRunLoopGetMain(), source, kCFRunLoopDefaultMode);
    look(this);
}

void UPower::onProperties(const QString &, const QVariantMap &) {}
#else
#include <QDBusConnection>
#include <QDBusMessage>
#include <QDBusPendingCallWatcher>
#include <QDBusPendingReply>

static const QString NAME = "org.freedesktop.UPower", OBJECT = "/org/freedesktop/UPower", PROPERTIES = "org.freedesktop.DBus.Properties";

UPower::UPower(QObject *parent) : QObject(parent) {
    setOnBattery(false);
    auto bus = QDBusConnection::systemBus();
    bus.connect(NAME, OBJECT, PROPERTIES, "PropertiesChanged", this, SLOT(onProperties(QString, QVariantMap)));
    auto message = QDBusMessage::createMethodCall(NAME, OBJECT, PROPERTIES, "GetAll");
    message << NAME;
    auto *watcher = new QDBusPendingCallWatcher(bus.asyncCall(message, 5000), this);
    connect(watcher, &QDBusPendingCallWatcher::finished, this, [this, watcher] {
        watcher->deleteLater();
        const QDBusPendingReply<QVariantMap> reply = *watcher;
        if (!reply.isError())
            onProperties(NAME, reply.value());
    });
}

void UPower::onProperties(const QString &, const QVariantMap &values) {
    if (values.contains("OnBattery"))
        setOnBattery(values["OnBattery"].toBool());
}
#endif
