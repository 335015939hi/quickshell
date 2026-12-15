import QtQuick
import QtQuick.Layouts
import Quickshell
import qs
import qs.widgets.private as Private

Private.AnimatedRepeater {
    id: root

    required property var windows
    property var window: null
    signal entered
    signal exited
    signal clicked

    property int minimumCell: 24
    property real cellSize: minimumCell

    property int iconSize: 3 * Globals.spacing
    property color hoverColor: Matugen.primary_a

    sourceModel: windows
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
        source: root.windowAppId(modelData)
        hoverColor: root.hoverColor

        required property var modelData
        required property bool arExiting
        required property bool arEntering

        signal arExitFinished
        signal arEnterFinished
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
