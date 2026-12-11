import QtQuick
import QtQuick.Controls
import QtQuick.Window

Window {
    id: root

    width: 800
    height: 720
    minimumWidth: 580
    minimumHeight: 500
    visible: false
    title: qsTr("Статистика")
    color: appSettings.backgroundColor

    property var overview: ({})
    property var dailyData: []
    property var deckData: []
    property var cardData: []
    property int selectedPeriod: 30

    function refreshOverview() {
        overview = backend.getOverview()
    }

    function refreshDaily(days) {
        selectedPeriod = days
        dailyData = backend.getDailyStats(days)
    }

    function refreshDecks() {
        deckData = backend.getDeckStats()
    }

    function refreshCards(searchText) {
        cardData = backend.getCardStats(searchText || "")
    }

    function refreshAll() {
        var currentSearch = form.searchText
        refreshOverview()
        refreshDaily(selectedPeriod)
        refreshDecks()
        refreshCards(currentSearch)
    }

    StatisticsForm {
        id: form
        anchors.fill: parent

        totalDecks: root.overview.totalDecks || 0
        totalCards: root.overview.totalCards || 0
        studiedCards: root.overview.studiedCards || 0
        newCards: root.overview.newCards || 0
        totalReviews: root.overview.totalReviews || 0
        reviewsToday: root.overview.reviewsToday || 0
        dueCards: root.overview.dueCards || 0
        activeDays: root.overview.activeDays || 0
        averageReviewsPerDay: root.overview.averageReviewsPerDay || 0

        dailyModel: root.dailyData
        deckModel: root.deckData
        cardModel: root.cardData
        currentPeriod: root.selectedPeriod

        onPeriodSelected: function(days) {
            root.refreshDaily(days)
        }
        onSearchRequested: function(searchText) {
            root.refreshCards(searchText)
        }
        onRefreshRequested: root.refreshAll()
    }

    Connections {
        target: backend
        ignoreUnknownSignals: true

        function onDecksChanged() { root.refreshAll() }
        function onCardsChanged(deckId) { root.refreshAll() }
        function onReviewsChanged(cardId) { root.refreshAll() }
    }

    Connections {
        target: backend
        ignoreUnknownSignals: true
        function onErrorOccurred(message) { console.warn(message) }
    }

    onVisibleChanged: {
        if (visible)
            refreshAll()
    }

    Component.onCompleted: refreshAll()
}
