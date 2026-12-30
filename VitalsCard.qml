import QtQuick
import qs.Commons
import qs.Ui as Ui
import "." as Local

Ui.PopupCard {
    id: popup
    signal retired()
    contentWidth: fittedContentWidth(Style.space(366))
    contentHeight: fittedContentHeight(panel.implicitHeight)
    onVisibleChanged: if (!visible && !open) retired()
    Flickable {
        anchors.fill: parent
        contentWidth: width
        contentHeight: panel.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Local.VitalsPanel {
            id: panel
            width: parent.width
            onDismiss: popup.close()
        }
    }
}
