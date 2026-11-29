import QtQuick
import Quickshell.Hyprland
import Quickshell.Widgets
import Iris
import "pages"

ClippingRectangle {
    id: root

    signal deckRequested()

    readonly property var activity: ActivityManager.attached
    readonly property bool hasActivity: ActivityManager.attachedId !== ""
    readonly property bool expanded: hasActivity && ActivityManager.expandedId !== ""
    readonly property bool hovering: hover.hovered
    property bool launcherOpen: false
    property bool flash: false

    readonly property string mode: expanded ? "expanded"
                                 : launcherOpen ? "launcher"
                                 : hasActivity ? "compact"
                                 : (hovering || flash) ? "hover" : "idle"
    readonly property bool themed: mode === "expanded" || mode === "launcher"

    property real themeP: themed ? 1 : 0
    Behavior on themeP { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }

    readonly property color ink: mix(Qt.color("white"), Theme.onSurface, themeP)

    readonly property real wantW: mode === "expanded" ? expandedView.implicitWidth + 44
                                : mode === "launcher" ? launcherView.implicitWidth + 32
                                : mode === "compact" ? compactView.implicitWidth + 28
                                : idleView.implicitWidth + 28
    readonly property real wantH: mode === "expanded" ? Math.max(56, expandedView.implicitHeight + 28)
                                : mode === "launcher" ? launcherView.implicitHeight + 16
                                : mode === "idle" ? 30 : 36

    function mix(a, b, k) {
        return Qt.rgba(a.r + (b.r - a.r) * k, a.g + (b.g - a.g) * k, a.b + (b.b - a.b) * k, 1)
    }

    function doClick() {
        if (mode === "idle" || mode === "hover") launcherOpen = true
        else if (mode === "launcher") launcherOpen = false
        else ActivityManager.activate(activity.id)
    }

    function doHold() {
        if (mode === "idle" || mode === "hover") deckRequested()
        else if (mode === "compact") ActivityManager.expand(activity.id)
        else if (mode === "expanded") ActivityManager.collapse()
        else if (mode === "launcher") launcherOpen = false
    }

    width: Math.max(72, wantW)
    height: wantH
    radius: themed ? Math.min(28, height / 2) : height / 2
    color: mix(Qt.color("black"), Theme.surfaceContainerHigh, themeP)

    Behavior on width { Spring {} }
    Behavior on height { Spring {} }
    Behavior on radius { Spring {} }

    HoverHandler { id: hover }

    readonly property bool leaveable: !hovering && (expanded || launcherOpen)
    onLeaveableChanged: leaveable ? leaveTimer.restart() : leaveTimer.stop()
    Timer {
        id: leaveTimer
        interval: 700
        onTriggered: {
            if (root.expanded) ActivityManager.collapse()
            root.launcherOpen = false
        }
    }

    Timer { id: flashTimer; interval: 1500; onTriggered: root.flash = false }
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "workspace" || event.name === "workspacev2") {
                root.flash = true
                flashTimer.restart()
            }
        }
    }

    MouseArea {
        id: touch
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        property bool held: false

        onPressed: (m) => {
            held = false
            if (m.button === Qt.LeftButton) holdTimer.restart()
        }
        onReleased: (m) => {
            holdTimer.stop()
            if (m.button === Qt.MiddleButton) Hud.toggleDnd()
            else if (!held) root.doClick()
        }
        onCanceled: holdTimer.stop()

        Timer {
            id: holdTimer
            interval: ActivityManager.holdMs
            onTriggered: {
                touch.held = true
                root.doHold()
            }
        }
    }

    IdleView {
        id: idleView
        anchors.centerIn: parent
        hovered: root.mode === "hover"
        ink: root.ink
        opacity: root.mode === "idle" || root.mode === "hover" ? 1 : 0
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: 160 } }
    }

    ActivityView {
        id: compactView
        anchors.centerIn: parent
        data: root.activity
        presentation: "compact"
        ink: root.ink
        opacity: root.mode === "compact" ? 1 : 0
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: 160 } }
    }

    ActivityView {
        id: expandedView
        anchors.centerIn: parent
        data: root.activity
        presentation: "expanded"
        ink: root.ink
        opacity: root.mode === "expanded" ? 1 : 0
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: 200 } }
    }

    Launcher {
        id: launcherView
        anchors.centerIn: parent
        iconSize: 22
        maxStripWidth: 420
        opacity: root.mode === "launcher" ? 1 : 0
        visible: opacity > 0.01
        onLaunched: root.launcherOpen = false
        Behavior on opacity { NumberAnimation { duration: 200 } }
    }
}
