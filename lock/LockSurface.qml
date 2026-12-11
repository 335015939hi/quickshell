import Quickshell.Wayland
import QtQuick
import qs
import "." as Lock

WlSessionLockSurface {
    id: root

    required property WlSessionLock sessionLock
    required property bool unlockRequested

    color: "transparent"
    property bool initialized: false

    function initialize() {
        if (initialized || page.height <= 0)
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
        width: root.screen ? root.screen.width : 0
        height: root.screen ? root.screen.height : 0
        x: 0
        y: -height
    }

    NumberAnimation {
        id: slide

        target: page
        property: "y"
        duration: Globals.animationTime * 2
        easing.type: Easing.InOutCubic

        onFinished: {
            if (page.y < 0)
                root.sessionLock.locked = false;
        }
    }

    function lock() {
        slide.stop();
        slide.to = 0;
        slide.start();
    }

    function unlock() {
        slide.stop();
        slide.to = -page.height;
        slide.start();
    }

    onUnlockRequestedChanged: {
        if (unlockRequested)
            unlock();
        else
            lock();
    }

    Component.onCompleted: Qt.callLater(initialize)
}
