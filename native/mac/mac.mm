#include "mac.h"
#include "../windows.h"
#include <QCoreApplication>
#include <QCursor>
#include <QMouseEvent>
#include <unordered_map>
#import <AppKit/AppKit.h>
#import <Carbon/Carbon.h>

static const NSWindowCollectionBehavior EVERYWHERE = NSWindowCollectionBehaviorCanJoinAllSpaces | NSWindowCollectionBehaviorStationary | NSWindowCollectionBehaviorIgnoresCycle;

static ToplevelManager *manager = nullptr;

// Finder gets every click on the desktop, so an invisible window lies over each spot that can be clicked
@interface Spot : NSView {
@public
    QPointer<QQuickWindow> room;
    Qt::MouseButton held;
}
@end

@implementation Spot
- (BOOL)acceptsFirstMouse:(NSEvent *)event {
    return YES;
}
- (void)updateTrackingAreas {
    [super updateTrackingAreas];
    for (NSTrackingArea *area in [self.trackingAreas copy])
        [self removeTrackingArea:area];
    const NSTrackingAreaOptions options = NSTrackingMouseEnteredAndExited | NSTrackingMouseMoved | NSTrackingActiveAlways | NSTrackingInVisibleRect;
    [self addTrackingArea:[[NSTrackingArea alloc] initWithRect:NSZeroRect options:options owner:self userInfo:nil]];
}
- (void)pass:(QEvent::Type)type button:(Qt::MouseButton)button {
    if (!room)
        return;
    const QPointF at = QCursor::pos();
    QMouseEvent event(type, room->mapFromGlobal(at), at, button, held, Qt::NoModifier);
    QCoreApplication::sendEvent(room, &event);
}
- (void)mouseDown:(NSEvent *)event {
    held = Qt::LeftButton;
    [self pass:QEvent::MouseButtonPress button:Qt::LeftButton];
}
- (void)mouseUp:(NSEvent *)event {
    held = Qt::NoButton;
    [self pass:QEvent::MouseButtonRelease button:Qt::LeftButton];
}
- (void)mouseDragged:(NSEvent *)event {
    [self pass:QEvent::MouseMove button:Qt::NoButton];
}
- (void)mouseMoved:(NSEvent *)event {
    [self pass:QEvent::MouseMove button:Qt::NoButton];
}
- (void)mouseEntered:(NSEvent *)event {
    [self pass:QEvent::MouseMove button:Qt::NoButton];
}
- (void)mouseExited:(NSEvent *)event {
    if (!room || held != Qt::NoButton)
        return;
    QEvent leave(QEvent::Leave);
    QCoreApplication::sendEvent(room, &leave);
}
@end

static std::unordered_map<const QObject *, NSMutableArray<NSPanel *> *> spots;

static NSWindow *native(QWindow *window) {
    return ((__bridge NSView *)reinterpret_cast<void *>(window->winId())).window;
}

static NSPanel *spotFor(QQuickWindow *room) {
    NSPanel *panel = [[NSPanel alloc] initWithContentRect:NSZeroRect styleMask:NSWindowStyleMaskBorderless | NSWindowStyleMaskNonactivatingPanel backing:NSBackingStoreBuffered defer:NO];
    panel.releasedWhenClosed = NO;
    panel.opaque = NO;
    // nothing at all would let the clicks through
    panel.backgroundColor = [NSColor colorWithWhite:0 alpha:0.01];
    panel.hasShadow = NO;
    panel.hidesOnDeactivate = NO;
    panel.ignoresMouseEvents = NO;
    panel.animationBehavior = NSWindowAnimationBehaviorNone;
    panel.level = CGWindowLevelForKey(kCGDesktopIconWindowLevelKey) + 1;
    panel.collectionBehavior = EVERYWHERE;
    Spot *view = [[Spot alloc] initWithFrame:NSZeroRect];
    view->room = room;
    view->held = Qt::NoButton;
    panel.contentView = view;
    return panel;
}

void PanelWindow::show() {
    QScreen *on = m_screen ? m_screen->screen : screen();
    if (!m_placed && m_shown) {
        m_placed = true;
        setFlags(Qt::FramelessWindowHint | Qt::NoDropShadowWindowHint | Qt::WindowDoesNotAcceptFocus);
        setScreen(on);
        setGeometry(on->geometry());
        connect(on, &QScreen::geometryChanged, this, [this](const QRect &now) {
            setGeometry(now);
            cut();
        });
        connect(this, &QObject::destroyed, [](QObject *gone) {
            for (NSPanel *panel in spots[gone])
                [panel close];
            spots.erase(gone);
        });
        NSWindow *window = native(this);
        [NSNotificationCenter.defaultCenter addObserverForName:NSWindowDidChangeOcclusionStateNotification object:window queue:nil usingBlock:^(NSNotification *note) {
            if (manager && m_shown)
                manager->cover(on, !(((NSWindow *)note.object).occlusionState & NSWindowOcclusionStateVisible));
        }];
    }
    QQuickWindow::setVisible(m_shown);
    if (m_shown) {
        NSWindow *window = native(this);
        window.level = CGWindowLevelForKey(kCGDesktopWindowLevelKey);
        window.collectionBehavior = EVERYWHERE;
        window.ignoresMouseEvents = YES;
        window.hasShadow = NO;
        [window orderFrontRegardless];
    } else if (manager) {
        manager->cover(on, false);
    }
    cut();
}

void PanelWindow::cut() {
    if (!m_placed)
        return;
    const QList<QRect> wanted = m_region && m_shown ? m_region->rects() : QList<QRect>();
    auto &panels = spots[this];
    if (!panels)
        panels = [NSMutableArray array];
    while (qsizetype(panels.count) < wanted.size())
        [panels addObject:spotFor(this)];
    const CGFloat height = NSScreen.screens.firstObject.frame.size.height;
    for (NSUInteger i = 0; i < panels.count; i++) {
        if (qsizetype(i) >= wanted.size()) {
            [panels[i] orderOut:nil];
            continue;
        }
        const QRect at = wanted[i].translated(geometry().topLeft());
        [panels[i] setFrame:NSMakeRect(at.x(), height - at.y() - at.height(), at.width(), at.height()) display:NO];
        if (!panels[i].visible)
            [panels[i] orderFrontRegardless];
    }
}

// ---

QVariantList Toplevel::screens() const {
    QVariantList out;
    for (QScreen *screen : QGuiApplication::screens())
        if (outputs.contains(screen))
            out << QVariant::fromValue<QObject *>(ShellScreen::of(screen));
    return out;
}

void Toplevel::activate() {
    [NSApp activateIgnoringOtherApps:YES];
    for (NSWindow *window in NSApp.windows)
        if (window.canBecomeMainWindow)
            [window makeKeyAndOrderFront:nil];
}

ToplevelManager::ToplevelManager(QObject *parent) : QObject(parent) {
    manager = this;
    auto *own = new Toplevel(this);
    own->appId = "musicroom";
    m_list.all << own;
}

void ToplevelManager::add(void *) {}

void ToplevelManager::drop(Toplevel *one) {
    m_list.all.removeOne(one);
    emit m_list.valuesChanged();
    one->deleteLater();
}

// macOS only says whether anything of the room can still be seen, that counts as a maximised window
void ToplevelManager::cover(QScreen *screen, bool covered) {
    Toplevel *known = nullptr;
    for (QObject *one : std::as_const(m_list.all))
        if (auto *window = static_cast<Toplevel *>(one); window->outputs.contains(screen))
            known = window;
    if (covered == (known != nullptr))
        return;
    if (known) {
        drop(known);
        return;
    }
    auto *window = new Toplevel(this);
    window->maximized = true;
    window->outputs << screen;
    m_list.all << window;
    emit m_list.valuesChanged();
}

Hyprland::Hyprland(QObject *parent) : QObject(parent) {}
QObject *Hyprland::monitorFor(QObject *) { return nullptr; }
void Hyprland::ask() {}

bool canLieBehind() { return true; }

// ---

QString appName(const QString &bundle) {
    NSURL *place = [NSWorkspace.sharedWorkspace URLForApplicationWithBundleIdentifier:bundle.toNSString()];
    return place ? QString::fromNSString(place.lastPathComponent.stringByDeletingPathExtension) : bundle.section('.', -1);
}

static std::function<void()> whenOpened;

@interface Reopener : NSObject
@end

@implementation Reopener
- (void)reopen:(NSAppleEventDescriptor *)event with:(NSAppleEventDescriptor *)reply {
    whenOpened();
}
@end

void hideFromDock(const std::function<void()> &opened) {
    [NSApp setActivationPolicy:NSApplicationActivationPolicyAccessory];
    // otherwise macOS slows it down while there is no window, and the room comes late
    static id busy = [NSProcessInfo.processInfo beginActivityWithOptions:NSActivityUserInitiatedAllowingIdleSystemSleep reason:@"Waiting for music"];
    Q_UNUSED(busy);
    static Reopener *reopener = [Reopener new];
    whenOpened = opened;
    QTimer::singleShot(0, qApp, [] {
        [NSAppleEventManager.sharedAppleEventManager setEventHandler:reopener andSelector:@selector(reopen:with:) forEventClass:kCoreEventClass andEventID:kAEReopenApplication];
    });
}

void showInDock() {
    [NSApp setActivationPolicy:NSApplicationActivationPolicyRegular];
    NSApp.appearance = [NSAppearance appearanceNamed:NSAppearanceNameDarkAqua];
    [NSApp activateIgnoringOtherApps:YES];
}
