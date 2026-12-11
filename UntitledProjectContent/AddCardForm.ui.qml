import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: root

    width: 600
    height: 650

    property var decksModel
    property string errorText: ""

    // Компоненты, которыми будет управлять AddCard.qml
    property alias deckSelector: deckSelector
    property alias createDeckButton: createDeckButton

    property alias wordField: wordField
    property alias translationField: translationField
    property alias transcriptionField: transcriptionField

    property alias imagePathField: imagePathField
    property alias chooseImageButton: chooseImageButton

    property alias saveButton: saveButton
    property alias cancelButton: cancelButton

    Rectangle {
        anchors.fill: parent
        color: appSettings.backgroundColor
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 24
        spacing: 12

        Text {
            text: "Добавление карточки"
            color: "white"
            font.pointSize: appSettings.fontSize + 10
            font.bold: true
        }

        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: "#505154"
        }

        // Выбор колоды
        Text {
            text: "Колода"
            color: "#dddddd"
            font.pointSize: appSettings.fontSize
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            ComboBox {
                id: deckSelector

                Layout.fillWidth: true

                model: root.decksModel
                textRole: "deckName"
                valueRole: "deckId"

                //currentIndex: 0
                contentItem: Text {
                    leftPadding: 10
                    rightPadding: 30
                    text: deckSelector.displayText
                    color: "white"
                    verticalAlignment: Text.AlignVCenter
                    elide: Text.ElideRight
                }

                indicator: Text {
                    text: "▼"
                    color: "white"
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    font.pixelSize: 10
                }

                background: Rectangle {
                    color: "#35363a"
                    radius: 6
                    border.color: "#505154"
                }
            }

            Button {
                id: createDeckButton

                text: "+ Новая колода"

                background: Rectangle {
                    color: "#3a526c"
                    radius: 6
                }

                contentItem: Text {
                    text: createDeckButton.text
                    color: "white"
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: "#505154"
        }

        // Слово
        Text {
            text: "Слово"
            color: "#dddddd"
            font.pointSize: appSettings.fontSize
        }

        TextField {
            id: wordField

            Layout.fillWidth: true
            placeholderText: "Введите слово"
            color: "white"

            background: Rectangle {
                color: "#35363a"
                radius: 6
                border.color: "#505154"
            }
        }

        // Перевод
        Text {
            text: "Перевод"
            color: "#dddddd"
            font.pointSize: appSettings.fontSize
        }

        TextField {
            id: translationField

            Layout.fillWidth: true
            placeholderText: "Введите перевод"
            color: "white"

            background: Rectangle {
                color: "#35363a"
                radius: 6
                border.color: "#505154"
            }
        }

        // Транскрипция
        Text {
            text: "Транскрипция"
            color: "#dddddd"
            font.pointSize: appSettings.fontSize
        }

        TextField {
            id: transcriptionField

            Layout.fillWidth: true
            placeholderText: "Например, /ˈwɔː.tə/"
            color: "white"

            background: Rectangle {
                color: "#35363a"
                radius: 6
                border.color: "#505154"
            }
        }

        // Картинка
        Text {
            text: "Картинка"
            color: "#dddddd"
            font.pointSize: appSettings.fontSize
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            TextField {
                id: imagePathField

                Layout.fillWidth: true
                readOnly: true
                placeholderText: "Файл не выбран"
                color: "white"

                background: Rectangle {
                    color: "#35363a"
                    radius: 6
                    border.color: "#505154"
                }
            }

            Button {
                id: chooseImageButton

                text: "Обзор..."

                background: Rectangle {
                    color: "#3a526c"
                    radius: 6
                }

                contentItem: Text {
                    text: chooseImageButton.text
                    color: "white"
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }
        }

        Item {
            Layout.fillHeight: true
        }

        // Сообщение об ошибке
        Text {
            Layout.fillWidth: true

            text: root.errorText
            visible: root.errorText.length > 0

            color: "#ff7777"
            wrapMode: Text.WordWrap
            font.pointSize: appSettings.fontSize + 2
        }

        // Нижние кнопки
        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Item {
                Layout.fillWidth: true
            }

            Button {
                id: cancelButton

                text: "Отмена"

                background: Rectangle {
                    color: "#505154"
                    radius: 6
                }

                contentItem: Text {
                    text: cancelButton.text
                    color: "white"
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }

            Button {
                id: saveButton

                text: "Добавить карточку"

                background: Rectangle {
                    color: "#3d638c"
                    radius: 6
                }

                contentItem: Text {
                    text: saveButton.text
                    color: "white"
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }
        }
    }
}
