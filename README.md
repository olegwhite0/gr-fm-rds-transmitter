# FM + RDS TX — GNU Radio flowgraph for HackRF One

Broadcast FM audio + RDS (Radio Data Service) on a **HackRF One** using GNU Radio and `soapy`.

A WAV music file (44.1 kHz stereo) + editable RDS parameters (text, station type, frequency) are combined into an FM signal with RDS subcarrier (57 kHz) and transmitted at the user-set frequency (default 88.1 MHz).

## What's included

| File | Purpose |
|------|---------|
| `fm_rds_tx.grc` | Main flowgraph (open in GNU Radio Companion) |
| `open_grc.ps1` | Launch GRC with the flowgraph (Windows PowerShell) |
| `run_tx.ps1` | Compile + run headless TX on HackRF (Windows PowerShell) |
| `make_test_variant.py` | Generate a headless test variant (file_sink instead of soapy) |
| `README.md` | This file |

## System requirements

- **OS:** Windows 10/11 (PowerShell)
- **Python:** 3.12 (via [radioconda](https://github.com/ryanvolz/radioconda) or equivalent conda env)
- **GNU Radio:** 3.10+ (with `gnuradio-rds` extension)
- **HackRF One** with external TCXO (for TX)
- **soapy** (HackRF driver)

### Setup

1. Install **radioconda** (or create a conda env):
   ```bash
   conda create -n radioconda python=3.12 gnuradio soapy
   conda activate radioconda
   ```

2. Install **gnuradio-rds** (not in conda-forge, install from source):
   ```bash
   git clone https://github.com/ryanvolz/gnuradio-rds.git
   cd gnuradio-rds
   pip install -e .
   ```

3. Install **HackRF utilities** (for firmware/USB checks):
   ```bash
   # From https://github.com/hackrf/hackrf-win
   # Copy to C:\hackrf-win-master (or any path)
   ```

4. Place your **`source.wav`** (44.1 kHz stereo, ~5 min) in the project root.

### Run

**GUI (GNU Radio Companion):**
```powershell
.\open_grc.ps1
```
Open `fm_rds_tx.grc`, edit parameters in the right pane, click **Run**.

**Headless (CLI):**
```powershell
.\run_tx.ps1
```
Compiles with `grcc` and runs the flowgraph directly (transmits on HackRF).

> ⚠️ **TX is only safe and legal with explicit consent, legal basis, and a proper antenna load.**

### Test (no radio)

```powershell
# Compile
& "C:\ProgramData\radioconda\Scripts\grcc.exe" -o . fm_rds_tx.grc
# Generate test variant (file_sink instead of soapy)
& "C:\ProgramData\radioconda\python.exe" make_test_variant.py
# Run headless (offscreen Qt)
$env:QT_QPA_PLATFORM = "offscreen"
& "C:\ProgramData\radioconda\python.exe" -u test_fm_rds_run.py
```

Produces `fm_out_test.bin` (complex64 @ 8 MHz) — verify with `measure_quality.py`.

## Flowgraph overview

![FM + RDS TX flowgraph](flowgraph.png)

```
source.wav (44.1k stereo)
  └─→ rational_resampler (160/147) → 48 kHz
       └─→ analog_fm_preemph (τ=50 µs) ×2 (L, R)
            └─→ rational_resampler (380/48) → 380 kHz
                 ├─ L+R → peak_limiter (0.95) → FM mod → ccc (400/19) → 8 MHz → soapy_hackrf_sink
                 └─ L−R → low-pass → subcarrier (38 kHz)

sig_source_c @19 kHz (subcarrier)
  ├─→ imag → ×0.1 → pilot (19 kHz)
  └─→ ×S² → L−R path (38 kHz)

RDS chain:
  rds_encoder → diff_encoder → map → unpack → chunks_to_symbols
  → RRC filter (α=1, 160×) → ×57 kHz → ×rds_gain → L+R add

Feedback:
  FM output → rds_tag_to_msg → msg 'strobe' → rds_encoder
```

### RDS parameters (editable in GRC)

| Parameter | Default | Notes |
|-----------|---------|-------|
| `pty` | 14 | Program type (14 = "Info" / general) |
| `radiotext` | `GNU Radio <3` | 40-char RDS text |
| `af1` | 89.8 MHz | Affiliated station frequency |
| `ms` | True | Music Service flag |
| `ps` | `WDR 3` | Program ID |
| `tp` | True | Traffic/Program flag |
| `pi_country` | 7 | Country code |
| `pi_coverage` | 3 | Coverage |
| `pi_ref` | 147 | Reference |
| `pty_locale` | 0 | EU locale |
| `max_latency` | 104 | Encoder buffer (samples) |

### Signal levels (max quality)

| Component | Gain | Level (dB) |
|-----------|------|------------|
| Pilot (19 kHz) | 0.1 | −20 dB |
| RDS (57 kHz) | 6500/fm_max_dev ≈ 0.087 | −21.2 dB (target −22) |
| Audio | 0.425 | — |
| Peak limiter | threshold 0.95 | Prevents overmodulation |

### Custom block: Peak Limiter

The flowgraph includes one **custom embedded Python block** (`epy_block_0`) — a peak limiter using numpy `sliding_window_view`:
- Threshold: 0.95
- Lookahead: 64 samples
- Placed after the 4-input add, before the FM modulator
- Prevents overmodulation when L+R peaks exceed the threshold

Source is embedded in `fm_rds_tx.grc` under `_source_code` (search for `epy_block_0`).

## File structure

```
fm-rds-tx/
├── fm_rds_tx.grc          # Main flowgraph
├── open_grc.ps1           # GRC launcher
├── run_tx.ps1             # TX launcher (grcc + python)
├── make_test_variant.py   # Test patcher
├── README.md              # This file
├── environment.yml        # Conda environment
├── requirements.txt       # Python deps
├── .gitignore
└── source.wav             # Place your WAV here (44.1 kHz stereo)
```
