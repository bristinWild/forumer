import QtQuick
import QtQuick.Layouts

// Shown on Home while the network chosen in Settings is not the one in use.
// Basecamp's apps share one Delivery node, which keeps its network until
// Basecamp quits: until then posts come from, and go to, the old network.
//   NetworkNotice { Layout.fillWidth: true; store: home.store }
Rectangle {
    id: notice
    objectName: "networkNotice"

    required property var store

    visible: notice.store.networkPending
    implicitHeight: row.implicitHeight + 28
    radius: Ui.radius.l
    color: Ui.surface
    border.width: 1
    border.color: Ui.sending

    RowLayout {
        id: row
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: 18
        anchors.rightMargin: 14
        spacing: 16
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4
            Text {
                textFormat: Text.PlainText
                Layout.fillWidth: true
                text: "restart basecamp to switch to " + notice.store.networkNext
                wrapMode: Text.WordWrap
                font.family: Ui.sans
                font.pixelSize: Ui.size.reading
                font.weight: Ui.weight.bold
                color: Ui.text
            }
            Text {
                textFormat: Text.PlainText
                Layout.fillWidth: true
                text: "you are still on " + notice.store.network + ", so you don't see posts from "
                      + notice.store.networkNext + ", and people there don't see yours. quit basecamp completely, "
                      + "reopen it, and open forumer before other apps. reopening only forumer is not enough."
                wrapMode: Text.WordWrap
                font.family: Ui.sans
                font.pixelSize: Ui.size.ui
                color: Ui.text2
            }
        }
        // Only for a network Settings offers, not another app's own ("cluster N").
        FButton {
            visible: notice.store.network === "logos.dev" || notice.store.network === "logos.test"
            kind: "outline"
            text: "stay on " + notice.store.network
            tooltip: "Keep the network in use, and undo the choice in Settings"
            onClicked: notice.store.call(notice.store.backend.chooseNetwork(notice.store.network))
        }
    }
}
