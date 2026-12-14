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

    // The popup queue is a ListModel so insertions/removals update only one
    // delegate. A JavaScript array replacement resets a Repeater and restarts
    // every remaining notification's expiration animation.
    readonly property int activeCount: activeEntries.length
    readonly property int popupCount: _popupNotifications.count
    property alias popupNotifications: _popupNotifications
    property var centerNotifications: []
    property var activeEntries: []
    property int nextEntryUid: 1

    ListModel {
        id: _popupNotifications
    }

    property alias history: _history
    ListModel {
        id: _history
    }

    Component {
        id: entryComponent

        QtObject {
            property var notification: null
            property int uid: 0
            property bool unread: true
            property bool deleted: false
        }
    }

    function removeFromModel(model, entry) {
        return model.filter(item => item !== entry);
    }

    function findEntry(notification) {
        for (const entry of activeEntries) {
            if (entry.notification === notification)
                return entry;
        }

        return null;
    }

    function findEntryByUid(uid) {
        for (const entry of activeEntries) {
            if (entry.uid === uid)
                return entry;
        }

        return null;
    }

    function popupIndexForEntry(entry) {
        for (let i = 0; i < _popupNotifications.count; ++i) {
            if (_popupNotifications.get(i).uid === entry.uid)
                return i;
        }

        return -1;
    }

    function addPopup(entry) {
        _popupNotifications.insert(0, {
            uid: entry.uid
        });
    }

    function removePopup(entry) {
        const index = popupIndexForEntry(entry);
        if (index >= 0)
            _popupNotifications.remove(index);
    }

    function moveToCenter(entry) {
        if (!entry || entry.deleted)
            return;

        removePopup(entry);

        if (centerNotifications.indexOf(entry) < 0)
            centerNotifications = [entry].concat(centerNotifications);
    }

    // Expiration only ends the toast. Do not call Notification.expire():
    // that destroys the Notification and invalidates its actions/reply API.
    function expireNotification(entry) {
        if (!entry || !entry.notification || !entry.notification.tracked)
            return;

        moveToCenter(entry);
    }

    function movePopupsToCenter() {
        const entries = [];

        for (let i = 0; i < _popupNotifications.count; ++i) {
            const entry = findEntryByUid(_popupNotifications.get(i).uid);
            if (entry)
                entries.push(entry);
        }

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

        markRead(entry);
        entry.deleted = true;

        if (entry.notification.tracked)
            entry.notification.dismiss();
    }

    function removeHistory(index) {
        if (index >= 0 && index < _history.count)
            _history.remove(index);
    }

    // Clear non-resident notifications, retaining resident notifications.
    function clearNotifications() {
        const entries = activeEntries.slice();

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

        removePopup(entry);
        centerNotifications = removeFromModel(centerNotifications, entry);
        activeEntries = removeFromModel(activeEntries, entry);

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
            // Notify can replace an existing notification. Quickshell updates
            // the same Notification object and emits it again; keep its
            // existing entry instead of creating a duplicate and adding a
            // second closed-signal handler.
            const existing = root.findEntry(notification);
            if (existing) {
                if (existing.deleted)
                    return;

                if (!existing.unread) {
                    existing.unread = true;
                    root.unreadCount++;
                }

                root.removePopup(existing);
                root.centerNotifications = root.removeFromModel(root.centerNotifications, existing);

                if (root.suspendNotificationPopup > 0)
                    root.centerNotifications = [existing].concat(root.centerNotifications);
                else
                    root.addPopup(existing);

                return;
            }

            notification.tracked = true;

            const entry = entryComponent.createObject(root, {
                notification: notification,
                uid: root.nextEntryUid++
            });

            if (!entry) {
                notification.tracked = false;
                return;
            }

            activeEntries = [entry].concat(activeEntries);

            if (root.suspendNotificationPopup > 0)
                centerNotifications = [entry].concat(centerNotifications);
            else
                addPopup(entry);

            root.unreadCount++;

            notification.closed.connect(reason => {
                root.finishNotification(notification, reason);
            });
        }
    }
}
