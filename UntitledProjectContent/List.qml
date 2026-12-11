
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs
import UntitledProject

Window {
    id: listWindow

    width: 600
    height: 600

    minimumWidth: 600
    maximumWidth: 600
    minimumHeight: 600
    maximumHeight: 600

    visible: false
    title: "Лист колод"

    property int editingCardId: -1

    // --------------------------------------------------
    // Модели
    // --------------------------------------------------

    ListModel {
        id: decksData
    }

    ListModel {
        id: visibleCardsData
    }

    // --------------------------------------------------
    // Загрузка данных
    // --------------------------------------------------

    function loadDecks() {
        decksData.clear()

        let decks = backend.getDecks()

        for (let i = 0; i < decks.length; i++) {
            decksData.append({
                deckId: Number(decks[i].id),
                deckName: decks[i].name
            })
        }
    }

    function selectDeck(deckId, deckName) {
        listForm.selectedDeckId = Number(deckId)
        listForm.selectedDeckName = deckName

        visibleCardsData.clear()

        let cards = backend.getCards(deckId)

        for (let i = 0; i < cards.length; i++) {
            visibleCardsData.append({
                cardId: Number(cards[i].id),
                word: cards[i].word,
                translation: cards[i].translation
            })
        }
    }

    // --------------------------------------------------
    // Редактирование карточек
    // --------------------------------------------------

    function openCardEditor(cardId) {
        let card = backend.getCard(cardId)

        if (card.word === undefined)
            return

        editingCardId = Number(cardId)

        wordInput.text = card.word
        translationInput.text = card.translation
        transcriptionInput.text = card.transcription || ""
        imagePathInput.text = card.image_path || ""

        cardEditor.open()
    }

    function saveEditedCard() {
        if (editingCardId < 0)
            return false

        let success = backend.updateCard(
            editingCardId,
            wordInput.text,
            translationInput.text,
            transcriptionInput.text,
            imagePathInput.text
        )

        return success
    }

    // --------------------------------------------------
    // Удаление карточек и колод
    // --------------------------------------------------

    function requestDeleteCard(cardId) {
        deleteDialog.targetId = Number(cardId)
        deleteDialog.deleteDeckMode = false
        deleteDialog.open()
    }

    function requestDeleteDeck(deckId) {
        deleteDialog.targetId = Number(deckId)
        deleteDialog.deleteDeckMode = true
        deleteDialog.open()
    }

    function confirmDeletion() {
        if (deleteDialog.deleteDeckMode) {
            backend.deleteDeck(deleteDialog.targetId)
        } else {
            backend.deleteCard(deleteDialog.targetId)
        }

        deleteDialog.close()
    }

    // --------------------------------------------------
    // Основная форма
    // --------------------------------------------------

    ListForm {
        id: listForm

        anchors.fill: parent

        controller: listWindow
        decksModel: decksData
        cardsModel: visibleCardsData
    }

    // --------------------------------------------------
    // Редактор карточки
    // --------------------------------------------------

    Dialog {
        id: cardEditor

        anchors.centerIn: parent

        width: 430
        modal: true
        title: "Редактирование карточки"

        contentItem: ColumnLayout {
            spacing: 10

            Label {
                text: "Слово"
            }

            TextField {
                id: wordInput
                Layout.fillWidth: true
                placeholderText: "Введите слово"
            }

            Label {
                text: "Перевод"
            }

            TextField {
                id: translationInput
                Layout.fillWidth: true
                placeholderText: "Введите перевод"
            }

            Label {
                text: "Транскрипция"
            }

            TextField {
                id: transcriptionInput
                Layout.fillWidth: true
                placeholderText: "Необязательно"
            }

            Label {
                text: "Путь к изображению"
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 5

                TextField {
                    id: imagePathInput
                    Layout.fillWidth: true
                    placeholderText: "Путь к изображению"
                }

                Button {
                    text: "Обзор"

                    onClicked: imagePicker.open()
                }
            }

            Button {
                text: "Очистить изображение"

                onClicked: imagePathInput.text = ""
            }
        }

        footer: RowLayout {
            spacing: 8

            Item {
                Layout.fillWidth: true
            }

            Button {
                text: "Отмена"

                onClicked: cardEditor.close()
            }

            Button {
                text: "Сохранить"

                onClicked: {
                    if (listWindow.saveEditedCard())
                        cardEditor.close()
                }
            }
        }
    }

    // --------------------------------------------------
    // Выбор изображения
    // --------------------------------------------------

    FileDialog {
        id: imagePicker

        title: "Выберите изображение"

        nameFilters: [
            "Изображения (*.png *.jpg *.jpeg *.webp *.bmp)"
        ]

        onAccepted: {
            imagePathInput.text = selectedFile.toString()
        }
    }

    // --------------------------------------------------
    // Подтверждение удаления
    // --------------------------------------------------

    Dialog {
        id: deleteDialog

        anchors.centerIn: parent

        modal: true
        width: 350

        title: deleteDeckMode
               ? "Удаление колоды"
               : "Удаление карточки"

        property int targetId: -1
        property bool deleteDeckMode: false

        contentItem: Label {
            text: deleteDialog.deleteDeckMode
                  ? "Удалить колоду вместе со всеми её карточками и историей повторений?"
                  : "Удалить эту карточку вместе с историей повторений?"

            wrapMode: Text.WordWrap
        }

        footer: RowLayout {
            spacing: 8

            Item {
                Layout.fillWidth: true
            }

            Button {
                text: "Отмена"

                onClicked: deleteDialog.close()
            }

            Button {
                text: "Удалить"

                onClicked: listWindow.confirmDeletion()
            }
        }
    }

    // --------------------------------------------------
    // Сигналы базы данных
    // --------------------------------------------------

    Connections {
        target: backend

        function onDecksChanged() {
            let previousDeckId = listForm.selectedDeckId

            loadDecks()

            // Сохраняем выбранную колоду, если она существует.
            for (let i = 0; i < decksData.count; i++) {
                let deck = decksData.get(i)

                if (deck.deckId === previousDeckId) {
                    selectDeck(deck.deckId, deck.deckName)
                    return
                }
            }

            // Выбираем первую доступную колоду.
            if (decksData.count > 0) {
                let firstDeck = decksData.get(0)
                selectDeck(firstDeck.deckId, firstDeck.deckName)
            } else {
                visibleCardsData.clear()
                listForm.selectedDeckId = -1
                listForm.selectedDeckName = ""
            }
        }

        function onCardsChanged(deckId) {
            if (Number(deckId) === listForm.selectedDeckId) {
                selectDeck(
                    listForm.selectedDeckId,
                    listForm.selectedDeckName
                )
            }
        }
    }

    // --------------------------------------------------
    // Первоначальная загрузка
    // --------------------------------------------------

    Component.onCompleted: {
        loadDecks()

        if (decksData.count > 0) {
            let firstDeck = decksData.get(0)
            selectDeck(firstDeck.deckId, firstDeck.deckName)
        }
    }
}
