import QtQuick
import qs.Commons

// Timestamp spacing preserves the time axis when a panel changes cadence.
Item {
    id: plot
    required property int series
    required property color ink
    required property var points
    implicitWidth: Style.space(80)
    implicitHeight: Style.space(23)
    clip: true
    // Grow once as points arrive. Reuse the same bars across rolling windows.
    property int allocated: 0
    function grow() {
        while (allocated < points.length) {
            column.createObject(plot, {index: allocated})
            allocated++
        }
    }
    Component.onCompleted: grow()
    onPointsChanged: if (column) grow()
    Component {
        id: column
        Rectangle {
            required property int index
            readonly property var point: plot.points[index]
            readonly property var value: point ? point.values[plot.series] : null
            readonly property real age: point ? plot.points[plot.points.length - 1].at - point.at : 0
            visible: !!point && value !== null
            x: plot.width - width - age * (plot.width - width) / 60000
            width: Math.max(1, plot.width / 43)
            anchors.bottom: parent.bottom
            height: Math.max(1, plot.height * (value || 0) / 100)
            radius: width / 3
            color: plot.ink
            opacity: 1 - 0.58 * age / 60000
        }
    }
}
