# AGENTS.md

## Цель
GNU Radio flowgraph: **FM + RDS TX** на HackRF One (soapy). WAV-музыка + RDS (текст/тип) → `soapy_hackrf_sink`.
## Инструкция
- не делай лишних промежуточных вызовов, объединяй независимые вызовы инструментов в один шаг, в конце давай краткий итог текстом.
## Среда (Windows)
- Python-окружение: **radioconda** в `C:\ProgramData\radioconda` (base env, Python 3.12.9).
  - `python.exe`: `C:\ProgramData\radioconda\python.exe` (не в `Scripts`).
  - Пакеты: `C:\ProgramData\radioconda\python.exe -m pip install <pkg>`.
- GNU Radio (base env):
  - GUI: `C:\ProgramData\radioconda\Scripts\gnuradio-companion.exe`
  - Компилятор: `C:\ProgramData\radioconda\Scripts\grcc.exe` (валидация: `grcc.exe -o <tmpdir> file.grc`)
  - ⚠️ Для запуска GUI/GR-программ в `PATH` нужен `C:\ProgramData\radioconda\Library\bin` (GTK/GIO DLL). `conda activate` делает сам; при прямом запуске exe — добавьте вручную.

## RDS (gnuradio-rds 3.10.post20260104+g58facb6)
- Python-пакет **`rds`** (не `gnuradio.rds`): `import rds` → `rds.encoder`, `rds.decoder`, `rds.parser`, `rds.tag_to_msg`, `rds.rdsPanel`.
  - `C:\ProgramData\radioconda\Lib\site-packages\rds` (C-ядро `rds_python.cp312-win_amd64.pyd`).
- GRC-блоки `[RDS]`: `rds_encoder` (pty_locale, pty, ms, ps, af1, tp, pi_*, radiotext, max_latency), `rds_decoder`, `rds_parser`, `rds_tag_to_msg`, `rds_panel`.
- **`max_latency=104`** (не `-1`): `-1` ≈ 693 MB/s; `104` = 208 B/s при strobe 380k.
- `rds in` и `strobe` опциональны → encoder free-run'ит с вbuilt-params; `radiotext`/`pty`/`tp`/`ms`/`af1` редактируются прямо в GRC.

## FM-цепочка (`fm_rds_tx.grc`) — master 380 kHz
- WAV (44.1 kHz stereo, `source.wav`) → `rational_resampler_fff` (160/147 → 48 kHz) → `analog_fm_preemph` (48k, τ75 µs) ×2 (L, R) → `rational_resampler_fff` (48→380) → L+R / L−R.
- Поднесчастники: complex `sig_source_x` @19k; S²→38k (L−R), S³→57k (RDS); pilot = imag(S) @19k, RDS = imag(S³) @57k.
- RDS: `rds_encoder` → `diff_encoder_bb(2,DIFF_DIFF)` → `map_bb([1,2])` → `unpack_k_bits(2)` → `chunks_to_symbols([-1,1])` → RRC α1 (160×, ntaps 160·11, sym 2375) → ×57k → `rds_gain`.
- FM: `analog_frequency_modulator_fc` (sens = 2π·fm_max_dev/usrp_rate) → `rational_resampler_ccc` (380k→1MHz) → `soapy_hackrf_sink`.
- Gains: `usrp_rate=19e3*20`=380k, `rds_gain=2000/fm_max_dev`, `pilot_gain=0.1`, `input_gain=0.425`, `fm_max_dev=75e3`.
- **`freq` = 88.1 MHz** (GRC-переменная; `center_freq: freq * 1e6` — soapy ждёт Hz).
- Фидбек: FM-out → `rds_tag_to_msg` (complex, 1 вх.) → msg `strobe` → `rds_encoder.strobe`.
- ⚠️ `source.wav` = **44.1 kHz** (5 мин, stereo). Ресемплер 147/160 → 48 kHz. Для 48 kHz файла: decim=1, interp=1.

## Запуск
- `open_grc.ps1 [file.grc …]` — открыть в GRC (5-компонентный PATH + CONDA_PREFIX). По умолчанию `fm_rds_tx.grc`.
- `run_tx.ps1 [file.grc]` — `grcc` → запуск `.py` → **передача на HackRF**.
- Валидация без устройства: `make_test_variant.py` (soapy sink → file_sink) → `QT_QPA_PLATFORM=offscreen python test_fm_rds_run.py`.

## Устройство (HackRF One)
- Утилиты hackrf: `C:\hackrf-win-master` (по полному пути).
- Проверка 2026-11-21: прошивка `2026.01.3`, libhackrf `2024.02.1`.
- Внешний TCXO на `CLKIN`; внутренний кварц не является опорой, поправки ≈ -47 ppm не применять.
- Питание активной антенны через bias-tee разъёма HackRF.
- ⚠️ **По умолчанию только приём.** Передача FM (`soapy_hackrf_sink`, `hackrf_transfer -t`, `osmosdr.sink`, CW) — только после явного согласия пользователя, законного основания и безопасной нагрузки.

## Файлы проекта
- `fm_rds_tx.grc` — основной TX flowgraph (WAV + RDS → soapy_hackrf_sink).
- `source.wav` (44.1k stereo), `test.wav` (48k stereo), `test_mono.wav` (48k mono).
- `test_rds.py`, `test_rate.py`, `test_rates.py`, `test_subcarrier.py`, `test_tx_chain.py` — валидация цепочки.
- `make_test_variant.py`, `test_fm_rds_run.py` — запуск графа без устройства (file_sink).
- `open_grc.ps1`, `run_tx.ps1` — ланчеры.

## Смежный проект
- Рабочий проект: `E:\home\claude-projects\gnuradio` (`run.ps1`, `open_grc.ps1`, `run_lora.ps1`).
- `.env-lora` (Python 3.14.8) = **meshtastic** (LoRa), НЕ base — RDS/FM-передача делается в base radioconda.
