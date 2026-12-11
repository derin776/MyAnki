import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import UntitledProject

Rectangle {
    id: root

    width: 600
    height: 600
    color: appSettings.backgroundColor

    // Данные и взаимодействие с List.qml
    property var controller
    property var decksModel
    property var cardsModel

    property int selectedDeckId: -1
    property string selectedDeckName: "Выберите колоду"

    RowLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 10

        // Левая панель: список колод
        Rectangle {
            Layout.preferredWidth: 180
            Layout.fillHeight: true

            color: "#292a2d"
            radius: 8

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 10
                spacing: 8

                Text {
                    text: "Колоды"
                    color: "white"
                    font.pointSize: appSettings.fontSize + 6
                    font.bold: true
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: "#505154"
                }

                ListView {
                    id: decksList

                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    clip: true
                    spacing: 5
                    model: root.decksModel

                    ScrollBar.vertical: ScrollBar {
                        policy: ScrollBar.AsNeeded
                        interactive: true
                    }

                    delegate: DeckDelegate {
                        width: decksList.width

                        deckId: model.deckId
                        deckTitle: model.deckName

                        selectedDeckId: root.selectedDeckId
                        controller: root.controller
                    }
                }

                Text {
                    Layout.fillWidth: true

                    visible: !root.decksModel || root.decksModel.count === 0

                    text: "Колоды отсутствуют"
                    font.pointSize: appSettings.fontSize - 2
                    color: "#aaaaaa"
                    horizontalAlignment: Text.AlignHCenter
                }
            }
        }

        // Правая панель: карточки выбранной колоды
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true

            color: "#292a2d"
            radius: 8

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 10
                spacing: 8

                Text {
                    Layout.fillWidth: true

                    text: root.selectedDeckName
                    color: "white"
                    font.pointSize: appSettings.fontSize + 6
                    font.bold: true

                    elide: Text.ElideRight
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: "#505154"
                }

                ListView {
                    id: cardsList

                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    clip: true
                    spacing: 6
                    model: root.cardsModel

                    ScrollBar.vertical: ScrollBar {
                        policy: ScrollBar.AsNeeded
                        interactive: true
                    }

                    delegate: CardDelegate {
                        width: cardsList.width

                        cardId: model.cardId
                        word: model.word
                        translation: model.translation

                        controller: root.controller
                    }
                }

                Text {
                    Layout.fillWidth: true

                    visible: root.cardsModel && root.cardsModel.count === 0

                    text: "В этой колоде пока нет карточек"
                    color: "#aaaaaa"
                    font.pointSize: appSettings.fontSize - 2
                    horizontalAlignment: Text.AlignHCenter
                }
            }
        }
    }
}
