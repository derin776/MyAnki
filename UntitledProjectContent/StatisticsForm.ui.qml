import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: root

    property int totalDecks: 0
    property int totalCards: 0
    property int studiedCards: 0
    property int newCards: 0
    property int totalReviews: 0
    property int reviewsToday: 0
    property int dueCards: 0
    property int activeDays: 0
    property real averageReviewsPerDay: 0

    property var dailyModel: []
    property var deckModel: []
    property var cardModel: []
    property int currentPeriod: 30
    property alias searchText: cardSearch.text

    signal periodSelected(int days)
    signal searchRequested(string searchText)
    signal refreshRequested

    Rectangle {
        anchors.fill: parent
        color: appSettings.backgroundColor
    }

    ScrollView {
        id: pageScroll
        anchors.fill: parent
        clip: true
        contentWidth: availableWidth
        ScrollBar.vertical: ScrollBar {
            policy: ScrollBar.AsNeeded
        }

        ColumnLayout {
            width: pageScroll.availableWidth
            spacing: 12

            Item {
                Layout.preferredHeight: 8
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 24
                Layout.rightMargin: 24
                spacing: 10

                Text {
                    text: qsTr("Статистика")
                    color: "white"
                    font.pointSize: appSettings.fontSize + 10
                    font.bold: true
                    Layout.fillWidth: true
                }

                Button {
                    id: refreshButton
                    text: qsTr("Обновить")
                    Connections {
                        target: refreshButton
                        onClicked: root.refreshRequested()
                    }

                    background: Rectangle {
                        color: "#3a526c"
                        radius: 6
                    }
                    contentItem: Text {
                        text: refreshButton.text
                        color: "white"
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        font.pointSize: appSettings.fontSize
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.leftMargin: 24
                Layout.rightMargin: 24
                height: 1
                color: "#505154"
            }

            Text {
                Layout.leftMargin: 24
                Layout.rightMargin: 24
                text: qsTr("Общая информация")
                color: "#dddddd"
                font.pointSize: appSettings.fontSize + 3
                font.bold: true
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 24
                Layout.rightMargin: 24
                spacing: 5

                Text {
                    text: qsTr("Колоды: %1").arg(root.totalDecks)
                    color: "white"
                    font.pointSize: appSettings.fontSize
                }
                Text {
                    text: qsTr("Карточки: %1 всего, %2 изучено, %3 новых").arg(
                              root.totalCards).arg(root.studiedCards).arg(
                              root.newCards)
                    color: "white"
                    font.pointSize: appSettings.fontSize
                    wrapMode: Text.WordWrap
                }
                Text {
                    text: qsTr("Повторения: %1 всего, %2 сегодня").arg(
                              root.totalReviews).arg(root.reviewsToday)
                    color: "white"
                    font.pointSize: appSettings.fontSize
                    wrapMode: Text.WordWrap
                }
                Text {
                    text: qsTr("Карточек к повторению: %1").arg(root.dueCards)
                    color: "white"
                    font.pointSize: appSettings.fontSize
                }
                Text {
                    text: qsTr("Дней с активностью: %1 · в среднем повторений за активный день: %2").arg(
                              root.activeDays).arg(root.averageReviewsPerDay)
                    color: "#bbbbbb"
                    font.pointSize: appSettings.fontSize - 1
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.leftMargin: 24
                Layout.rightMargin: 24
                height: 1
                color: "#505154"
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 24
                Layout.rightMargin: 24
                spacing: 10

                Text {
                    text: qsTr("Активность по дням")
                    color: "#dddddd"
                    font.pointSize: appSettings.fontSize + 3
                    font.bold: true
                    Layout.fillWidth: true
                }

                ComboBox {
                    id: periodBox
                    Layout.preferredWidth: 115
                    model: [qsTr("7 дней"), qsTr("30 дней"), qsTr("90 дней")]
                    currentIndex: root.currentPeriod === 7 ? 0 : (root.currentPeriod === 90 ? 2 : 1)
                    Connections {
                        target: periodBox
                        onActivated: root.periodSelected(
                                         index === 0 ? 7 : (index === 1 ? 30 : 90))
                    }

                    contentItem: Text {
                        leftPadding: 8
                        rightPadding: 24
                        text: periodBox.displayText
                        color: "white"
                        verticalAlignment: Text.AlignVCenter
                        font.pointSize: appSettings.fontSize
                        elide: Text.ElideRight
                    }
                    indicator: Text {
                        text: "▼"
                        color: "white"
                        anchors.right: parent.right
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        font.pixelSize: 9
                    }
                    background: Rectangle {
                        color: "#35363a"
                        radius: 6
                        border.color: "#505154"
                    }
                }
            }

            Text {
                Layout.leftMargin: 24
                Layout.rightMargin: 24
                text: qsTr("Количество повторений за выбранный период")
                color: "#bbbbbb"
                font.pointSize: appSettings.fontSize - 1
            }

            ListView {
                id: dailyList
                Layout.fillWidth: true
                Layout.leftMargin: 24
                Layout.rightMargin: 24
                Layout.preferredHeight: Math.min(210, Math.max(42,
                                                               contentHeight))
                clip: true
                spacing: 3
                model: root.dailyModel
                ScrollBar.vertical: ScrollBar {
                    policy: ScrollBar.AsNeeded
                }

                delegate: RowLayout {
                    required property var modelData
                    width: dailyList.width
                    height: 23
                    spacing: 12

                    Text {
                        text: modelData.label
                        color: "#dddddd"
                        font.pointSize: appSettings.fontSize - 1
                        Layout.preferredWidth: 55
                    }
                    Text {
                        text: qsTr("%1 повторений").arg(modelData.reviews)
                        color: "white"
                        font.pointSize: appSettings.fontSize - 1
                        Layout.fillWidth: true
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.leftMargin: 24
                Layout.rightMargin: 24
                height: 1
                color: "#505154"
            }

            Text {
                Layout.leftMargin: 24
                Layout.rightMargin: 24
                text: qsTr("Прогресс по колодам")
                color: "#dddddd"
                font.pointSize: appSettings.fontSize + 3
                font.bold: true
            }

            Text {
                Layout.leftMargin: 24
                Layout.rightMargin: 24
                text: qsTr("Изученной считается карточка, у которой есть хотя бы одно повторение.")
                color: "#bbbbbb"
                font.pointSize: appSettings.fontSize - 1
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }

            ListView {
                id: deckList
                Layout.fillWidth: true
                Layout.leftMargin: 24
                Layout.rightMargin: 24
                Layout.preferredHeight: Math.min(160, Math.max(35,
                                                               contentHeight))
                clip: true
                spacing: 5
                model: root.deckModel
                ScrollBar.vertical: ScrollBar {
                    policy: ScrollBar.AsNeeded
                }

                delegate: ColumnLayout {
                    required property var modelData
                    width: deckList.width
                    spacing: 1

                    Text {
                        text: modelData.deckName
                        color: "white"
                        font.pointSize: appSettings.fontSize
                        font.bold: true
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                    Text {
                        text: qsTr("Изучено: %1 из %2 (%3%) · повторений: %4").arg(
                                  modelData.studiedCards).arg(
                                  modelData.cardsCount).arg(
                                  modelData.progressPercent).arg(
                                  modelData.reviewsCount)
                        color: "#bbbbbb"
                        font.pointSize: appSettings.fontSize - 1
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                    }
                }
            }

            Text {
                visible: root.deckModel.length === 0
                Layout.leftMargin: 24
                Layout.rightMargin: 24
                text: qsTr("Колоды пока отсутствуют.")
                color: "#bbbbbb"
                font.pointSize: appSettings.fontSize
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.leftMargin: 24
                Layout.rightMargin: 24
                height: 1
                color: "#505154"
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 24
                Layout.rightMargin: 24
                spacing: 10

                Text {
                    text: qsTr("Статистика по словам")
                    color: "#dddddd"
                    font.pointSize: appSettings.fontSize + 3
                    font.bold: true
                    Layout.fillWidth: true
                }

                TextField {
                    id: cardSearch
                    visible: false
                    Layout.preferredWidth: 220
                    placeholderText: qsTr("Поиск")
                    color: "white"
                    font.pointSize: appSettings.fontSize
                    Connections {
                        target: cardSearch
                        onTextChanged: root.searchRequested(text)
                    }

                    background: Rectangle {
                        color: "#35363a"
                        radius: 6
                        border.color: "#505154"
                    }
                }
            }

            Text {
                Layout.leftMargin: 24
                Layout.rightMargin: 24
                text: qsTr("Слово и перевод · колода · повторения · интервал · следующая дата")
                color: "#bbbbbb"
                font.pointSize: appSettings.fontSize - 1
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }

            ListView {
                id: cardList
                Layout.fillWidth: true
                Layout.leftMargin: 24
                Layout.rightMargin: 24
                Layout.preferredHeight: Math.min(300, Math.max(45,
                                                               contentHeight))
                Layout.bottomMargin: 20
                clip: true
                spacing: 5
                model: root.cardModel
                ScrollBar.vertical: ScrollBar {
                    policy: ScrollBar.AsNeeded
                }

                delegate: ColumnLayout {
                    required property var modelData
                    width: cardList.width
                    spacing: 1

                    Text {
                        text: modelData.word + " — " + modelData.translation
                        color: "white"
                        font.pointSize: appSettings.fontSize
                        font.bold: true
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                    Text {
                        text: qsTr("Колода: %1 · повторений: %2 · интервал: %3 дн. · следующее: %4").arg(
                                  modelData.deckName).arg(
                                  modelData.reviewsCount).arg(
                                  modelData.intervalDays).arg(
                                  modelData.nextReviewLabel)
                        color: "#bbbbbb"
                        font.pointSize: appSettings.fontSize - 1
                        wrapMode: Text.WordWrap
                        Layout.fillWidth: true
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        height: 1
                        color: "#383a3d"
                    }
                }
            }

            Text {
                visible: root.cardModel.length === 0
                Layout.leftMargin: 24
                Layout.rightMargin: 24
                text: qsTr("Карточки не найдены.")
                color: "#bbbbbb"
                font.pointSize: appSettings.fontSize
            }

            Text {
                visible: false
                Layout.leftMargin: 24
                Layout.rightMargin: 24
                Layout.bottomMargin: 20
                text: qsTr("Отображается не более 200 карточек. Поиск выполняется по слову, переводу и названию колоды.")
                color: "#888888"
                font.pointSize: appSettings.fontSize - 2
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
        }
    }
}
