import QtQuick
import QtQml.Models

// A Repeater whose backing model is kept stable while sourceModel is reconciled.
//
// sourceModel may be a JavaScript array or an ObjectModel exposing a .values
// array (as Quickshell's Hyprland workspace.toplevels does). Each source item
// is exposed to the delegate through the usual modelData role.
//
// Delegates that animate removal must declare:
//   required property bool arExiting
//   signal arExitFinished()
//
// They may also use arEntering / arEnterFinished for insertion animations.
// Emit arExitFinished only after the exit animation has actually finished.
// If an exiting item reappears before then, arExiting becomes false and the
// same delegate instance is reused.
//
// This component intentionally uses sourceModel instead of model: its
// inherited Repeater.model is occupied by the internal DelegateModel.

Repeater {
    id: root

    property var sourceModel: null

    // Must identify an item consistently across source-model replacements.
    // "address" is suitable for Quickshell HyprlandToplevel objects.
    property string keyRole: "address"

    // Optional alternative to keyRole: function(item, index) { return item.id; }
    property var keyProvider: null

    // New items added after initial synchronization enter by default.
    // Initial items do not animate unless animateInitialItems is enabled.
    property bool animateNewItems: true
    property bool animateInitialItems: false

    // Resolve ObjectModel.values while also accepting ordinary JS arrays.
    readonly property var resolvedModel: {
        if (root.sourceModel === null || root.sourceModel === undefined)
            return [];

        const values = root.sourceModel.values;

        // Array.prototype.values is a function, not a model's values property.
        if (values !== undefined && typeof values !== "function")
            return values === null || values === undefined ? [] : values;

        return root.sourceModel;
    }

    property bool _ready: false
    property bool _syncScheduled: false
    property bool _hasSynchronized: false
    property bool _warnedMissingKey: false
    property int _nextFallbackKey: 0
    property var _delegateConnections: []

    property ListModel _presentationModel: ListModel {
        dynamicRoles: true
    }

    property DelegateModel _visualModel: DelegateModel {
        model: root._presentationModel
        delegate: root.delegate
    }

    model: root._visualModel

    property Component _delegateConnectionComponent: Component {
        Connections {
            property var delegateItem: null

            target: delegateItem
            ignoreUnknownSignals: true

            function onArEnterFinished() {
                const item = delegateItem;
                Qt.callLater(() => root._delegateEnterFinished(item));
            }

            function onArExitFinished() {
                const item = delegateItem;
                // Defer removal until the current model reconciliation has
                // completed. A delegate is allowed to finish immediately.
                Qt.callLater(() => root._delegateExitFinished(item));
            }
        }
    }

    Component.onCompleted: {
        root._ready = true;
        root._scheduleSync();
    }

    onSourceModelChanged: root._scheduleSync()
    onResolvedModelChanged: root._scheduleSync()
    onKeyRoleChanged: root._scheduleSync()
    onKeyProviderChanged: root._scheduleSync()

    // Quickshell ObjectModel.values is a reactive list view, but the list
    // itself can be mutated in place. A var property containing that list
    // does not reliably emit resolvedModelChanged for those mutations.
    // Listen to ObjectModel's structural signals and reconcile afterwards.
    Connections {
        target: root.sourceModel
                && typeof root.sourceModel.objectInsertedPost === "function"
            ? root.sourceModel : null
        ignoreUnknownSignals: true

        function onObjectInsertedPost(object, index) {
            root._scheduleSync();
        }

        function onObjectRemovedPost(object, index) {
            root._scheduleSync();
        }
    }

    // Use Connections rather than assigning the root's signal handlers, so
    // consumers can still attach their own onItemAdded/onItemRemoved handlers.
    Connections {
        target: root

        function onItemAdded(index, item) {
            root._trackDelegate(item);
        }

        function onItemRemoved(index, item) {
            root._untrackDelegate(item);
        }
    }

    // Re-run synchronization after mutating a JavaScript array in place.
    // ObjectModel.values changes normally trigger resolvedModelChanged.
    function refresh() {
        _synchronize();
    }

    function _scheduleSync() {
        if (!root._ready || root._syncScheduled)
            return;

        root._syncScheduled = true;
        Qt.callLater(() => {
            root._syncScheduled = false;
            root._synchronize();
        });
    }

    function _findIndexByKey(key) {
        for (let i = 0; i < root._presentationModel.count; ++i) {
            if (root._presentationModel.get(i).arKey === key)
                return i;
        }

        return -1;
    }

    function _findExistingObjectKey(item) {
        for (let i = 0; i < root._presentationModel.count; ++i) {
            const row = root._presentationModel.get(i);
            if (row.modelData === item)
                return row.arKey;
        }

        return null;
    }

    function _makeKey(item, index, primitiveOccurrences) {
        let value;

        if (typeof root.keyProvider === "function") {
            value = root.keyProvider(item, index);
        } else if (root.keyRole && item !== null && item !== undefined) {
            value = item[root.keyRole];
        }

        if (value === undefined || value === null || value === "") {
            // If there is no key role, object identity still lets the same
            // QObject instance survive a source-model replacement.
            if (item !== null && (typeof item === "object" || typeof item === "function")) {
                const existingKey = _findExistingObjectKey(item);
                if (existingKey !== null)
                    return existingKey;

                if (!root._warnedMissingKey) {
                    console.warn(
                        "AnimatedRepeater: an item has no usable '" + root.keyRole
                        + "' key. Matching it by object identity; use keyRole or "
                        + "keyProvider for replacements that create new objects."
                    );
                    root._warnedMissingKey = true;
                }

                return "object:" + (++root._nextFallbackKey);
            }

            // Primitive values have no object identity. Include their
            // occurrence number so repeated values remain distinct.
            const primitiveKey = typeof item + ":" + String(item);
            const occurrence = primitiveOccurrences[primitiveKey] || 0;
            primitiveOccurrences[primitiveKey] = occurrence + 1;
            return "value:" + primitiveKey + ":" + occurrence;
        }

        return typeof value + ":" + String(value);
    }

    function _snapshotSource() {
        const source = root.resolvedModel;

        if (source === null || source === undefined)
            return [];

        if (typeof source.length !== "number") {
            console.warn(
                "AnimatedRepeater: sourceModel must be an array or expose "
                + "an array-valued .values property."
            );
            return null;
        }

        const result = [];
        for (let i = 0; i < source.length; ++i)
            result.push(source[i]);

        return result;
    }

    function _synchronize() {
        const sourceItems = _snapshotSource();
        if (sourceItems === null)
            return;

        const incoming = [];
        const incomingKeys = Object.create(null);
        const primitiveOccurrences = Object.create(null);

        // Validate the complete incoming snapshot before touching the visual
        // model. Duplicate keys make it impossible to preserve identity safely.
        for (let i = 0; i < sourceItems.length; ++i) {
            const item = sourceItems[i];
            const key = _makeKey(item, i, primitiveOccurrences);

            if (Object.prototype.hasOwnProperty.call(incomingKeys, key)) {
                console.warn("AnimatedRepeater: duplicate item key '" + key + "'.");
                return;
            }

            incomingKeys[key] = true;
            incoming.push({ key: key, item: item });
        }

        // Mark absent rows as exiting, but keep them in the visual model until
        // their own delegate reports that its exit animation has completed.
        for (let i = 0; i < root._presentationModel.count; ++i) {
            const row = root._presentationModel.get(i);

            if (!Object.prototype.hasOwnProperty.call(incomingKeys, row.arKey)
                    && !row.arExiting) {
                root._presentationModel.setProperty(i, "arEntering", false);
                root._presentationModel.setProperty(i, "arExiting", true);
            }
        }

        const initialSync = !root._hasSynchronized;

        // Update/reuse existing rows, append genuinely new rows, then move
        // them into source order. ListModel move operations preserve delegates.
        for (let target = 0; target < incoming.length; ++target) {
            const entry = incoming[target];
            let index = _findIndexByKey(entry.key);

            if (index < 0) {
                root._presentationModel.append({
                    arKey: entry.key,
                    modelData: entry.item,
                    arEntering: initialSync
                        ? root.animateInitialItems
                        : root.animateNewItems,
                    arExiting: false
                });

                index = root._presentationModel.count - 1;
            } else {
                const oldRow = root._presentationModel.get(index);
                root._presentationModel.setProperty(index, "modelData", entry.item);

                if (oldRow.arExiting) {
                    // The item returned before its exit animation completed.
                    // Keep its delegate and let it reverse/cancel the exit.
                    root._presentationModel.setProperty(index, "arExiting", false);
                    root._presentationModel.setProperty(index, "arEntering", true);
                }
            }

            if (index !== target)
                root._presentationModel.move(index, target, 1);
        }

        root._hasSynchronized = true;
    }

    function _trackDelegate(item) {
        const connection = root._delegateConnectionComponent.createObject(root, {
            delegateItem: item
        });

        if (!connection) {
            console.warn("AnimatedRepeater: could not create delegate signal connections.");
            return;
        }

        root._delegateConnections.push({
            item: item,
            connection: connection
        });
    }

    function _untrackDelegate(item) {
        for (let i = 0; i < root._delegateConnections.length; ++i) {
            const entry = root._delegateConnections[i];

            if (entry.item === item) {
                root._delegateConnections.splice(i, 1);
                entry.connection.destroy();
                return;
            }
        }
    }

    function _indexOfDelegate(item) {
        for (let i = 0; i < root._presentationModel.count; ++i) {
            if (root.itemAt(i) === item)
                return i;
        }

        return -1;
    }

    function _delegateEnterFinished(item) {
        const index = _indexOfDelegate(item);
        if (index < 0)
            return;

        const row = root._presentationModel.get(index);
        if (row.arEntering && !row.arExiting)
            root._presentationModel.setProperty(index, "arEntering", false);
    }

    function _delegateExitFinished(item) {
        const index = _indexOfDelegate(item);
        if (index < 0)
            return;

        // Ignore a stale completion from an exit that was cancelled because
        // the same key reappeared in the source model.
        if (root._presentationModel.get(index).arExiting)
            root._presentationModel.remove(index);
    }
}
