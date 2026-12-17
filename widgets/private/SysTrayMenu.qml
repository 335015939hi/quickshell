import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import qs
import qs.widgets.private as Private

ColumnLayout {
    id: root

    property var menu
    property alias stack: menuStack
    property alias busy: menuStack.busy

    spacing: 0

    function pushSubmenu(entry) {
        menuStack.push(submenuPageComponent, {
            menu: entry
        });
    }

    function popSubmenu() {
        if (menuStack.depth > 1)
            menuStack.pop();
    }

    Component {
        id: submenuPageComponent

        Private.SysTrayMenuPage {
            canGoBack: true

            onSubmenuRequested: function (entry) {
                root.pushSubmenu(entry);
            }

            onBackRequested: root.popSubmenu()
        }
    }

    StackView {
        id: menuStack

        Layout.fillWidth: true
        Layout.preferredHeight: implicitHeight

        implicitHeight: currentItem ? currentItem.implicitHeight : 0
        clip: true

        Behavior on implicitHeight {
            NumberAnimation {
                duration: Globals.animationTime
                easing.type: Easing.InOutCubic
            }
        }

        initialItem: Private.SysTrayMenuPage {
            menu: root.menu

            onSubmenuRequested: function (entry) {
                root.pushSubmenu(entry);
            }

            onBackRequested: root.popSubmenu()
        }
    }
}
