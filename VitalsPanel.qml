import QtQuick
import qs.Commons
import qs.Commons as Commons
import "." as Local
import "Protocol.js" as Protocol

Column {
    id: panel
    signal dismiss()
    spacing: Style.space(9)
    readonly property var sample: Local.Feed.sample
    readonly property color ink: Commons.Color.popups.text
    readonly property color accent: Commons.Color.accent
    Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

    function number(index, unit, scale = 1, decimals = 0) {
        const n = sample ? sample.values[index] : null
        return n === null ? "—" : Commons.I18n.formatNumber(n / scale, decimals) + unit
    }
    function bytes(n) {
        if (n === null) return "—"
        let i = 0
        while (n >= 1024 && i < 4) { n /= 1024; i++ }
        return Commons.I18n.formatNumber(n, i && n < 10 ? 1 : 0) + " " + ["B", "KiB", "MiB", "GiB", "TiB"][i]
    }
    function rate(i) {
        const n = sample ? sample.values[i] : null
        return n === null ? "—" : bytes(n) + "/s"
    }
    component Label: Text {
        font.family: Style.font.family
        font.pixelSize: Style.font.body
        color: panel.ink
        textFormat: Text.PlainText
        elide: Text.ElideRight
    }
    component Rule: Rectangle {
        width: parent.width
        height: 1
        color: panel.ink
        opacity: 0.16
    }
    component Pair: Item {
        property string label
        property string value
        width: parent.width
        implicitHeight: Math.max(key.implicitHeight, right.implicitHeight)
        Label {
            id: key
            width: Math.min(implicitWidth, Math.max(parent.width * 0.46, parent.width - right.implicitWidth - Style.space(10)))
            text: parent.label
            opacity: 0.76
        }
        Label {
            id: right
            anchors.right: parent.right
            width: Math.max(1,parent.width - key.width - Style.space(6))
            horizontalAlignment: Text.AlignRight
            text: parent.value
        }
    }
    Item {
        width: parent.width
        height: Math.max(title.implicitHeight, action.implicitHeight)
        Label {
            id: title
            anchors.verticalCenter: parent.verticalCenter
            text: strings.t("title")
            font.pixelSize: Style.font.title
        }
        Label {
            id: action
            anchors.right: parent.right
            text: Protocol.plain(strings.t(Local.Feed.offline ? "retry" : "open"))
            color: panel.accent
            padding: Style.space(4)
            font.underline: hover.hovered
            HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
            Accessible.role: Accessible.Button
            Accessible.name: text
            Accessible.onPressAction: activate()
            TapHandler { onTapped: action.activate() }
            function activate() {
                if (Local.Feed.offline) Local.Feed.start()
                else { panel.dismiss(); Local.Feed.launch() }
            }
        }
    }
    Label {
        visible: !panel.sample
        width: parent.width
        wrapMode: Text.Wrap
        text: strings.t(Local.Feed.offline ? Local.Feed.statusKey : "waiting")
    }
    Column {
        visible: !!panel.sample
        width: parent.width
        spacing: panel.spacing
        component WarningLine: Label {
            required property int index
            readonly property int level: panel.sample ? panel.sample.alerts[index] : 0
            visible: level > 0
            color: level === 2 ? Commons.Color.urgent : Commons.Color.warning
            text: visible ? "●  " + strings.t("warning" + index) : ""
        }
        WarningLine { index: 0 }
        WarningLine { index: 1 }
        WarningLine { index: 2 }
        WarningLine { index: 3 }
        WarningLine { index: 4 }
        Rule {}
        component Meter: Item {
            id: meter
            required property string modelData
            required property int index
            width: parent.width
            height: Style.space(28)
            Label {
                id: key
                width: parent.width * 0.29
                anchors.verticalCenter: parent.verticalCenter
                text: strings.t(meter.index === 2 && panel.sample && panel.sample.estimated ? "awake" : meter.modelData)
            }
            Local.Spark {
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: key.right
                width: parent.width * 0.48
                ink: panel.accent
                series: meter.index
                points: Local.Feed.history
            }
            Label {
                anchors.verticalCenter: parent.verticalCenter
                anchors.right: parent.right
                font.pixelSize: Style.font.subtitle
                text: panel.number(meter.index, "%")
            }
        }
        Meter { index: 0; modelData: "cpu" }
        Meter { index: 1; modelData: "memory" }
        Meter { index: 2; modelData: "gpu" }
        Rule {}
        Pair { label: strings.t("network"); value: panel.rate(5) + "   " + panel.rate(6) }
        Pair { label: strings.t("disk"); value: panel.rate(7) + "   " + panel.rate(8) }
        Pair { label: strings.t("temp"); value: panel.number(3, " °C") }
        Pair { label: strings.t("gpuTemp"); value: panel.number(4, " °C") }
        Pair { label: strings.t("power"); value: panel.number(9, " W", 1000, 1) }
        Pair { label: strings.t("gpuPower"); value: panel.number(10, " W", 1000, 1) }
        Rule {}
        Pair { label: strings.t("top"); value: strings.t("rss") }
        // Reserve five lines so that the first process scan never moves
        // the popup or the pointer target under the user.
        component Leader: Pair {
            required property int index
            readonly property var row: Local.Feed.top && Local.Feed.top[index]
            label: row ? row[0] : index === 0 ? strings.t(Local.Feed.top ? "empty" : "waiting") : " "
            value: row ? panel.bytes(row[2] * 1024) : " "
        }
        Leader { index: 0 }
        Leader { index: 1 }
        Leader { index: 2 }
        Leader { index: 3 }
        Leader { index: 4 }
    }
}
