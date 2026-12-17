//LockSurface.qml
import Quickshell.Wayland
import QtQuick
import qs
import "." as Lock

WlSessionLockSurface {
    id: root

    required property WlSessionLock sessionLock
    required property bool unlockRequested

    color: page.opacity === 1 ? "#000000" : "transparent"
    property bool initialized: false

    function initialize() {
        if (initialized)
            return;

        initialized = true;

        if (unlockRequested)
            unlock();
        else
            lock();
    }

    onScreenChanged: Qt.callLater(initialize)
    onVisibleChanged: Qt.callLater(initialize)

    Lock.PageContents {
        id: page
        opacity: 0
        anchors.fill: parent
        onAuthenticated: root.unlock()
    }

    NumberAnimation {
        id: slide

        target: page
        property: "opacity"
        duration: Globals.animationTime * 4
        easing.type: Easing.InOutCubic

        onFinished: {
            if (page.opacity == 0)
                root.sessionLock.locked = false;
        }
    }

    function lock() {
        slide.stop();
        slide.to = 1;
        slide.start();

        Globals.screenLocked = true;
    }

    function unlock() {
        slide.stop();
        slide.to = 0;
        slide.start();
        Globals.screenLocked = false;
    }

    onUnlockRequestedChanged: {
        if (unlockRequested)
            unlock();
        else
            lock();
    }

    Component.onCompleted: Qt.callLater(initialize)
}
