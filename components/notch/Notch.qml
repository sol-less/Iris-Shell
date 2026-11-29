import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Iris
import "../overlay"

PanelWindow {
    id: win

    property bool pillHidden: false
    readonly property rect pillRect: Qt.rect(island.x + (screen ? (screen.width - width) / 2 : 0), island.y, island.width, island.height)
    readonly property real pillRadius: island.radius
    readonly property int bubbleCount: ActivityManager.bubbleIds.length

    signal deckRequested()

    anchors { top: true; left: true; right: true }
    implicitHeight: 230
    exclusiveZone: 48
    color: "transparent"
    WlrLayershell.namespace: "iris-notch"
    mask: Region { item: hit }

    Binding { target: ActivityManager; property: "hovered"; value: island.hovering || bubbles.hovering }

    ActivitySources {}
    OverlaySources {}
    IdleInhibitor { window: win; enabled: Hud.caffeine }

    IpcHandler {
        target: "notch"
        function dnd(): void { Hud.toggleDnd() }
    }

    Item {
        id: hit
        x: island.x - 6
        y: 0
        width: (win.bubbleCount > 0 ? island.width + 8 + win.bubbleCount * 42 : island.width) + 12
        height: island.y + island.height + 6
    }

    Item {
        id: stage
        anchors.fill: parent
        opacity: win.pillHidden ? 0 : 1
        visible: opacity > 0.01
        Behavior on opacity { enabled: !win.pillHidden; NumberAnimation { duration: 200 } }

        Island {
            id: island
            x: (win.width - width) / 2
            y: 8
            onDeckRequested: win.deckRequested()
        }

        Bubbles {
            id: bubbles
            anchors.fill: parent
            island: island
        }
    }
}
