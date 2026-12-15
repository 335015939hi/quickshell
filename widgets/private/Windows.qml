import QtQuick
import QtQuick.Layouts
import Quickshell
import qs
import qs.widgets.private as Private

Private.AnimatedRepeater {
    id: root

    required property var windows
    required property var workspace
    property var window: null
    signal entered
    signal exited
    signal clicked

    property int minimumCell: 24
    property real cellSize: minimumCell

    property int iconSize: 3 * Globals.spacing
    property color hoverColor: Matugen.primary_a

    // Use the global toplevel list and filter by each object's current
    // workspace. workspace.toplevels can retain stale entries after a
    // refreshToplevels race in Quickshell.
    readonly property var workspaceWindows: {
        const values = root.windows && root.windows.values;
        const source = values !== undefined && typeof values !== "function"
            ? values
            : root.windows;

        if (!source || !root.workspace)
            return [];

        const result = [];
        for (let i = 0; i < source.length; ++i) {
            const toplevel = source[i];
            if (toplevel && toplevel.workspace === root.workspace)
                result.push(toplevel);
        }

        return result;
    }

    sourceModel: workspaceWindows
    delegate: IconButton {
        id: delegateRoot
        Layout.alignment: Qt.AlignCenter
        Layout.preferredWidth: root.cellSize
        Layout.preferredHeight: root.cellSize

        Layout.minimumWidth: Math.min(root.minimumCell, root.cellSize)
        Layout.minimumHeight: Math.min(root.minimumCell, root.cellSize)

        Layout.maximumWidth: root.cellSize
        Layout.maximumHeight: root.cellSize
        width: cellSize
        height: cellSize

        iconSize: root.iconSize
        opacity: 1
        source: root.windowAppId(modelData)
        hoverColor: root.hoverColor

        required property var modelData
        required property bool arExiting
        required property bool arEntering

        signal arExitFinished
        signal arEnterFinished
        onArExitingChanged: {
            if (!arExiting) {
                // An item may return before its exit animation completes.
                // Stop the animation and restore its visual state.
                exitAnimation.stop();
                opacity = 1;
            }
        }

        SequentialAnimation {
            id: exitAnimation

            running: delegateRoot.arExiting

            NumberAnimation {
                target: delegateRoot
                property: "opacity"
                to: 0
                duration: 200
            }

            onFinished: {
                if (delegateRoot.arExiting)
                    delegateRoot.arExitFinished();
            }
        }
        onArEnteringChanged: {
            if (arEntering) {
                arEnterFinished();
            }
        }

        onClicked: {
            root.window = modelData;
            root.clicked();
        }
        onEntered: {
            root.window = modelData;
            root.entered();
        }
        onExited: {
            if (root.window === modelData)
                root.window = null;
            root.exited();
        }
    }

    function windowAppId(window) {
        let appId = window.wayland ? window.wayland.appId : "";

        let ipc = window.lastIpcObject;

        let candidates = [];

        if (appId)
            candidates.push(appId);

        if (ipc) {
            if (ipc.initialClass)
                candidates.push(ipc.initialClass);

            if (ipc.class)
                candidates.push(ipc.class);
        }

        for (let candidate of candidates) {
            let entry = DesktopEntries.heuristicLookup(candidate);

            if (!entry)
                entry = DesktopEntries.byId(candidate);

            if (entry)
                return Quickshell.iconPath(entry.icon);
        }

        return Quickshell.iconPath("application-x-executable");
    }
}
