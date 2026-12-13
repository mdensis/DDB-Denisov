# Govee Prism lamps on ESP32

Own controller for **Govee Prism** lamps (36 V, chip marked SM16825-class): an ESP32 drives the lamps directly, a web page at `http://prism.local` controls them from a phone. No Govee app or cloud.

*Русский — ниже.*

## Why not WLED
Stock WLED has an SM16825 profile, but Prism lamps expect an 11-byte header before the pixel data. Without it the colours are wrong (weak red) or newer lamps stay dark — see the [WLED forum thread](https://wled.discourse.group/t/wled-and-govee-prism-sm16825/15428). This firmware sends the header.

## Protocol (as used here)
- 800 kHz NRZ, ESP32 RMT at 20 MHz: T0H 300 ns / T0L 950 ns, T1H 750 ns / T1L 500 ns.
- Frame = 88-bit header `C8 00 00 D8 g g g g g 00 20` (g = channel current, ≤ 25 / 0x19) + **216 slots × 5 channels × 16 bit** (R, G, B, W, 5th).
- The first lamp starts at slot 18; each lamp is 3 slots (LEDs).
- Lamp wires: red +36 V, yellow DIN, blue GND.

## Hardware
- ESP32 DevKit (30 pin), GPIO16 → 220 Ω → DIN.
- 36 V PSU → LM2596HVS buck set to 5.0 V → ESP32 VIN. 36 V goes to the lamps directly.
- A 74AHCT125 level shifter (3.3 → 5 V) is shown in the wiring diagram. It is optional: on a short lead it works without it; add it (or put it at the lamps) if a long lead flickers.

![wiring](hardware/wiring.png)

Perfboard layout: [hardware/perfboard-layout.png](hardware/perfboard-layout.png). Printable case (OpenSCAD + STL, PETG): [case/](case/).

## Flashing
1. Arduino IDE, **esp32 core 3.x**, board *ESP32 Dev Module*.
2. Copy `firmware/prism_room/secrets.example.h` to `secrets.h` and fill in your Wi-Fi.
3. Set `NUM_LAMPS` in `prism_room.ino`. Keep `GAIN` ≤ 25.
4. First upload over USB. After that, over Wi-Fi: *Tools → Port → network port "prism"*.
5. Open `http://prism.local` (iPhone: Share → Add to Home Screen). If home Wi-Fi is not found in 15 s, the ESP32 starts its own network `PrismLab` / `12345678`, address `http://192.168.4.1`.

Modes: white light, colour, rainbow, colour flow, fireplace, breathing, off; sleep timer 15/30/60 min. Settings survive power-off.

---

## По-русски
Своя прошивка для ламп Govee Prism на ESP32 с веб-приложением `prism.local`. Обычный WLED эти лампы не тянет: им нужен заголовок 11 байт перед данными, прошивка его шлёт. Схема и раскладка — в `hardware/`, корпус — в `case/`. Пароль Wi-Fi — в `secrets.h` (копия `secrets.example.h`), в репозиторий он не попадает.

Use at your own risk: 36 V, check polarity, keep the channel current (`GAIN`) at or below 25.
