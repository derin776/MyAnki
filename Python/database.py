"""SQLite storage for the My Anki application.

The class is also a QML bridge: its public methods decorated with @Slot can be
called from QML through the context property (for example, ``backend.addCard``).
"""

from __future__ import annotations

import sqlite3
from contextlib import contextmanager
from pathlib import Path
from typing import Iterator
from datetime import datetime, timedelta

from PySide6.QtCore import QObject, Property, QStandardPaths, QUrl, Signal, Slot


DB_NAME = "my_anki.db"


class Database(QObject):
    """Create and manage the application's SQLite database."""

    decksChanged = Signal()
    cardsChanged = Signal(int)       # deck_id
    reviewsChanged = Signal(int)     # card_id
    errorOccurred = Signal(str)

    def __init__(self, db_path: str | Path | None = None, parent: QObject | None = None):
        super().__init__(parent)

        if db_path is None:
            app_data_dir = QStandardPaths.writableLocation(
                QStandardPaths.StandardLocation.AppDataLocation
            )
            # Fallback for cases where Qt cannot provide an application-data path.
            if not app_data_dir:
                app_data_dir = str(Path.home() / ".my_anki")
            data_dir = Path(app_data_dir)
            data_dir.mkdir(parents=True, exist_ok=True)
            self.db_path = data_dir / DB_NAME
        else:
            self.db_path = Path(db_path).expanduser().resolve()
            self.db_path.parent.mkdir(parents=True, exist_ok=True)

        self._create_tables()

    @contextmanager
    def _connection(self) -> Iterator[sqlite3.Connection]:
        """Open a connection, enable foreign keys and close it after use."""
        connection = sqlite3.connect(str(self.db_path))
        connection.row_factory = sqlite3.Row
        connection.execute("PRAGMA foreign_keys = ON")

        try:
            yield connection
            connection.commit()
        except Exception:
            connection.rollback()
            raise
        finally:
            connection.close()

    def _create_tables(self) -> None:
        """Create the tables if this is the first application launch."""
        with self._connection() as connection:
            connection.execute(
                """
                CREATE TABLE IF NOT EXISTS decks (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    name TEXT NOT NULL,
                    description TEXT,
                    created_at TEXT DEFAULT CURRENT_TIMESTAMP
                )
                """
            )

            connection.execute(
                """
                CREATE TABLE IF NOT EXISTS cards (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    deck_id INTEGER NOT NULL,
                    word TEXT NOT NULL,
                    translation TEXT NOT NULL,
                    transcription TEXT,
                    image_path TEXT,
                    repetitions INTEGER NOT NULL DEFAULT 0,
                    ease_factor REAL NOT NULL DEFAULT 2.5,
                    interval INTEGER NOT NULL DEFAULT 0,
                    next_review_at TEXT,
                    created_at TEXT DEFAULT CURRENT_TIMESTAMP,
                    FOREIGN KEY (deck_id)
                        REFERENCES decks(id)
                        ON DELETE CASCADE
                )
                """
            )

            connection.execute(
                """
                CREATE TABLE IF NOT EXISTS reviews (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    card_id INTEGER NOT NULL,
                    reviewed_at TEXT DEFAULT CURRENT_TIMESTAMP,
                    quality INTEGER NOT NULL,
                    interval INTEGER NOT NULL DEFAULT 0,
                    FOREIGN KEY (card_id)
                        REFERENCES cards(id)
                        ON DELETE CASCADE
                )
                """
            )

    @staticmethod
    def _optional_text(value: str | None) -> str | None:
        """Turn an empty or whitespace-only string into SQL NULL."""
        if value is None:
            return None
        value = value.strip()
        return value or None

    @classmethod
    def _normalise_image_path(cls, image_path: str | None) -> str | None:
        image_path = cls._optional_text(image_path)
        if image_path is None:
            return None

        # QFileDialog/FileDialog in QML commonly returns a file:/// URL.
        if image_path.startswith("file:"):
            local_path = QUrl(image_path).toLocalFile()
            return local_path or image_path
        return image_path

    # ------------------------------------------------------------------
    # Decks
    # ------------------------------------------------------------------

    @Property("QVariantList", notify=decksChanged)
    def decks(self) -> list[dict]:
        """A property that can be used directly as a QML model."""
        return self.getDecks()

    @Slot(result="QVariantList")
    def getDecks(self) -> list[dict]:
        try:
            with self._connection() as connection:
                rows = connection.execute(
                    """
                    SELECT id, name, description, created_at
                    FROM decks
                    ORDER BY id
                    """
                ).fetchall()
            return [dict(row) for row in rows]
        except sqlite3.Error as error:
            self.errorOccurred.emit(f"Не удалось получить колоды: {error}")
            return []

    @Slot(str, str, result=int)
    def addDeck(self, name: str, description: str = "") -> int:
        """Add a deck and return its ID. Return -1 if the operation fails."""
        name = (name or "").strip()
        description = self._optional_text(description)

        if not name:
            self.errorOccurred.emit("Название колоды не может быть пустым.")
            return -1

        try:
            with self._connection() as connection:
                cursor = connection.execute(
                    "INSERT INTO decks (name, description) VALUES (?, ?)",
                    (name, description),
                )
                deck_id = int(cursor.lastrowid)
            self.decksChanged.emit()
            return deck_id
        except sqlite3.Error as error:
            self.errorOccurred.emit(f"Не удалось создать колоду: {error}")
            return -1

    @Slot(int, result=bool)
    def deleteDeck(self, deck_id: int) -> bool:
        """Delete a deck; SQLite cascades the deletion to its cards and reviews."""
        try:
            with self._connection() as connection:
                cursor = connection.execute("DELETE FROM decks WHERE id = ?", (deck_id,))
                deleted = cursor.rowcount > 0
            if deleted:
                self.decksChanged.emit()
                self.cardsChanged.emit(deck_id)
            return deleted
        except sqlite3.Error as error:
            self.errorOccurred.emit(f"Не удалось удалить колоду: {error}")
            return False

    # ------------------------------------------------------------------
    # Cards
    # ------------------------------------------------------------------

    @Slot(int, result="QVariantList")
    def getCards(self, deck_id: int) -> list[dict]:
        """Return all cards belonging to the selected deck."""
        try:
            with self._connection() as connection:
                rows = connection.execute(
                    """
                    SELECT
                        c.id,
                        c.deck_id,
                        c.word,
                        c.translation,
                        c.transcription,
                        c.image_path,
                        c.repetitions,
                        c.ease_factor,
                        c.interval,
                        c.next_review_at,
                        c.created_at,

                        EXISTS(
                            SELECT 1
                            FROM reviews AS r
                            WHERE r.card_id = c.id
                        ) AS has_reviews

                    FROM cards AS c
                    WHERE c.deck_id = ?
                    ORDER BY c.id
                    """,
                    (deck_id,),
                ).fetchall()

            return [dict(row) for row in rows]

        except sqlite3.Error as error:
            self.errorOccurred.emit(
                f"Не удалось получить карточки: {error}"
            )
            return []

    @Slot(int, result="QVariantMap")
    def getCard(self, card_id: int) -> dict:
        """Return one card as a map, or an empty map if it does not exist."""
        try:
            with self._connection() as connection:
                row = connection.execute(
                    """
                    SELECT id, deck_id, word, translation, transcription, image_path,
                           repetitions, ease_factor, interval, next_review_at, created_at,
                    EXISTS(
                        SELECT 1
                        FROM reviews AS r
                        WHERE cards.id = r.card_id
                        ) AS has_reviews
                    FROM cards
                    WHERE id = ?
                    """,
                    (card_id,),
                ).fetchone()
            return dict(row) if row is not None else {}
        except sqlite3.Error as error:
            self.errorOccurred.emit(f"Не удалось получить карточку: {error}")
            return {}

    @Slot(int, str, str, str, str, result=int)
    def addCard(
        self,
        deck_id: int,
        word: str,
        translation: str,
        transcription: str = "",
        image_path: str = "",
    ) -> int:
        """Add a card and return its ID. Return -1 if the operation fails."""
        word = (word or "").strip()
        translation = (translation or "").strip()
        transcription = self._optional_text(transcription)
        image_path = self._normalise_image_path(image_path)

        if not word:
            self.errorOccurred.emit("Поле «Слово» не может быть пустым.")
            return -1
        if not translation:
            self.errorOccurred.emit("Поле «Перевод» не может быть пустым.")
            return -1

        try:
            with self._connection() as connection:
                cursor = connection.execute(
                    """
                    INSERT INTO cards
                        (deck_id, word, translation, transcription, image_path)
                    VALUES (?, ?, ?, ?, ?)
                    """,
                    (deck_id, word, translation, transcription, image_path),
                )
                card_id = int(cursor.lastrowid)
            self.cardsChanged.emit(deck_id)
            return card_id
        except sqlite3.Error as error:
            self.errorOccurred.emit(f"Не удалось добавить карточку: {error}")
            return -1

    @Slot(int, str, str, str, str, result=bool)
    def updateCard(
        self,
        card_id: int,
        word: str,
        translation: str,
        transcription: str = "",
        image_path: str = "",
    ) -> bool:
        """Update card text/image fields without changing its review schedule."""
        word = (word or "").strip()
        translation = (translation or "").strip()
        transcription = self._optional_text(transcription)
        image_path = self._normalise_image_path(image_path)

        if not word or not translation:
            self.errorOccurred.emit("Слово и перевод не могут быть пустыми.")
            return False

        try:
            with self._connection() as connection:
                row = connection.execute(
                    "SELECT deck_id FROM cards WHERE id = ?", (card_id,)
                ).fetchone()
                if row is None:
                    return False

                connection.execute(
                    """
                    UPDATE cards
                    SET word = ?, translation = ?, transcription = ?, image_path = ?
                    WHERE id = ?
                    """,
                    (word, translation, transcription, image_path, card_id),
                )
                deck_id = int(row["deck_id"])
            self.cardsChanged.emit(deck_id)
            return True
        except sqlite3.Error as error:
            self.errorOccurred.emit(f"Не удалось изменить карточку: {error}")
            return False

    @Slot(int, result=bool)
    def deleteCard(self, card_id: int) -> bool:
        """Delete a card and its review history."""
        try:
            with self._connection() as connection:
                row = connection.execute(
                    "SELECT deck_id FROM cards WHERE id = ?", (card_id,)
                ).fetchone()
                if row is None:
                    return False
                deck_id = int(row["deck_id"])
                connection.execute("DELETE FROM cards WHERE id = ?", (card_id,))
            self.cardsChanged.emit(deck_id)
            self.reviewsChanged.emit(card_id)
            return True
        except sqlite3.Error as error:
            self.errorOccurred.emit(f"Не удалось удалить карточку: {error}")
            return False

    # ------------------------------------------------------------------
    # Review history and spaced-repetition state
    # ------------------------------------------------------------------

    @Slot(int, int, int, int, float, str, result=bool)
    def saveReview(
        self,
        card_id: int,
        quality: int,
        interval: int,
        repetitions: int,
        ease_factor: float,
        next_review_at: str,
    ) -> bool:
        """Save a review and the updated scheduling values for its card.

        The SM-2 calculation is expected to happen outside this class. Pass the
        resulting values here after the user has rated the card.
        """
        if not 0 <= quality <= 5:
            self.errorOccurred.emit("Оценка повторения должна быть от 0 до 5.")
            return False
        if interval < 0 or repetitions < 0 or ease_factor < 1.3:
            self.errorOccurred.emit("Переданы некорректные параметры повторения.")
            return False

        next_review_at = self._optional_text(next_review_at)

        try:
            with self._connection() as connection:
                row = connection.execute(
                    "SELECT deck_id FROM cards WHERE id = ?", (card_id,)
                ).fetchone()
                if row is None:
                    self.errorOccurred.emit("Карточка для сохранения повторения не найдена.")
                    return False

                connection.execute(
                    "INSERT INTO reviews (card_id, quality, interval) VALUES (?, ?, ?)",
                    (card_id, quality, interval),
                )
                connection.execute(
                    """
                    UPDATE cards
                    SET repetitions = ?, ease_factor = ?, interval = ?, next_review_at = ?
                    WHERE id = ?
                    """,
                    (repetitions, ease_factor, interval, next_review_at, card_id),
                )
                deck_id = int(row["deck_id"])

            self.cardsChanged.emit(deck_id)
            self.reviewsChanged.emit(card_id)
            return True
        except sqlite3.Error as error:
            self.errorOccurred.emit(f"Не удалось сохранить повторение: {error}")
            return False

    @Slot(int, result="QVariantList")
    def getReviewHistory(self, card_id: int) -> list[dict]:
        """Return the review history for one card, newest review first."""
        try:
            with self._connection() as connection:
                rows = connection.execute(
                    """
                    SELECT id, card_id, reviewed_at, quality, interval
                    FROM reviews
                    WHERE card_id = ?
                    ORDER BY id DESC
                    """,
                    (card_id,),
                ).fetchall()
            return [dict(row) for row in rows]
        except sqlite3.Error as error:
            self.errorOccurred.emit(f"Не удалось получить историю повторений: {error}")
            return []

    @Slot(int, result=int)
    def getNewCardsRemainingToday(self, daily_limit: int) -> int:
        try:
            with self._connection() as con:
                row = con.execute("""
                    SELECT COUNT(*) AS used
                    FROM (
                        SELECT card_id, MIN(reviewed_at) AS first_review
                        FROM reviews
                        GROUP BY card_id
                    )
                    WHERE date(first_review, 'localtime') =
                          date('now', 'localtime')
                """).fetchone()

                row2 = con.execute("""
                    SELECT COUNT(*) AS cards_count
                    FROM cards
                """).fetchone()

            used = int(row["used"] or 0)
            cards_count = int(row2["cards_count"] or 0)

            return max(0, min(int(daily_limit), cards_count) - used)

        except sqlite3.Error as exc:
            self.errorOccurred.emit(str(exc))
            return 0

    @Slot(int, result=int)
    def getReviewsRemainingToday(self, daily_limit: int) -> int:
        try:
            with self._connection() as connection:
                row = connection.execute(
                    """
                    SELECT COUNT(*) AS used
                    FROM reviews AS current_review
                    WHERE date(current_review.reviewed_at, 'localtime')
                          = date('now', 'localtime')
                      AND EXISTS (
                          SELECT 1
                          FROM reviews AS previous_review
                          WHERE previous_review.card_id =
                                current_review.card_id
                            AND previous_review.id < current_review.id
                      )
                    """
                ).fetchone()
            used = int(row["used"] or 0)
            return max(0, int(daily_limit) - used)
        except sqlite3.Error as error:
            self.errorOccurred.emit(
                f"Не удалось получить количество повторений: {error}"
            )
            return 0


    @Slot(result="QVariantMap")
    def getOverview(self) -> dict:
        """Return general statistics for all decks and cards."""
        try:
            with self._connection() as connection:
                row = connection.execute(
                    """
                    SELECT
                        (SELECT COUNT(*) FROM decks) AS total_decks,
                        (SELECT COUNT(*) FROM cards) AS total_cards,
                        (
                            SELECT COUNT(*)
                            FROM cards AS c
                            WHERE EXISTS (
                                SELECT 1
                                FROM reviews AS r
                                WHERE r.card_id = c.id
                            )
                        ) AS studied_cards,
                        (SELECT COUNT(*) FROM reviews) AS total_reviews,
                        (
                            SELECT COUNT(*)
                            FROM reviews
                            WHERE date(reviewed_at, 'localtime') = date('now', 'localtime')
                        ) AS reviews_today,
                        (
                            SELECT COUNT(*)
                            FROM cards
                            WHERE next_review_at IS NOT NULL
                              AND datetime(next_review_at) <= datetime('now')
                        ) AS due_cards,
                        (
                            SELECT COUNT(DISTINCT date(reviewed_at, 'localtime'))
                            FROM reviews
                        ) AS active_days
                    """
                ).fetchone()

            total_cards = int(row["total_cards"] or 0)
            studied_cards = int(row["studied_cards"] or 0)
            total_reviews = int(row["total_reviews"] or 0)
            active_days = int(row["active_days"] or 0)

            return {
                "totalDecks": int(row["total_decks"] or 0),
                "totalCards": total_cards,
                "studiedCards": studied_cards,
                "newCards": max(0, total_cards - studied_cards),
                "totalReviews": total_reviews,
                "reviewsToday": int(row["reviews_today"] or 0),
                "dueCards": int(row["due_cards"] or 0),
                "activeDays": active_days,
                "averageReviewsPerDay": (
                    round(total_reviews / active_days, 1) if active_days else 0.0
                ),
            }
        except sqlite3.Error as error:
            self.errorOccurred.emit(
                f"Не удалось загрузить общую статистику: {error}"
            )
            return {
                "totalDecks": 0,
                "totalCards": 0,
                "studiedCards": 0,
                "newCards": 0,
                "totalReviews": 0,
                "reviewsToday": 0,
                "dueCards": 0,
                "activeDays": 0,
                "averageReviewsPerDay": 0.0,
            }

    @Slot(int, result="QVariantList")
    def getDailyStats(self, days: int) -> list[dict]:
        """Return review counts for each day in the selected period."""
        days = max(1, min(int(days), 365))
        today = datetime.now().astimezone().date()
        first_day = today - timedelta(days=days - 1)

        try:
            with self._connection() as connection:
                rows = connection.execute(
                    """
                    SELECT
                        date(reviewed_at, 'localtime') AS review_day,
                        COUNT(*) AS reviews_count
                    FROM reviews
                    WHERE date(reviewed_at, 'localtime') BETWEEN ? AND ?
                    GROUP BY date(reviewed_at, 'localtime')
                    ORDER BY review_day
                    """,
                    (first_day.isoformat(), today.isoformat()),
                ).fetchall()

            counts_by_day = {
                row["review_day"]: int(row["reviews_count"] or 0)
                for row in rows
            }

            return [
                {
                    "day": (first_day + timedelta(days=offset)).isoformat(),
                    "label": (first_day + timedelta(days=offset)).strftime("%d.%m"),
                    "reviews": counts_by_day.get(
                        (first_day + timedelta(days=offset)).isoformat(), 0
                    ),
                }
                for offset in range(days)
            ]
        except sqlite3.Error as error:
            self.errorOccurred.emit(
                f"Не удалось загрузить статистику по дням: {error}"
            )
            return []

    @Slot(result="QVariantList")
    def getDeckStats(self) -> list[dict]:
        """Return the number of studied cards and reviews for every deck."""
        try:
            with self._connection() as connection:
                rows = connection.execute(
                    """
                    SELECT
                        d.id AS deck_id,
                        d.name AS deck_name,
                        COUNT(DISTINCT c.id) AS cards_count,
                        COUNT(DISTINCT CASE
                            WHEN r.id IS NOT NULL THEN c.id
                        END) AS studied_cards,
                        COUNT(r.id) AS reviews_count
                    FROM decks AS d
                    LEFT JOIN cards AS c ON c.deck_id = d.id
                    LEFT JOIN reviews AS r ON r.card_id = c.id
                    GROUP BY d.id, d.name
                    ORDER BY d.name COLLATE NOCASE
                    """
                ).fetchall()

            result = []
            for row in rows:
                cards_count = int(row["cards_count"] or 0)
                studied_cards = int(row["studied_cards"] or 0)
                result.append(
                    {
                        "deckId": int(row["deck_id"]),
                        "deckName": row["deck_name"],
                        "cardsCount": cards_count,
                        "studiedCards": studied_cards,
                        "reviewsCount": int(row["reviews_count"] or 0),
                        "progressPercent": (
                            round(studied_cards * 100 / cards_count)
                            if cards_count else 0
                        ),
                    }
                )
            return result
        except sqlite3.Error as error:
            self.errorOccurred.emit(
                f"Не удалось загрузить статистику по колодам: {error}"
            )
            return []

    @Slot(str, result="QVariantList")
    def getCardStats(self, search_text: str = "") -> list[dict]:
        """Return card progress; search by word, translation or deck name."""
        search_pattern = f"%{(search_text or '').strip()}%"

        try:
            with self._connection() as connection:
                rows = connection.execute(
                    """
                    SELECT
                        c.id AS card_id,
                        c.word,
                        c.translation,
                        d.name AS deck_name,
                        c.interval AS interval_days,
                        COUNT(r.id) AS reviews_count,
                        strftime('%d.%m.%Y', c.next_review_at, 'localtime')
                            AS next_review_label,
                        strftime('%d.%m.%Y', MAX(r.reviewed_at), 'localtime')
                            AS last_reviewed_label
                    FROM cards AS c
                    JOIN decks AS d ON d.id = c.deck_id
                    LEFT JOIN reviews AS r ON r.card_id = c.id
                    WHERE c.word LIKE ? COLLATE NOCASE
                       OR c.translation LIKE ? COLLATE NOCASE
                       OR d.name LIKE ? COLLATE NOCASE
                    GROUP BY
                        c.id, c.word, c.translation, d.name, c.interval,
                        c.next_review_at
                    ORDER BY
                        CASE WHEN MAX(r.reviewed_at) IS NULL THEN 1 ELSE 0 END,
                        MAX(r.reviewed_at) DESC,
                        c.word COLLATE NOCASE
                    LIMIT 200
                    """,
                    (search_pattern, search_pattern, search_pattern),
                ).fetchall()

            result = []
            for row in rows:
                result.append(
                    {
                        "cardId": int(row["card_id"]),
                        "word": row["word"],
                        "translation": row["translation"],
                        "deckName": row["deck_name"],
                        "intervalDays": int(row["interval_days"] or 0),
                        "reviewsCount": int(row["reviews_count"] or 0),
                        "lastReviewedLabel": row["last_reviewed_label"] or "—",
                        "nextReviewLabel": row["next_review_label"] or "—",
                    }
                )
            return result
        except sqlite3.Error as error:
            self.errorOccurred.emit(
                f"Не удалось загрузить статистику по карточкам: {error}"
            )
            return []
