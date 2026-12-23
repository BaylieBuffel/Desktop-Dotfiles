// Large audio visualizer drawn on the desktop background (inside Wallpaper.qml, so it is
// behind every window). Bars rise from the bottom edge in the wallpaper's accent colour and
// fade towards the top. `values` (0-100 each) come from cava (cava-bg.conf) via shell.qml,
// only while music plays; `active` fades the whole thing in and out.
import QtQuick

Item {
    id: viz

    required property var theme
    property var values: []
    property bool active: false
    property int count: 64
    property real maxHeight: height          // a value of 100 fills the item
    property real gap: 6

    opacity: active ? 0.55 : 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }

    Row {
        id: row
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: parent.height
        spacing: viz.gap

        readonly property real barWidth: Math.max(2, (width - viz.gap * (viz.count - 1)) / viz.count)

        Repeater {
            model: viz.count

            Rectangle {
                required property int index
                anchors.bottom: parent.bottom
                width: row.barWidth
                radius: Math.min(width / 2, 6)
                height: Math.max(4, viz.maxHeight * Math.min(100, viz.values[index] ?? 0) / 100)
                Behavior on height { NumberAnimation { duration: 50 } }
                gradient: Gradient {
                    GradientStop { position: 0; color: Qt.rgba(viz.theme.accent.r, viz.theme.accent.g, viz.theme.accent.b, 0.15) }
                    GradientStop { position: 1; color: viz.theme.accent }
                }
            }
        }
    }
}
