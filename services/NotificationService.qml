//NotificationService.qml
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Notifications

Singleton {
    id: root

    property alias notifications: notificationServer
    property int suspendNotificationPopup: 0

    property alias history: _history
    ListModel {
        id: _history
    }
    property alias expired: _expired
    ListModel {
        id: _expired
    }
    property alias active: _active
    ListModel {
        id: _active
    }

    NotificationServer {
        id: notificationServer
        actionsSupported: true
        actionIconsSupported: true
        bodySupported: true
        bodyMarkupSupported: true
        bodyHyperlinksSupported: true
        bodyImagesSupported: true
        imageSupported: true
        inlineReplySupported: true
        keepOnReload: false
        persistenceSupported: false
        onNotification: notification => {
            notification.tracked = true;
            notification.autoDismissed = false;
            notification.finished = false;
            notification.active = true;

            active.insert(0, notification);

            notification.closed.connect(reason => {
                notification.active = false;
                if (!notification.transient) {
                    let n = {
                        id: notification.id,
                        appName: notification.appName,
                        appIcon: notification.appIcon,
                        actions: notification.actions,
                        desktopEntry: notification.desktopEntry,
                        summary: notification.summary,
                        body: notification.body,
                        image: notification.image,
                        urgency: notification.urgency,
                        hasActionIcons: notification.hasActionIcons,
                        hasInlineReply: notification.hasInlineReply,
                        actions: notification.actions,
                        hints: notification.hints,
                        inlineReplyPlaceholder: notification.inlineReplyPlaceholder,
                        lastGeneration: notification.lastGeneration,
                        resident: notification.resident,
                        transient: notification.transient,
                        tracked: notification.tracked,
                        timestamp: Date.now()
                    };
                    n.finished = true;
                    history.insert(0, n);
                }
            });
            console.log(notification.appName, notification.summary, notification.body);
        }
    }
}
