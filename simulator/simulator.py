import os
import random
import time
from datetime import datetime, timezone
from pathlib import Path

from dotenv import load_dotenv
from supabase import Client, create_client

BASE_DIR = Path(__file__).resolve().parent
ROOT_ENV = BASE_DIR.parent / ".env"
SIM_ENV = BASE_DIR / ".env"

TICK_SECONDS = 10


def load_config() -> tuple[str, str, str, str]:
    load_dotenv(ROOT_ENV)
    load_dotenv(SIM_ENV)

    url = os.getenv("SUPABASE_URL", "").strip()
    key = os.getenv("SUPABASE_ANON_KEY", "").strip()
    email = os.getenv("SIM_EMAIL", "").strip()
    password = os.getenv("SIM_PASSWORD", "").strip()

    missing = [
        name
        for name, val in [
            ("SUPABASE_URL (../.env)", url),
            ("SUPABASE_ANON_KEY (../.env)", key),
            ("SIM_EMAIL (simulator/.env)", email),
            ("SIM_PASSWORD (simulator/.env)", password),
        ]
        if not val
    ]
    if missing:
        raise RuntimeError(f"Не заданы переменные окружения: {', '.join(missing)}")
    return url, key, email, password


def clamp(value: float, low: float, high: float) -> float:
    return max(low, min(high, value))


def main() -> None:
    url, key, email, password = load_config()
    client: Client = create_client(url, key)

    print(f"[INIT] Авторизация в Supabase как {email}...")
    auth_res = client.auth.sign_in_with_password(
        {"email": email, "password": password}
    )
    user = auth_res.user
    if user is None:
        raise RuntimeError("Не удалось авторизоваться в Supabase.")

    gh_res = (
        client.table("greenhouses")
        .select("id, name")
        .eq("user_id", user.id)
        .limit(1)
        .execute()
    )
    if not gh_res.data:
        raise RuntimeError(
            "У пользователя нет теплицы в таблице greenhouses. "
            "Сначала зарегистрируйтесь в приложении."
        )

    greenhouse_id = gh_res.data[0]["id"]
    greenhouse_name = gh_res.data[0].get("name", "Моя теплица")
    print(f"[OK] Теплица: {greenhouse_name} ({greenhouse_id})")

    # Загружаем стартовые показания
    sr_res = (
        client.table("sensor_readings")
        .select("air_temp, air_humidity, soil_moisture, light")
        .eq("greenhouse_id", greenhouse_id)
        .limit(1)
        .execute()
    )
    if sr_res.data:
        current = sr_res.data[0]
        air_temp = float(current.get("air_temp", 24.6))
        air_humidity = float(current.get("air_humidity", 68.0))
        soil_moisture = float(current.get("soil_moisture", 41.0))
        light_level = int(current.get("light", 400))
    else:
        air_temp = 24.6
        air_humidity = 68.0
        soil_moisture = 41.0
        light_level = 400

    print(f"[START] Симулятор запущен (интервал: {TICK_SECONDS} с). Ctrl+C для выхода.\n")

    try:
        while True:
            try:
                dev_res = (
                    client.table("devices")
                    .select("device_key, is_on")
                    .eq("greenhouse_id", greenhouse_id)
                    .execute()
                )
                states = {
                    row["device_key"]: bool(row["is_on"])
                    for row in (dev_res.data or [])
                }

                irrigation_on = states.get("irrigation", False)
                ventilation_on = states.get("ventilation", False)
                lighting_on = states.get("light", False) or states.get("lighting", False)

                # Полив: влажность почвы +2.5% за цикл (до 90%)
                if irrigation_on:
                    soil_moisture = clamp(soil_moisture + 2.5, 10.0, 90.0)
                else:
                    soil_moisture = clamp(
                        soil_moisture + random.uniform(-0.4, 0.2), 15.0, 85.0
                    )

                # Вентиляция: температура воздуха -0.7°C за цикл (до 18°C)
                if ventilation_on:
                    air_temp = clamp(air_temp - 0.7, 18.0, 45.0)
                    air_humidity = clamp(
                        air_humidity + random.uniform(-1.0, 0.3), 30.0, 95.0
                    )
                else:
                    air_temp = clamp(
                        air_temp + random.uniform(-0.2, 0.3), 18.0, 35.0
                    )
                    air_humidity = clamp(
                        air_humidity + random.uniform(-0.8, 0.8), 40.0, 85.0
                    )

                # Освещение: ~850–950 lx при включении
                if lighting_on:
                    light_level = random.randint(850, 950)
                else:
                    light_level = random.randint(250, 450)

                now_utc = datetime.now(timezone.utc)
                payload = {
                    "air_temp": round(air_temp, 1),
                    "air_humidity": round(air_humidity, 1),
                    "soil_moisture": round(soil_moisture, 1),
                    "light": int(light_level),
                    "updated_at": now_utc.isoformat(),
                }

                client.table("sensor_readings").update(payload).eq(
                    "greenhouse_id", greenhouse_id
                ).execute()

                ts = datetime.now().strftime("%H:%M:%S")
                active = [
                    name
                    for name, on in [
                        ("Полив", irrigation_on),
                        ("Вентиляция", ventilation_on),
                        ("Освещение", lighting_on),
                    ]
                    if on
                ]
                active_str = ", ".join(active) if active else "все выключены"
                print(
                    f"[{ts}] T={payload['air_temp']}°C | "
                    f"H={payload['air_humidity']}% | "
                    f"Soil={payload['soil_moisture']}% | "
                    f"Light={payload['light']} lx | "
                    f"Устройства: {active_str}"
                )
            except Exception as exc:
                ts = datetime.now().strftime("%H:%M:%S")
                print(f"[{ts}] [WARN] Ошибка цикла симуляции: {exc}")

            time.sleep(TICK_SECONDS)
    except KeyboardInterrupt:
        print("\n[STOP] Симулятор остановлен.")


if __name__ == "__main__":
    main()
