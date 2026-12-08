// NotificationService.qml
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Notifications

Singleton {
    id: root

    property alias notifications: notificationServer
    property int suspendNotificationPopup: 0
    property int unreadCount: 0

    readonly property int activeCount: _activeEntries.values.length

    property alias popupNotifications: _popupNotifications
    ObjectModel {
        id: _popupNotifications
    }

    property alias centerNotifications: _centerNotifications
    ObjectModel {
        id: _centerNotifications
    }

    property alias history: _history
    ListModel {
        id: _history
    }

    // Keep the original Notification objects in this model while they are
    // actionable. The popup and center models contain references to entries
    // from this model, never copies of the notification itself.
    ObjectModel {
        id: _activeEntries
    }

    Component {
        id: entryComponent

        QtObject {
            property var notification: null
            property bool unread: true
            property bool deleted: false
        }
    }

    function removeFromModel(model, entry) {
        const index = model.indexOf(entry);
        if (index >= 0)
            model.remove(index);
    }

    function findEntry(notification) {
        for (const entry of _activeEntries.values) {
            if (entry.notification === notification)
                return entry;
        }

        return null;
    }

    function moveToCenter(entry) {
        if (!entry || entry.deleted)
            return;

        removeFromModel(_popupNotifications, entry);

        if (_centerNotifications.indexOf(entry) < 0)
            _centerNotifications.insert(0, entry);
    }

    // Expiration only ends the toast. Do not call Notification.expire():
    // that destroys the Notification and invalidates its actions/reply API.
    function expireNotification(entry) {
        if (!entry || !entry.notification || !entry.notification.tracked)
            return;

        moveToCenter(entry);
    }

    function movePopupsToCenter() {
        const entries = _popupNotifications.values.slice();

        for (const entry of entries)
            moveToCenter(entry);
    }

    function markRead(entry) {
        if (!entry || entry.deleted)
            return;

        if (entry.unread) {
            entry.unread = false;
            unreadCount = Math.max(0, unreadCount - 1);
        }

        moveToCenter(entry);
    }

    // Dismissing a toast is a user action: keep a read-only history record.
    function dismissNotification(entry) {
        if (!entry || !entry.notification || entry.deleted)
            return;

        markRead(entry);
        if (entry.notification.tracked)
            entry.notification.dismiss();
    }

    // Removing a notification from the center is deliberately different from
    // dismissing a toast: it must not create another history entry.
    function removeNotification(entry) {
        if (!entry || !entry.notification || entry.deleted)
            return;

        entry.deleted = true;
        markRead(entry);

        if (entry.notification.tracked)
            entry.notification.dismiss();
    }

    function removeHistory(index) {
        if (index >= 0 && index < _history.count)
            _history.remove(index);
    }

    // Clear non-resident notifications, retaining resident notifications
    // that are intended to remain until explicitly closed by their source.
    function clearNotifications() {
        const entries = _activeEntries.values.slice();

        for (const entry of entries) {
            if (!entry.notification.resident)
                removeNotification(entry);
        }

        for (let i = _history.count - 1; i >= 0; --i) {
            if (!_history.get(i).resident)
                _history.remove(i);
        }
    }

    function finishNotification(notification, reason) {
        const entry = findEntry(notification);
        if (!entry)
            return;

        removeFromModel(_popupNotifications, entry);
        removeFromModel(_centerNotifications, entry);
        removeFromModel(_activeEntries, entry);

        if (entry.unread)
            unreadCount = Math.max(0, unreadCount - 1);

        if (!entry.deleted && !notification.transient) {
            _history.insert(0, {
                id: notification.id,
                appName: notification.appName,
                appIcon: notification.appIcon,
                desktopEntry: notification.desktopEntry,
                summary: notification.summary,
                body: notification.body,
                image: notification.image,
                urgency: notification.urgency,
                hasActionIcons: false,
                hasInlineReply: false,
                inlineReplyPlaceholder: "",
                actions: [],
                hints: notification.hints,
                lastGeneration: notification.lastGeneration,
                resident: notification.resident,
                transient: notification.transient,
                tracked: false,
                read: !entry.unread,
                timestamp: Date.now()
            });

            // Prevent unbounded growth while preserving a useful history.
            if (_history.count > 100)
                _history.remove(100, _history.count - 100);
        }

        entry.destroy();
    }

    onSuspendNotificationPopupChanged: {
        if (suspendNotificationPopup > 0)
            movePopupsToCenter();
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
        persistenceSupported: true

        onNotification: notification => {
            notification.tracked = true;

            const entry = entryComponent.createObject(root, {
                notification: notification
            });

            if (!entry) {
                notification.tracked = false;
                return;
            }

            _activeEntries.insert(0, entry);

            if (root.suspendNotificationPopup > 0)
                _centerNotifications.insert(0, entry);
            else
                _popupNotifications.insert(0, entry);

            root.unreadCount++;

            notification.closed.connect(reason => {
                root.finishNotification(notification, reason);
            });

            console.log(notification.appName, notification.summary, notification.body);
        }
    }
}
