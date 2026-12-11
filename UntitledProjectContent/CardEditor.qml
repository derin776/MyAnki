
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs

Dialog {
    id: root

    title: "Редактирование карточки"
    modal: true
    width: 460

    property int cardId: -1

    function openCard(id) {
        let card = backend.getCard(id)

        if (!card || card.id === undefined)
            return

        cardId = Number(card.id)

        wordField.text = card.word || ""
        translationField.text = card.translation || ""
        transcriptionField.text = card.transcription || ""
        imagePathField.text = card.image_path || ""

        open()
    }

    contentItem: ColumnLayout {
        spacing: 10

        Label {
            text: "Слово"
            font.pointSize: appSettings.fontSize
        }

        TextField {
            id: wordField
            Layout.fillWidth: true
            placeholderText: "Введите слово"
        }

        Label {
            text: "Перевод"
            font.pointSize: appSettings.fontSize
        }

        TextField {
            id: translationField
            Layout.fillWidth: true
            placeholderText: "Введите перевод"
        }

        Label {
            text: "Транскрипция"
            font.pointSize: appSettings.fontSize
        }

        TextField {
            id: transcriptionField
            Layout.fillWidth: true
            placeholderText: "Необязательно"
        }

        Label {
            text: "Путь к изображению"
            font.pointSize: appSettings.fontSize
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 5

            TextField {
                id: imagePathField
                Layout.fillWidth: true
                placeholderText: "Путь к файлу"
            }

            Button {
                text: "Обзор"
                font.pointSize: appSettings.fontSize

                onClicked: imagePicker.open()
            }
        }

        RowLayout {
            Layout.fillWidth: true

            Button {
                text: "Очистить изображение"
                font.pointSize: appSettings.fontSize

                onClicked: imagePathField.text = ""
            }

            Item {
                Layout.fillWidth: true
            }

            Button {
                text: "Отмена"
                font.pointSize: appSettings.fontSize
                onClicked: root.close()
            }

            Button {
                text: "Сохранить"
                font.pointSize: appSettings.fontSize

                onClicked: {
                    let success = backend.updateCard(
                        root.cardId,
                        wordField.text,
                        translationField.text,
                        transcriptionField.text,
                        imagePathField.text
                    )

                    if (success)
                        root.close()
                }
            }
        }
    }

    FileDialog {
        id: imagePicker

        title: "Выберите изображение"
        nameFilters: [
            "Изображения (*.png *.jpg *.jpeg *.webp *.bmp)"
        ]

        onAccepted: {
            imagePathField.text = selectedFile.toString()
        }
    }
}
