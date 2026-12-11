
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import UntitledProject

Rectangle {
    id: root

    color: appSettings.backgroundColor

    property int selectedDeckId: -1
    property string selectedDeckName: ""

    property bool studyMode: false
    property bool answerShown: false
    property bool studyFinished: false

    property var studyCards: []
    property int currentCardIndex: 0
    property int newCardsRemaining: 0
    //property int globalnewCardsRemaining: 0

    readonly property var currentCard:
        currentCardIndex < studyCards.length
        ? studyCards[currentCardIndex]
        : null

    signal addCardRequested()
    signal listRequested()
    signal settingsRequested()
    signal statisticsRequested()

    // Эту оценку нужно передать твоей реализации SM-2.
    signal reviewRequested(int cardId, int quality)

    ListModel {
        id: deckRows
    }

    // --------------------------------------------------
    // Работа с данными
    // --------------------------------------------------

    function parseDbDate(value) {
        if (!value)
            return 0

        let dateString = String(value).replace(" ", "T")

        // CURRENT_TIMESTAMP в SQLite хранится в UTC.
        if (!/[zZ]|[+-]\d\d:\d\d$/.test(dateString))
            dateString += "Z"

        return Date.parse(dateString)
    }

    function refreshDecks() {
        let decks = backend.getDecks()

        deckRows.clear()

        let selectedDeckExists = false
        //let globalnewCount = 0

        for (let i = 0; i < decks.length; i++) {
            let deck = decks[i]
            let cards = backend.getCards(deck.id)

            let newCount = 0
            let learningCount = 0
            let dueCount = 0

            for (let j = 0; j < cards.length; j++) {
                let card = cards[j]
                let hasReviews = Boolean(card.has_reviews)

                if (!hasReviews) {
                    newCount++
                    //globalnewCount++
                } else {
                    let nextReview = parseDbDate(card.next_review_at)

                    if (!nextReview || nextReview <= Date.now())
                        dueCount++
                    else
                        learningCount++
                }
            }

            //globalnewCardsRemaining = globalnewCount

            let id = Number(deck.id)

            deckRows.append({
                deckId: id,
                deckName: deck.name,
                newCount: newCount,
                learningCount: learningCount,
                dueCount: dueCount
            })

            if (id === selectedDeckId)
                selectedDeckExists = true
        }

        if (!selectedDeckExists) {
            selectedDeckId = -1
            selectedDeckName = ""
        }

        newCardsRemaining = backend.getNewCardsRemainingToday(
            appSettings.newCardsPerDay
            //globalnewCount
        )
    }

    function selectDeck(deckId, deckName) {
        selectedDeckId = deckId
        selectedDeckName = deckName
    }

    function startStudy() {
        if (selectedDeckId < 0)
            return

        let cards = backend.getCards(selectedDeckId)

        let newCards = []
        let dueCards = []

        for (let i = 0; i < cards.length; i++) {
            let card = cards[i]

            if (!Boolean(card.has_reviews)) {
                newCards.push(card)
                continue
            }

            let nextReview = parseDbDate(card.next_review_at)

            if (!nextReview || nextReview <= Date.now())
                dueCards.push(card)
        }


        console.log("Всего карточек:", cards.length)
        console.log("Новых карточек:", newCards.length)
        console.log("Карточек к повторению:", dueCards.length)
        console.log("Дневной лимит:", appSettings.newCardsPerDay)
        console.log("Осталось сегодня:",
            backend.getNewCardsRemainingToday(
                appSettings.newCardsPerDay
            )
        )


        let newRemaining = backend.getNewCardsRemainingToday(
            appSettings.newCardsPerDay
        )

        let reviewsRemaining = backend.getReviewsRemainingToday(
            appSettings.maxReviewsPerDay
        )

        studyCards = dueCards.slice(0, reviewsRemaining).concat(
            newCards.slice(0, newRemaining)
        )

        console.log("Карточек для обучения:", studyCards.length)

        currentCardIndex = 0
        answerShown = false
        studyFinished = studyCards.length === 0
        studyMode = true
    }

    function showAnswer() {
        answerShown = true
    }

    function rateCurrentCard(quality) {
        if (!currentCard)
            return

        // Передаём оценку обработчику SM-2.
        reviewRequested(Number(currentCard.id), quality)

        if (currentCardIndex + 1 >= studyCards.length) {
            studyFinished = true
            refreshDecks()
        } else {
            currentCardIndex++
            answerShown = false
        }
    }

    function finishStudy() {
        studyMode = false
        studyFinished = false
        refreshDecks()
    }

    function localImageUrl(path) {
        if (!path)
            return ""

        let value = String(path).replace(/\\/g, "/")

        if (value.startsWith("file:///"))
            return value

        if (value.startsWith("/"))
            return "file://" + value

        return "file:///" + value
    }

    Component.onCompleted: refreshDecks()

    Connections {
        target: backend

        function onDecksChanged() {
            root.refreshDecks()
        }

        function onCardsChanged(deckId) {
            root.refreshDecks()
        }
    }

    // --------------------------------------------------
    // Верхнее меню
    // --------------------------------------------------

    RowLayout {
        id: navigation

        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.topMargin: 10

        spacing: 12

        Button {
            id: decksButton
            text: "Колоды"
            flat: true
            font.pointSize: appSettings.fontSize
            font.bold: true

            background: Rectangle {
                radius: 7
                color: decksButton.hovered ? "#E5EAF2" : "transparent"
            }

            onClicked: root.finishStudy()
        }

        Button {
            id: addButton
            text: "Добавить"
            flat: true
            font.pointSize: appSettings.fontSize
            font.bold: true

            background: Rectangle {
                radius: 7
                color: addButton.hovered ? "#E5EAF2" : "transparent"
            }

            onClicked: root.addCardRequested()
        }

        Button {
            id: listButton
            text: "Список"
            flat: true
            font.pointSize: appSettings.fontSize
            font.bold: true

            background: Rectangle {
                radius: 7
                color: listButton.hovered ? "#E5EAF2" : "transparent"
            }

            onClicked: root.listRequested()
        }

        Button {
            id: statisticsButton
            text: "Статистика"
            flat: true
            font.pointSize: appSettings.fontSize
            font.bold: true

            background: Rectangle {
                radius: 7
                color: statisticsButton.hovered ? "#E5EAF2" : "transparent"
            }

            onClicked: root.statisticsRequested()
        }

        Button {
            id: settingsButton
            text: "Настройки"
            flat: true
            font.pointSize: appSettings.fontSize
            font.bold: true

            background: Rectangle {
                radius: 7
                color: settingsButton.hovered ? "#E5EAF2" : "transparent"
            }

            onClicked: root.settingsRequested()
        }
    }

    // --------------------------------------------------
    // Режим колод
    // --------------------------------------------------

    ColumnLayout {
        id: decksPage

        visible: !root.studyMode

        anchors.top: navigation.bottom
        anchors.topMargin: 65
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom

        anchors.leftMargin: 36
        anchors.rightMargin: 36
        anchors.bottomMargin: 30

        spacing: 12

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Label {
                text: "Колода"
                font.pointSize: appSettings.fontSize
                font.bold: true
                Layout.fillWidth: true
                Layout.preferredWidth: 340
            }

            Label {
                text: "Новые"
                font.pointSize: appSettings.fontSize
                font.bold: true
                horizontalAlignment: Text.AlignHCenter
                Layout.preferredWidth: 90
            }

            Label {
                text: "Изучаемые"
                font.pointSize: appSettings.fontSize
                font.bold: true
                horizontalAlignment: Text.AlignHCenter
                Layout.preferredWidth: 115
            }

            Label {
                text: "К просмотру"
                font.pointSize: appSettings.fontSize
                font.bold: true
                horizontalAlignment: Text.AlignHCenter
                Layout.preferredWidth: 110
            }
        }

        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: "#C9CED6"
        }

        ListView {
            id: deckList

            Layout.fillWidth: true
            Layout.fillHeight: true

            clip: true
            spacing: 5
            model: deckRows

            delegate: Rectangle {
                width: deckList.width
                height: 54
                radius: 7

                color: root.selectedDeckId === deckId
                       ? "#DCE8F8"
                       : (index % 2 === 0 ? "#F3F5F8" : "#FFFFFF")

                border.width: root.selectedDeckId === deckId ? 1 : 0
                border.color: "#8BA9D1"

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 8
                    spacing: 8

                    Label {
                        text: deckName
                        font.pointSize: appSettings.fontSize
                        Layout.fillWidth: true
                        Layout.preferredWidth: 340
                        elide: Text.ElideRight
                    }

                    Label {
                        text: newCount
                        font.pointSize: appSettings.fontSize
                        horizontalAlignment: Text.AlignHCenter
                        Layout.preferredWidth: 90
                    }

                    Label {
                        text: learningCount
                        font.pointSize: appSettings.fontSize
                        horizontalAlignment: Text.AlignHCenter
                        Layout.preferredWidth: 115
                    }

                    Label {
                        text: dueCount
                        font.pointSize: appSettings.fontSize
                        horizontalAlignment: Text.AlignHCenter
                        Layout.preferredWidth: 110
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: root.selectDeck(deckId, deckName)
                }
            }

            Label {
                anchors.centerIn: parent
                visible: deckRows.count === 0
                text: "Пока нет колод. Добавь первую!"
                font.pointSize: appSettings.fontSize
                color: "#777777"
            }

            ScrollBar.vertical: ScrollBar {}
        }

        Label {
            visible: false
            text: "Новых карточек сегодня осталось: " + root.newCardsRemaining
            color: "#777777"
            font.pointSize: appSettings.fontSize - 2
            Layout.alignment: Qt.AlignHCenter
        }

        Button {
            text: "Учить"
            visible: root.selectedDeckId >= 0
            enabled: root.selectedDeckId >= 0

            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: 180
            Layout.preferredHeight: 42

            onClicked: root.startStudy()
        }
    }

    // --------------------------------------------------
    // Режим обучения
    // --------------------------------------------------

    ColumnLayout {
        id: studyPage

        visible: root.studyMode

        anchors.top: navigation.bottom
        anchors.topMargin: 35
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom

        anchors.leftMargin: 50
        anchors.rightMargin: 50
        anchors.bottomMargin: 30

        spacing: 14

        Label {
            text: root.selectedDeckName
            font.pointSize: appSettings.fontSize + 2
            font.bold: true
            color: "#777777"
            Layout.alignment: Qt.AlignHCenter
        }

        Item {
            Layout.fillHeight: true
        }

        Label {
            visible: root.studyFinished
            text: "На сегодня карточек для изучения больше нет!"
            font.pointSize: appSettings.fontSize + 3
            horizontalAlignment: Text.AlignHCenter
            Layout.fillWidth: true
        }

        Image {
            visible: root.currentCard !== null
                     && Boolean(root.currentCard.image_path)

            source: root.currentCard
                    ? root.localImageUrl(root.currentCard.image_path)
                    : ""

            Layout.preferredWidth: 280
            Layout.preferredHeight: 190
            Layout.alignment: Qt.AlignHCenter

            fillMode: Image.PreserveAspectFit
            asynchronous: true
        }

        Label {
            visible: root.currentCard !== null
            text: root.currentCard ? root.currentCard.word : ""

            font.pointSize: appSettings.fontSize + 16
            font.bold: true

            horizontalAlignment: Text.AlignHCenter
            Layout.fillWidth: true
        }

        Label {
            visible: root.currentCard !== null
                     && Boolean(root.currentCard.transcription)

            text: root.currentCard
                  ? "[" + root.currentCard.transcription + "]"
                  : ""

            font.pointSize: appSettings.fontSize + 2
            color: "#777777"

            horizontalAlignment: Text.AlignHCenter
            Layout.fillWidth: true
        }

        Label {
            visible: root.answerShown && root.currentCard !== null

            text: root.currentCard ? root.currentCard.translation : ""

            font.pointSize: appSettings.fontSize + 8
            horizontalAlignment: Text.AlignHCenter
            Layout.fillWidth: true
        }

        Button {
            visible: root.currentCard !== null && !root.studyFinished
                     && !root.answerShown

            text: "Показать ответ"
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: 200
            Layout.preferredHeight: 45

            onClicked: root.showAnswer()
        }

        Label {
            visible: root.answerShown && root.currentCard !== null
            text: "Оцени, насколько хорошо ты вспомнил слово:"
            font.pointSize: appSettings.fontSize
            horizontalAlignment: Text.AlignHCenter
            Layout.fillWidth: true
        }

        RowLayout {
            visible: root.answerShown && root.currentCard !== null
            Layout.alignment: Qt.AlignHCenter
            spacing: 12

            Repeater {
                model: 5

                delegate: Button {
                    required property int index

                    visible: !root.studyFinished

                    text: String(index + 1)
                    Layout.preferredWidth: 52
                    Layout.preferredHeight: 45

                    onClicked: root.rateCurrentCard(index + 1)
                }
            }
        }

        Item {
            Layout.fillHeight: true
        }

        Button {
            text: root.studyFinished ? "Вернуться к колодам" : "Закончить обучение"
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: 220

            onClicked: root.finishStudy()
        }
    }
}
