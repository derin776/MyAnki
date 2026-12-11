import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs
import UntitledProject

Window {
    id: addCardWindow

    width: 600
    height: 650

    minimumWidth: 600
    maximumWidth: 600
    minimumHeight: 650
    maximumHeight: 650

    visible: false
    title: "Добавление карточки"

    // Сигналы для передачи данных в основное приложение / Python
    //signal cardAddRequested(
    //    int deckId,
    //    string word,
    //    string translation,
    //    string transcription,
    //    string imagePath
    //)

    //signal deckCreateRequested(string deckName)

    //property int nextDemoDeckId: 4

    // Временная модель колод
    ListModel {
        id: decksListModel
    }
    //ListModel {
    //    id: demoDecksModel

    //    ListElement {
    //        deckId: 1
    //        deckName: "English"
    //    }

    //    ListElement {
    //        deckId: 2
    //        deckName: "Programming"
    //    }

    //    ListElement {
    //        deckId: 3
    //        deckName: "German"
    //    }
    //}

    // Основная форма
    AddCardForm {
        id: form

        anchors.fill: parent
        decksModel: decksListModel
    }

    // Диалог создания новой колоды
    Dialog {
        id: newDeckDialog

        title: "Создание колоды"
        modal: true
        anchors.centerIn: parent

        width: 360
        height: 180

        contentItem: Item {
            Column {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 10

                Text {
                    text: "Название новой колоды"
                    color: "#dddddd"
                }

                TextField {
                    id: newDeckNameField
                    width: parent.width
                    placeholderText: "Введите название"
                }

                Text {
                    id: newDeckError
                    width: parent.width
                    visible: text.length > 0
                    color: "#ff7777"
                    wrapMode: Text.WordWrap
                }

                Row {
                    width: parent.width
                    spacing: 10

                    Button {
                        text: "Отмена"
                        onClicked: newDeckDialog.close()
                    }

                    Button {
                        text: "Создать"
                        onClicked: addCardWindow.createNewDeck()
                    }
                }
            }
        }
    }

    // Системный выбор картинки
    FileDialog {
        id: imageFileDialog

        title: "Выбор изображения"
        fileMode: FileDialog.OpenFile

        nameFilters: [
            "Изображения (*.png *.jpg *.jpeg *.bmp *.gif *.webp)",
            "Все файлы (*)"
        ]

        onAccepted: {
            form.imagePathField.text = selectedFile.toString()
        }
    }

    // Создание новой колоды
    function createNewDeck() {
        var name = newDeckNameField.text.trim()

        if (name.length === 0) {
            newDeckError.text = "Введите название колоды"
            return
        }

        // Проверяем наличие колоды с таким названием
        for (var i = 0; i < decksListModel.count; i++) {
            var existingDeck = decksListModel.get(i)

            if (existingDeck.deckName.toLowerCase() === name.toLowerCase()) {
                newDeckError.text = "Такая колода уже существует"
                return
            }
        }

        // Создаём колоду в базе данных
        // Второй аргумент — описание, пока оставляем пустым
        var newDeckId = backend.addDeck(name, "")

        if (newDeckId < 0) {
            newDeckError.text = "Не удалось создать колоду"
            return
        }

        // Обновляем список и выбираем созданную колоду
        loadDecks(newDeckId)

        newDeckNameField.text = ""
        newDeckError.text = ""
        form.errorText = ""

        newDeckDialog.close()
    }


    function loadDecks(preferredDeckId) {
        // Запоминаем текущую выбранную колоду
        var selectedDeckId = preferredDeckId

        if (selectedDeckId === undefined) {
            selectedDeckId = Number(form.deckSelector.currentValue)
        }

        // Очищаем старую модель
        decksListModel.clear()

        // Получаем колоды из SQLite
        var decks = backend.getDecks()

        for (var i = 0; i < decks.length; i++) {
            decksListModel.append({
                "deckId": decks[i].id,
                "deckName": decks[i].name
            })
        }

        // Пытаемся сохранить прежний выбор
        var selectedIndex = -1

        for (var j = 0; j < decksListModel.count; j++) {
            if (Number(decksListModel.get(j).deckId) === Number(selectedDeckId)) {
                selectedIndex = j
                break
            }
        }

        // Если прежней колоды нет, выбираем первую
        if (selectedIndex === -1 && decksListModel.count > 0) {
            selectedIndex = 0
        }

        form.deckSelector.currentIndex = selectedIndex
    }

    // Открытие диалога создания колоды
    Connections {
        target: form.createDeckButton

        function onClicked() {
            newDeckNameField.text = ""
            newDeckError.text = ""
            newDeckDialog.open()
        }
    }

    // Выбор изображения
    Connections {
        target: form.chooseImageButton

        function onClicked() {
            imageFileDialog.open()
        }
    }

    // Отмена добавления
    Connections {
        target: form.cancelButton

        function onClicked() {
            addCardWindow.close()
        }
    }

    // Добавление карточки
    // Добавление карточки
    Connections {
        target: form.saveButton

        function onClicked() {
            var word = form.wordField.text.trim()
            var translation = form.translationField.text.trim()
            var transcription = form.transcriptionField.text.trim()
            var imagePath = form.imagePathField.text

            var deckId = Number(form.deckSelector.currentValue)

            // Проверяем выбранную колоду
            if (form.deckSelector.currentIndex < 0 || isNaN(deckId)) {
                form.errorText = "Сначала выберите колоду"
                return
            }

            // Проверяем обязательные поля
            if (word.length === 0) {
                form.errorText = "Введите слово"
                return
            }

            if (translation.length === 0) {
                form.errorText = "Введите перевод"
                return
            }

            form.errorText = ""

            // Сохраняем карточку в SQLite
            var cardId = backend.addCard(
                deckId,
                word,
                translation,
                transcription,
                imagePath
            )

            // Если произошла ошибка, оставляем окно открытым
            if (cardId < 0) {
                return
            }

            // Очищаем форму
            form.wordField.text = ""
            form.translationField.text = ""
            form.transcriptionField.text = ""
            form.imagePathField.text = ""

            // Закрываем окно
            addCardWindow.close()
        }
    }


    Connections {
        target: backend

        // Обновление списка при изменении колод
        function onDecksChanged() {
            addCardWindow.loadDecks()
        }

        // Отображение ошибок, полученных из Python
        function onErrorOccurred(message) {
            form.errorText = message

            if (newDeckDialog.visible) {
                newDeckError.text = message
            }
        }
    }


    Component.onCompleted: {
        loadDecks()
    }
}
