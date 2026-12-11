import QtQuick
import UntitledProject

Window {
    id: mainWindow

    width: Constants.width_def
    height: Constants.height_def

    minimumHeight: 400
    minimumWidth: 520

    visible: true
    title: "My Anki"

    Screen01 {
        id: mainScreen
        objectName: "mainScreen"
        anchors.fill: parent

        onAddCardRequested: addCardWindow.show()
        onListRequested: listWindow.show()
        onSettingsRequested: settingsWindow.show()
        onStatisticsRequested: statisticsWindow.show()
    }

    Settings {
        id: settingsWindow
        targetWindow: mainWindow
    }

    List {
        id: listWindow
    }

    AddCard {
        id: addCardWindow
    }

    Statistics {
        id: statisticsWindow
    }

    Connections {
        target: backend

        function onErrorOccurred(message) {
            console.log("Ошибка базы данных:", message)
        }
    }

}

