import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import qs

Scope {
    id: root

    property bool unlockRequested: false

    function lock(): void {
        unlockRequested = false;
        _sessionLock.locked = true;
    }

    function unlock(): void {
        if (_sessionLock.locked)
            unlockRequested = true;
    }

    function toggle(): void {
        if (!_sessionLock.locked)
            lock();
        else if (unlockRequested)
            lock();
        else
            unlock();
    }

    WlSessionLock {
        id: _sessionLock

        surface: Component {
            LockSurface {
                sessionLock: _sessionLock
                unlockRequested: root.unlockRequested
            }
        }
    }

    IpcHandler {
        target: "lockScreen"

        function lock(): void {
            root.lock();
        }

        function unlock(): void {
            root.unlock();
        }

        function toggle(): void {
            root.toggle();
        }

        function isLocked(): bool {
            return _sessionLock.locked;
        }
    }
}
