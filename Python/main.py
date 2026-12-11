import datetime
import sys

from PySide6.QtGui import QGuiApplication
from PySide6.QtQml import QQmlApplicationEngine
from PySide6.QtCore import QObject, Slot

#from autogen.settings import setup_qt_environment

from database import Database
import sm2
# Import here the Python files that define QML elements

from pathlib import Path

from settings import AppSettings


if __name__ == "__main__":
    app = QGuiApplication(sys.argv)

    # Настройки приложения
    app.setOrganizationName("MyAnki")
    app.setApplicationName("MyAnki")

    app_settings = AppSettings()

    # Создаём объект для работы с базой данных
    backend = Database()

    # Создаём QML-движок
    engine = QQmlApplicationEngine()

    # Передаём Python-объект в QML
    engine.rootContext().setContextProperty("backend", backend)
    engine.rootContext().setContextProperty("appSettings", app_settings)

    #project_path = Path(__file__).resolve().parent.parent
#
    #engine.addImportPath(str(project_path))
#
    #qml_path = project_path / "UntitledProjectContent" / "App.qml"
#
    #engine.load(str(qml_path))

    if Path(sys.argv[0]).suffix.lower() == ".exe":
        # Запуск собранного приложения
        project_path = Path(sys.argv[0]).resolve().parent
    else:
        # Запуск из исходного проекта
        project_path = Path(__file__).resolve().parent.parent

    # Путь к QML-интерфейсу
    qml_path = project_path / "UntitledProjectContent" / "App.qml"

    # Путь к QML-модулю
    engine.addImportPath(str(project_path))

    # Загружаем интерфейс
    if not qml_path.exists():
        raise FileNotFoundError(f"QML-файл не найден: {qml_path}")

    engine.load(str(qml_path))

    if not engine.rootObjects():
        sys.exit(-1)

    root = engine.rootObjects()[0]

    main_screen = root.findChild(QObject, "mainScreen")

    if main_screen is None:
        print("Не удалось найти mainScreen")
        sys.exit(-1)


    @Slot(int, int)
    def sm2_magic(card_id, quality):
        card = backend.getCard(card_id)
        #first_review = backend.ge
        result = sm2.process_review(
            quality,
            card["repetitions"],
            card["ease_factor"],
            card["interval"],
            card["has_reviews"]
        )
        print(result)
        backend.saveReview(card_id, quality, result["interval"], result["repetitions"], result["easiness"], str(datetime.datetime.utcnow() + datetime.timedelta(days=result["interval"])))

    main_screen.reviewRequested.connect(sm2_magic)

    sys.exit(app.exec())

    #sys.exit(main())
