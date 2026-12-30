import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui as Ui
import "." as Local
import "Protocol.js" as Protocol

Ui.BarWidget {
    id: root
    moduleName: "danxspace.vitals"
    implicitWidth: button.implicitWidth
    implicitHeight: button.implicitHeight
    property bool popupOpen: false
    readonly property var metrics: Protocol.metrics(setting("metrics", null))
    readonly property bool icons: setting("icons", true) === true
    readonly property bool graphs: setting("graphs", false) === true
    readonly property var reading: Local.Feed.sample
    readonly property color normal: bar ? bar.barForeground : Commons.Color.foreground
    readonly property color status: Local.Feed.level === 2 ? Commons.Color.urgent
        : Local.Feed.level === 1 ? Commons.Color.warning : normal
    readonly property bool showDetails: popupOpen && !underFullscreen
    property bool attached: false
    property bool watching: false

    function sync() {
        if (!attached || watching === showDetails) return
        watching = showDetails
        Local.Feed.panels += watching ? 1 : -1
    }
    function close() { popupOpen = false }
    function toggle() { popupOpen = !popupOpen }
    function activate(mouseButton) {
        if (mouseButton === Qt.LeftButton) toggle()
        else {
            close()
            if (mouseButton === Qt.MiddleButton) Local.Feed.toggleCompact()
            if (mouseButton === Qt.RightButton) Local.Feed.launch()
        }
    }
    onShowDetailsChanged: sync()
    onPopupOpenChanged: {
        if (cardLoader.item) cardLoader.item.open = popupOpen
        else if (popupOpen) cardLoader.setSource(Qt.resolvedUrl("VitalsCard.qml"), {anchorItem: root, bar: root.bar, owner: root})
    }
    onUnderFullscreenChanged: if (underFullscreen) close()
    Component.onCompleted: {
        attached = true
        Local.Feed.clients++
        sync()
    }
    Component.onDestruction: {
        if (watching) Local.Feed.panels--
        if (attached) Local.Feed.clients--
    }
    Loader {
        id: catalog
        active: !root.icons || button.tooltipHovered || Local.Feed.offline
        sourceComponent: Translations { directory: Qt.resolvedUrl("i18n") }
    }
    ShellIpc {
        target: "danxspace.vitals"
        function toggle(): void { root.toggle() }
        function close(): void { root.close() }
        function compact(): void { Local.Feed.toggleCompact() }
        function launch(): void { Local.Feed.launch() }
        function retry(): void { Local.Feed.start() }
    }
    Ui.WidgetButton {
        id: button
        anchors.fill: parent
        bar: root.bar
        labelVisible: false
        hasVisualContent: true
        fixedWidth: root.vertical ? root.barSize : marks.implicitWidth + Style.space(16)
        fixedHeight: root.vertical ? marks.implicitHeight + Style.space(10) : root.barSize
        tooltipText: catalog.item ? Protocol.plain(catalog.item.t(Local.Feed.offline ? Local.Feed.statusKey : "tooltip")) : ""
        onPressed: mouseButton => root.activate(mouseButton)
        Grid {
            id: marks
            anchors.centerIn: parent
            columns: root.vertical ? 1 : Math.max(1, root.metrics.length)
            spacing: Style.space(12)
            component Mark: Row {
                required property int position
                visible: position === 0 || (!!root.reading && position < root.metrics.length)
                readonly property string modelData: root.reading ? (root.metrics[position] || "") : "status"
                readonly property int slot: ["cpu", "memory", "gpu", "temp"].indexOf(modelData)
                readonly property var value: slot < 0 || !root.reading ? null : root.reading.values[slot]
                spacing: Style.space(4)
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    textFormat: Text.PlainText
                    font.family: button.fontFamily
                    font.pixelSize: root.vertical ? Style.font.body - 2 : Style.font.body
                    color: Local.Feed.offline ? Commons.Color.warning : root.status
                    horizontalAlignment: Text.AlignHCenter
                    text: {
                        if (parent.slot < 0) return Local.Feed.offline ? "Vitals !" : "Vitals"
                        const glyph = ["", "", "󰢮", ""][parent.slot]
                        const label = root.icons || !catalog.item ? glyph : catalog.item.t(parent.slot === 3 ? "shortTemp" : parent.modelData)
                        const suffix = parent.slot === 3 ? "°" : "%"
                        const prefix = parent.slot === 2 && root.reading && root.reading.estimated ? "≈" : ""
                        return label + (root.vertical ? "\n" : " ") + (parent.value === null ? "—"
                            : prefix + Commons.I18n.formatNumber(parent.value) + (root.vertical ? "" : suffix))
                    }
                }
                Loader {
                    active: root.graphs && parent.slot >= 0 && parent.slot < 3 && !root.vertical
                    anchors.verticalCenter: parent.verticalCenter
                    sourceComponent: Local.Spark {
                        width: Style.space(46)
                        height: Style.space(14)
                        points: Local.Feed.history
                        ink: root.status
                        series: parent.parent.slot
                    }
                }
            }
            Mark { position: 0 }
            Mark { position: 1 }
            Mark { position: 2 }
            Mark { position: 3 }
        }
    }
    Loader {
        id: cardLoader
        onLoaded: item.open = root.popupOpen
    }
    Connections {
        target: cardLoader.item
        function onRetired() { if (!root.popupOpen) cardLoader.source = "" }
    }
}
