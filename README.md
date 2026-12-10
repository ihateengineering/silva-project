# Silva

Мобильное приложение для умной теплицы. **Silva** помогает владельцу теплицы отслеживать микроклимат в реальном времени, удалённо управлять оборудованием и пользоваться встроенным справочником растений (**Plant Wiki**).

**Стек:** Flutter + Supabase (Auth, PostgreSQL, Realtime, RLS) + Python Simulator.

---

## Команда и роли
- **Karina** — Plant Wiki developer, UI/UX designer
- **Aidana** — Mobile app developer
- **Albina** — Backend developer
- **Amina** — Simulator and automation developer

---

## Структура проекта
- `lib/main.dart` — точка входа, загрузка `.env`, инициализация Supabase и автопереключение `LoginScreen` / `AppShell` по `authStateChanges`.
- `lib/theme.dart` — цветовая палитра (`AppColors`) и тема Material 3 (`GolosText`).
- `lib/models/` — модели данных (`thresholds.dart`: параметры, единицы измерения, диапазоны `Range` и `Thresholds`).
- `lib/data/` — слой работы с данными (Supabase):
  - `auth_service.dart` — вход, регистрация, выход и создание стартовой теплицы;
  - `readings_repo.dart` — Realtime-стрим текущих показаний и история за день/неделю;
  - `devices_repo.dart` — Realtime-стрим устройств, переключение состояния и режима (`manual` / `auto`);
  - `settings_repo.dart` — чтение и обновление порогов культуры;
  - `wiki_repo.dart` — чтение справочника культур и статей;
  - `supabase_helpers.dart` — получение `greenhouse_id` текущего пользователя и парсинг дат.
- `lib/screens/` — экраны приложения (`login_screen.dart`, `app_shell.dart`, `home_screen.dart`, `control_screen.dart`, `wiki_screen.dart`, `crop_screen.dart`, `history_screen.dart`, `settings_screen.dart`, `alerts_screen.dart`).
- `lib/widgets/` — общие переиспользуемые виджеты (`common.dart`).
- `supabase/` — SQL-схема базы данных (`schema.sql`).
- `simulator/` — Python-симулятор датчиков и устройств теплицы (`simulator.py`).

---

## Схема базы данных Supabase и изоляция (RLS)
Все пользовательские таблицы защищены политиками **Row Level Security (`auth.uid() = user_id`)** — каждый аккаунт видит и изменяет только свою теплицу:
- `greenhouses` — теплицы пользователя (`id`, `user_id`, `name`, `created_at`).
- `sensor_readings` — текущие показания датчиков (`air_temp`, `air_humidity`, `soil_moisture`, `light`, `updated_at`), включён **Realtime**.
- `devices` — исполнительные устройства (`irrigation`, `ventilation`, `light`, `is_on`, `mode`, `updated_at`), включён **Realtime**.
- `readings_history` — история показаний за 7+ дней (`recorded_at` и 4 параметра).
- `settings` — режим работы (`is_auto_mode`), выбранная культура (`crop_id`, `stage`), пороги (`thresholds`), расписание и единицы измерения.

---

## Как развернуть и запустить проект

### 1. База данных (Supabase)
1. Создайте проект в [Supabase](https://supabase.com/).
2. Откройте **SQL Editor** в панели Supabase, вставьте содержимое [supabase/schema.sql](supabase/schema.sql) и выполните скрипт (**Run**).
3. Убедитесь, что в **Authentication → Providers → Email** включён вход по email и паролю.

### 2. Переменные окружения и мобильное приложение
1. Скопируйте `.env.example` в `.env` в корне проекта и укажите ключи вашего проекта Supabase:
   ```env
   SUPABASE_URL=https://<your-project-id>.supabase.co
   SUPABASE_ANON_KEY=<your-anon-key>
   ```
   *(Файлы `.env` и `simulator/.env` добавлены в `.gitignore` и не попадают в GitHub.)*
2. Установите зависимости и запустите приложение:
   ```bash
   flutter pub get
   flutter run
   ```
3. При первом запуске зарегистрируйте аккаунт во вкладке **Регистрация** — приложение автоматически создаст теплицу, начальные устройства, настройки и 7 дней истории.

### 3. Запуск симулятора (Python)
1. Перейдите в папку `simulator/` и создайте `simulator/.env` на основе `simulator/.env.example`:
   ```env
   SIM_EMAIL=farmer@example.com
   SIM_PASSWORD=your_password
   ```
2. Установите зависимости и запустите скрипт:
   ```bash
   cd simulator
   pip install -r requirements.txt
   python simulator.py
   ```
   Подробности описаны в [simulator/README_SIMULATOR.md](simulator/README_SIMULATOR.md).

### 4. Сборка APK (Android)
```bash
flutter build apk --release
```
Готовый файл появится по пути `build/app/outputs/flutter-apk/app-release.apk`.
