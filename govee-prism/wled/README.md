# WLED for Govee Prism

WLED v16.0.1 (classic ESP32) with the `govee_prism` usermod. WLED renders effects as usual; the usermod sends the Prism frame (11-byte header + 216 slots × 5 × 16 bit) to the lamps on its own pin. All WLED effects, palettes, presets and the WLED app work.

Firmware: [release «wled-prism»](https://github.com/mdensis/ddb-denisov/releases/tag/wled-prism) (built by GitHub Actions from this folder).

## Install
1. Flash stock **WLED 16.0.1, ESP32** from https://install.wled.me (Chrome, USB). Connect it to Wi-Fi.
2. In WLED: **Config → Security & Updates → Manual OTA update**, upload `WLED_v16.0.1_ESP32_Prism.bin`.

## Setup (important)
1. **Config → LED Preferences**, output 1:
   - type **SM16825 (RGB+WW+CW)**, colour order RGB;
   - GPIO **4** (any free pin, nothing is connected there). Stock WLED puts its output on GPIO16 — that pin must be freed for the lamps;
   - length = lamps × 3 (4 lamps → **12**);
   - turn the brightness limiter (ABL) off — current is set by `gain`.
   Save, reboot.
2. **Config → Usermods → GoveePrism**: `pin` 16 (lamp DIN), `slotOffset` 18, `gain` ≤ 25, `gamma` 1.7. If warm and cold white come out swapped, tick `swapWhites`.
3. Info page shows «GoveePrism: output on GPIO 16». «off / pin busy» means the pin is still used by an LED output.

## По-русски
1. Ставим обычный WLED 16.0.1 (ESP32) с install.wled.me, затем через «Manual OTA update» загружаем `.bin` из релиза.
2. LED Preferences: тип SM16825, GPIO 4 (пустой), длина 12, ограничитель тока выключить. Перезагрузить.
3. Usermods → GoveePrism: pin 16, gain не больше 25.
