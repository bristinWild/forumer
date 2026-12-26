import QtQuick
import QtQuick.Layouts
import "markdown.js" as Md

// A web link in a post was clicked: its full address, and a button to copy it.
//
// Basecamp doesn't let an app open web pages (Qt.openUrlExternally does
// nothing), and asks apps to offer copying until it has its own way to ask the
// user: https://github.com/logos-co/logos-basecamp/issues/314. The post chose
// the link's words, so this is also where the reader sees where it really goes.
Sheet {
    id: sheet

    property string url: ""
    property bool copied: false

    function show(link) {
        const checked = Md.webUrl(link);
        if (checked.length === 0) return;
        sheet.url = checked;
        sheet.copied = false;
        sheet.open();
    }

    function copyLink() {
        clipboard.text = sheet.url;
        clipboard.selectAll();
        clipboard.copy();
        clipboard.text = "";
        sheet.copied = true;
        copiedTimer.restart();
    }

    title: "web link"
    panelWidth: 560

    Text {
        textFormat: Text.PlainText
        Layout.fillWidth: true
        text: "Forumer can't open web pages from inside Basecamp. Check the address, then copy it "
              + "into your browser. The site you visit will see your IP address."
        wrapMode: Text.WordWrap
        font.family: Ui.sans
        font.pixelSize: Ui.size.small
        color: Ui.text2
    }
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: address.implicitHeight + 24
        radius: Ui.radius.m
        color: Ui.field
        border.width: 1
        border.color: Ui.borderStrong
        TextEdit {
            id: address
            objectName: "linkAddress"
            textFormat: TextEdit.PlainText
            anchors.fill: parent
            anchors.margins: 12
            text: sheet.url
            readOnly: true
            selectByMouse: true
            wrapMode: TextEdit.WrapAnywhere
            font.family: Ui.mono
            font.pixelSize: Ui.size.caption
            color: Ui.text
            selectionColor: Ui.borderStrong
            selectedTextColor: Ui.text
        }
    }

    actions: [
        FButton {
            text: "close"
            onClicked: sheet.close()
        },
        FButton {
            kind: "primary"
            icon: sheet.copied ? "check" : "link"
            text: sheet.copied ? "copied" : "copy link"
            onClicked: sheet.copyLink()
        }
    ]

    Timer { id: copiedTimer; interval: 1500; onTriggered: sheet.copied = false }
    // Off-screen helper for copying (QML has no clipboard API of its own).
    TextEdit { id: clipboard; visible: false; textFormat: TextEdit.PlainText }
}
