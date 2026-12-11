from PySide6.QtCore import QObject, QSettings, Property, Signal


class AppSettings(QObject):
    newCardsPerDayChanged = Signal()
    maxReviewsPerDayChanged = Signal()
    backgroundColorChanged = Signal()
    fontSizeChanged = Signal()

    def __init__(self):
        super().__init__()

        self._settings = QSettings("MyCompany", "MyAnki")

        self._new_cards_per_day = self._settings.value(
            "study/newCardsPerDay", 20, type=int
        )

        self._max_reviews_per_day = self._settings.value(
            "study/maxReviewsPerDay", 200, type=int
        )

        self._background_color = self._settings.value(
            "look/backgroundColor", "#202124", type=str
        )

        self._font_size = self._settings.value(
            "look/fontSize", 12, type=int
        )

    # Количество новых карточек в день
    @Property(int, notify=newCardsPerDayChanged)
    def newCardsPerDay(self):
        return self._new_cards_per_day

    @newCardsPerDay.setter
    def newCardsPerDay(self, value):
        value = min(max(0, int(value)), 500)

        if self._new_cards_per_day == value:
            return

        self._new_cards_per_day = value
        self._settings.setValue("study/newCardsPerDay", value)
        self.newCardsPerDayChanged.emit()

    # Максимальное количество повторений в день
    @Property(int, notify=maxReviewsPerDayChanged)
    def maxReviewsPerDay(self):
        return self._max_reviews_per_day

    @maxReviewsPerDay.setter
    def maxReviewsPerDay(self, value):
        value = min(max(0, int(value)), 1000)

        if self._max_reviews_per_day == value:
            return

        self._max_reviews_per_day = value
        self._settings.setValue("study/maxReviewsPerDay", value)
        self.maxReviewsPerDayChanged.emit()

    # Цвет фона
    @Property(str, notify=backgroundColorChanged)
    def backgroundColor(self):
        return self._background_color

    @backgroundColor.setter
    def backgroundColor(self, value):
        if self._background_color == value:
            return

        self._background_color = value
        self._settings.setValue("look/backgroundColor", value)
        self.backgroundColorChanged.emit()

    # Размер шрифта
    @Property(int, notify=fontSizeChanged)
    def fontSize(self):
        return self._font_size

    @fontSize.setter
    def fontSize(self, value):
        value = min(max(10, int(value)), 16)

        if self._font_size == value:
            return

        self._font_size = value
        self._settings.setValue("look/fontSize", value)
        self.fontSizeChanged.emit()