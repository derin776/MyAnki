import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import UntitledProject

Rectangle {
    id: root

    property var targetWindow

    color: appSettings.backgroundColor

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 24
        spacing: 14

        Text {
            text: "Настройки"
            font.pointSize: appSettings.fontSize + 6
            font.bold: true
            color: "#F1F3F4"
        }

        // Внешний вид
        Text {
            text: "Внешний вид"
            font.pointSize: appSettings.fontSize + 2
            font.bold: true
            color: "#F1F3F4"
        }

        RowLayout {
            Layout.fillWidth: true

            Text {
                text: "Размер шрифта"
                color: "#F1F3F4"
                font.pointSize: appSettings.fontSize
                Layout.fillWidth: true
            }

            SpinBox {
                id: fontSizeInput
                from: 10
                to: 16
                value: appSettings.fontSize
                editable: true
                Layout.preferredWidth: 120
            }
        }

        RowLayout {
            Layout.fillWidth: true

            Text {
                text: "Цвет фона"
                color: "#F1F3F4"
                font.pointSize: appSettings.fontSize
                Layout.fillWidth: true
            }

            TextField {
                id: backgroundColorInput
                text: appSettings.backgroundColor
                placeholderText: "#202124"
                Layout.preferredWidth: 120

                validator: RegularExpressionValidator {
                    regularExpression: /^#[0-9A-Fa-f]{6}$/
                }
            }

            Rectangle {
                width: 28
                height: 28
                color: appSettings.backgroundColor
                border.color: "#888888"
                radius: 4
            }
        }

        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: "#555555"
        }

        // Обучение
        Text {
            text: "Обучение"
            font.pointSize: appSettings.fontSize + 2
            font.bold: true
            color: "#F1F3F4"
        }

        RowLayout {
            Layout.fillWidth: true

            Text {
                text: "Новых слов в день"
                color: "#F1F3F4"
                font.pointSize: appSettings.fontSize
                Layout.fillWidth: true
            }

            SpinBox {
                id: newCardsInput
                from: 0
                to: 500
                value: appSettings.newCardsPerDay
                editable: true
                Layout.preferredWidth: 120
            }
        }

        RowLayout {
            Layout.fillWidth: true

            Text {
                text: "Повторений в день"
                color: "#F1F3F4"
                font.pointSize: appSettings.fontSize
                Layout.fillWidth: true
            }

            SpinBox {
                id: maxReviewsInput
                from: 0
                to: 1000
                value: appSettings.maxReviewsPerDay
                editable: true
                Layout.preferredWidth: 120
            }
        }

        Text {
            text: "Значение 0 отключает соответствующий тип карточек."
            color: "#AAAAAA"
            font.pointSize: appSettings.fontSize - 2
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }

        Item {
            Layout.fillHeight: true
        }

        Button {
            id: buttonDefault
            text: "Размер окна по умолчанию"
            Layout.fillWidth: true
            Layout.preferredHeight: 36
        }
    }

    // Сохранение размера шрифта
    Connections {
        target: fontSizeInput

        function onValueModified() {
            appSettings.fontSize = fontSizeInput.value
        }
    }

    // Сохранение цвета фона
    Connections {
        target: backgroundColorInput

        function onEditingFinished() {
            if (backgroundColorInput.acceptableInput) {
                appSettings.backgroundColor = backgroundColorInput.text
            } else {
                backgroundColorInput.text = appSettings.backgroundColor
            }
        }
    }

    // Сохранение количества новых карточек
    Connections {
        target: newCardsInput

        function onValueModified() {
            appSettings.newCardsPerDay = newCardsInput.value
        }
    }

    // Сохранение максимального количества повторений
    Connections {
        target: maxReviewsInput

        function onValueModified() {
            appSettings.maxReviewsPerDay = maxReviewsInput.value
        }
    }

    // Возврат стандартного размера окна
    Connections {
        target: buttonDefault

        function onClicked() {
            root.targetWindow.width = Constants.width_def
            root.targetWindow.height = Constants.height_def
        }
    }

    // Обновление поля цвета при изменении настройки
    Connections {
        target: appSettings

        function onBackgroundColorChanged() {
            backgroundColorInput.text = appSettings.backgroundColor
        }
    }
}
