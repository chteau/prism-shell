pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications

Singleton {
    id: root
    function iconOf(n) { return n.appIcon || DesktopEntries.byId(n.desktopEntry)?.icon || n.desktopEntry || "dialog-information" }
    property bool dnd: false
    property bool gaming: false     // set by GameMode; keeps your own choice above untouched
    property bool focus: false      // set by Focus
    property bool night: false      // set by "prism nightshift"
    readonly property var list: server.item?.trackedNotifications.values ?? []
    property var latest: null
    signal arrived

    // Under GNOME the name is taken, so the server only exists in the full session.
    LazyLoader {
        id: server
        active: Session.full
        NotificationServer {
            bodySupported: true
            actionsSupported: true
            imageSupported: true
            persistenceSupported: true
            onNotification: n => {
                n.tracked = !n.transient
                root.latest = { summary: n.summary, body: n.body, app: n.appName, icon: root.iconOf(n), image: n.image }
                if (!(root.dnd || root.gaming || root.night || root.focus) || n.urgency === NotificationUrgency.Critical) root.arrived()
            }
        }
    }
    function clear() { for (const n of [...list]) n.dismiss() }
}
