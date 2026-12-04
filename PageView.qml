import QtQml
import QtQuick
import QtQuick.Controls

QtObject {
    id: root

    required property Component component

    property string title: ""
    property PageView configPage: null

    property PageStack pageStack: null//internal use

}
