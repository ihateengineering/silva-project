# Silva

Мобильное приложение для умной теплицы. Silva помогает новичкам учиться выращивать растения на практике: показывает данные теплицы, управляет устройствами и содержит справочник растений (Plant Wiki).

Стек: Flutter + Firebase (Authentication, Cloud Firestore).

## Команда
- Karina: разработка Plant Wiki, UI/UX дизайн
- Aidana: мобильное приложение
- Albina: backend (Firebase)
- Amina: симулятор и автоматика

## Структура проекта
- `lib/main.dart`: запуск приложения и подключение Firebase
- `lib/data/`: слой данных, единственное место с кодом Firebase
- `lib/screens/`: экраны приложения
- `lib/models/`, `lib/widgets/`, `lib/theme.dart`: модели, общие виджеты, стиль

## Как запустить
1. Установить Flutter и Android Studio, `flutter doctor` без ошибок.
2. Скачать проект и выполнить `flutter pub get`.
3. Создать свой проект в Firebase, включить Firestore и Authentication, выполнить `flutterfire configure`.
4. Запустить `flutter run`.
5. В приложении: Настройки, затем «Заполнить тестовыми данными».

## Ключи
Файлы `lib/firebase_options.dart`, `android/app/google-services.json` и `firebase.json` в репозиторий не добавляются (они в `.gitignore`). Каждый участник создаёт их у себя командой `flutterfire configure`.
