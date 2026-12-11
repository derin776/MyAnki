
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ItemDelegate {
    id: control

    property int cardId: -1
    property string word: ""
    property string translation: ""
    property var controller

    width: 200
    height: 62

    background: Rectangle {
        radius: 5
        color: "#35363a"
    }

    contentItem: RowLayout {
        spacing: 5

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4

            Text {
                Layout.fillWidth: true

                text: control.word
                color: "white"
                font.pointSize: appSettings.fontSize + 1
                font.bold: true
                elide: Text.ElideRight
            }

            Text {
                Layout.fillWidth: true

                text: control.translation
                color: "#bdbdbd"
                font.pointSize: appSettings.fontSize - 1
                elide: Text.ElideRight
            }
        }

        Button {
            text: "×"

            implicitWidth: 30
            implicitHeight: 30

            onClicked: {
                if (control.controller)
                    control.controller.requestDeleteCard(control.cardId)
            }
        }
    }

    onClicked: {
        if (controller)
            controller.openCardEditor(cardId)
    }
}
