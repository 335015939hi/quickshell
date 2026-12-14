import QtQuick
import QtQml
import QtQuick.Controls
import QtQuick.Layouts
import qs

ColumnLayout {
    id: root

    signal exit

    function pushPageView(page: PageView) {
        stack.push(page.component);
        title.text = Qt.binding(() => {
            return page.title;
        });
        page.pageStack = root;
        pageViewList.push(page);
        pageViewDepth++;
    }
    function popPageView() {
        //if (root.currentPageView)
        //     root.currentPageView.pageStack = null;
        stack.pop();
        pageViewList.pop();
        pageViewDepth--;
        title.text = root.currentPageView ? root.currentPageView.title : "";
    }
    property PageView initialPageView: null
    Component.onCompleted: {
        if (root.initialPageView) {
            root.pushPageView(initialPageView);
        }
    }
    property var pageViewList: []//internal use, do not write exterally
    property int pageViewDepth: 0 //this does not bind to pageViewList.length, we must update manually
    readonly property PageView currentPageView: root.pageViewDepth > 0 ? root.pageViewList[root.pageViewDepth - 1] : null

    //stackview aliases
    property alias busy: stack.busy
    property alias currentItem: stack.currentItem
    property alias depth: stack.depth
    property alias empty: stack.empty
    property alias initialItem: stack.initialItem
    property alias pushEnter: stack.pushEnter
    property alias pushExit: stack.pushExit
    property alias popEnter: stack.popEnter
    property alias popExit: stack.popExit
    property alias replaceEnter: stack.replaceEnter
    property alias replaceExit: stack.replaceExit
    /*function push() {
        pageViewList.push(null);
        return stack.push.apply(stack, arguments);
    }
    function pop() {
        return stack.pop.apply(stack, arguments);
    }
    function replace() {
        return stack.replace.apply(stack, arguments);
    }
    function clear() {
        return stack.clear.apply(stack, arguments);
    }
    function get() {
        return stack.get.apply(stack, arguments);
    }
    function find() {
        return stack.find.apply(stack, arguments);
    }
    function pushItem() {
        return stack.pushItem.apply(stack, arguments);
    }
    function pushItems() {
        return stack.pushItems.apply(stack, arguments);
    }
    function popCurrentItem() {
        return stack.popCurrentItem.apply(stack, arguments);
    }
    function popToIndex() {
        return stack.popToIndex.apply(stack, arguments);
    }
    function popToItem() {
        return stack.popToItem.apply(stack, arguments);
    }
    function replaceCurrentItem() {
        return stack.replaceCurrentItem.apply(stack, arguments);
      }*/

    Shortcut {
        sequence: "Esc"
        context: Qt.WindowShortcut
        autoRepeat: false

        onActivated: {
            if (root.busy)
                return;

            if (root.pageViewDepth > 1)
                root.popPageView();
            else
                root.exit();
        }
    }

    Item {
        Layout.fillWidth: true
        height: settingsButton.height
        IconButton {
            id: goBackIcon
            icon: "go-previous"
            anchors.left: parent.left
            onClicked: {
                if (stack.depth <= 1) {
                    root.exit();
                } else {
                    root.popPageView();
                }
            }
        }
        CrossFadeText {
            id: title
            anchors.centerIn: parent
            font.pixelSize: parent.height / 2
            text: root.initialPageView ? root.initialPageView.title : ""
            color: Matugen.on_surface
            sizeChangeAnimation: false
        }
        Rectangle {
            width: root.currentPageView ? (root.currentPageView.configPage ? settingsButton.width : 0) : 0
            visible: width > 0
            height: settingsButton.height
            anchors.right: parent.right
            color: "transparent"
            Behavior on width {
                NumberAnimation {
                    duration: Globals.animationTime
                    easing.type: Easing.InOutCubic
                }
            }
            IconButton {
                id: settingsButton
                icon: "preferences-system-symbolic"
                onClicked: {
                    root.pushPageView(currentPageView.configPage);
                }
            }
        }
    }

    StackView {
        id: stack

        Layout.fillWidth: true
        Layout.fillHeight: true

        pushEnter: Transition {
            XAnimator {
                from: stack.width
                to: 0
                duration: Globals.animationTime
                easing.type: Easing.InOutCubic
            }
        }
        pushExit: Transition {
            XAnimator {
                from: 0
                to: -stack.width
                duration: Globals.animationTime
                easing.type: Easing.InOutCubic
            }
        }
        popEnter: Transition {
            XAnimator {
                from: -stack.width
                to: 0
                duration: Globals.animationTime
                easing.type: Easing.InOutCubic
            }
        }
        popExit: Transition {
            XAnimator {
                from: 0
                to: stack.width
                duration: Globals.animationTime
                easing.type: Easing.InOutCubic
            }
        }
    }
}
