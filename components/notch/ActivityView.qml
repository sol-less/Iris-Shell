import QtQuick
import Iris

Item {
    id: root

    property var data: ({})
    property string presentation: "compact"
    property color ink: "white"

    implicitWidth: loader.item ? loader.item.implicitWidth : 0
    implicitHeight: loader.item ? loader.item.implicitHeight : 0

    Component {
        id: systemC

        SystemActivity { data: root.data; presentation: root.presentation; ink: root.ink }
    }

    Loader {
        id: loader
        sourceComponent: root.data.kind === "system" ? systemC : null
    }
}
