import QtQml
import QtQuick
import QtQuick.Controls

QtObject {
    id: root

    required property Component component

    property string title: ""
    property PageView configPage: null

    property bool isCurrent: pageStack ? pageStack.currentPageView == root : false
    property PageStack pageStack: null//internal use

    StackView.onRemoved: {
        root.pageStack = null;
    }
}
