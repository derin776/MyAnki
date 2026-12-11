import QtQuick
import UntitledProject

Window {
    id: settingsWindow

    width: 640
    height: 480

    minimumHeight: 400
    minimumWidth: 400

    visible: false
    title: "Настройки"

    property var targetWindow

    SettingsForm {
        id: settingsForm
        anchors.fill: parent
        targetWindow: settingsWindow.targetWindow
    }

}
