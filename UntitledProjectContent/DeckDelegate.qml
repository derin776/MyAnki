
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ItemDelegate {
    id: control

    property int deckId: -1
    property string deckTitle: ""
    property int selectedDeckId: -1
    property var controller

    width: 160
    height: 42
    padding: 0

    background: Rectangle {
        radius: 5
        color: control.deckId === control.selectedDeckId
               ? "#3d638c" : "#35363a"
    }

    contentItem: RowLayout {
        spacing: 3

        Text {
            Layout.fillWidth: true

            text: control.deckTitle
            color: "white"
            font.pointSize: appSettings.fontSize
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
            leftPadding: 10
        }

        Button {
            text: "×"

            implicitWidth: 28
            implicitHeight: 30

            onClicked: {
                if (control.controller)
                    control.controller.requestDeleteDeck(control.deckId)
            }
        }
    }

    onClicked: {
        if (controller)
            controller.selectDeck(deckId, deckTitle)
    }
}
