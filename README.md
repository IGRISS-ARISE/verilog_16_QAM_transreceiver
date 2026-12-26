# 16-QAM Modulator & Demodulator (Audio Transmission Chain)

An end-to-end digital baseband **16-QAM** transmitter, ideal channel, and receiver implemented in Verilog HDL (Vivado v2025.2) with Python scripts for audio/sine-wave test signal generation, bit-exact verification, constellation plotting, and audio reconstruction.

## System Architecture

```text
Python (audio.py / audio_prep.py)
   └─► audio_16bit.mem (16-bit signed PCM hex samples @ 8 kHz)
          │
          ▼
   ┌────────────────────────────────────────────────────────────┐
   │  qam_tx_top                                                │
   │  symbol_timing ─► tx_bit_grouper ─► constellation_mapper   │
   │                                           │                │
   │                                           ▼                │
   │                                        tx_hold             │
   └───────────────────────────┬────────────────────────────────┘
                               │ i_out, q_out ∈ {-3, -1, +1, +3}
                               ▼
                         ideal_channel
                               │ i_out, q_out
                               ▼
   ┌────────────────────────────────────────────────────────────┐
   │  qam_rx_top                                                │
   │  rx_timing ─► rx_slicer ─► rx_demapper ─► rx_word_builder  │
   └───────────────────────────┬────────────────────────────────┘
                               │ rx_word / rx_audio (16-bit PCM)
                               ▼
   tx_symbols.csv, rx_symbols.csv, rx_audio.csv ─► plot.py
                                                   ├─► constellation.png
                                                   ├─► audio_compare.png
                                                   └─► received_audio.wav
```

Each 16-bit PCM audio sample is split into **4 symbols** of **4 bits** (`2` bits In-Phase `I` + `2` bits Quadrature `Q`), Gray-mapped to a symmetric 4×4 constellation over levels `{-3, -1, +1, +3}`.

## Modeling Style

| Module | File | Modeling Style | Details |
| --- | --- | --- | --- |
| `qam_tx_top` (XPR top) | `qam.srcs/sources_1/new/qam_tx.v` | **Structural** | Connects `symbol_timing`, `tx_bit_grouper`, `constellation_mapper`, and `tx_hold`. |
| `symbol_timing` | `qam.srcs/sources_1/new/sym_timing.v` | **Behavioral** | Clock counter generating 1-cycle `sym_tick`, `sym_idx`, and `word_tick` strobes (`CLKS_PER_SYM = 128`, `SYMS_PER_WORD = 4`). |
| `tx_bit_grouper` | `qam.srcs/sources_1/new/tx_bit_grouper.v` | **Behavioral + Dataflow** | Loads hex samples with `$readmemh`, slices 16-bit words into 4-bit nibbles via `always @(*)`, and splits `{i_bits, q_bits}` via `assign`. |
| `constellation_mapper` | `qam.srcs/sources_1/new/constellation_mapper.v` | **Behavioral** | Combinational `always @(*)` `case` lookup mapping 2-bit Gray codes to signed 3-bit levels (`-3, -1, +1, +3`). |
| `tx_hold` | `qam.srcs/sources_1/new/tx_hold.v` | **Behavioral** | Synchronous sample-and-hold register keeping `i_out`, `q_out`, and `code_out` steady across each symbol interval. |
| `ideal_channel` | `qam.srcs/sources_1/new/ideal_channel.v` | **Dataflow** | Continuous `assign` pass-through (no noise, attenuation, or delay). |
| `qam_rx_top` | `qam.srcs/sources_1/new/qam_rx_top.v` | **Structural + Dataflow** | Connects `rx_timing`, `rx_slicer`, `rx_demapper`, and `rx_word_builder`, with `assign rx_code_valid = dec_valid;`. |
| `rx_timing` | `qam.srcs/sources_1/new/rx_timing.v` | **Behavioral** | Generates mid-symbol sampling strobe `mid_tick` (default `SAMPLE_AT = CLKS_PER_SYM / 2 + 2`) and `word_end`. |
| `rx_slicer` | `qam.srcs/sources_1/new/rx_slicer.v` | **Behavioral** | Synchronous sampler capturing `i_in`/`q_in` on `mid_tick`, followed by combinational 2D threshold slicers at `-2, 0, +2`. |
| `rx_demapper` | `qam.srcs/sources_1/new/rx_demapper.v` | **Behavioral + Dataflow** | Inverse Gray lookup via `always @(*)` `case` statements; combines bits with `assign code = {i_bits, q_bits};`. |
| `rx_word_builder` | `qam.srcs/sources_1/new/rx_word_builder.v` | **Behavioral + Dataflow** | Shifts four 4-bit symbols left into a 16-bit word on `code_valid`; outputs `word` and signed `audio` via `assign`. |
| `tb_qam_system` (sim top) | `qam.srcs/sim_1/new/qam_system_tb.v` | **Behavioral** (Testbench) | Connects TX → Ideal Channel → RX, verifies all symbols/bits/words against `ref_mem`, and writes CSV logs. |

*Note: Gate-level and switch-level modeling are not used in this project.*

## Gray Code Constellation Mapping

Both **I** and **Q** axes use the same symmetric 2-bit Gray mapping:

| 2-bit Gray Code | Constellation Level | RX Slicer Region |
| --- | --- | --- |
| `2'b00` | `-3` | `val < -2` |
| `2'b01` | `-1` | `-2 ≤ val < 0` |
| `2'b11` | `+1` | `0 ≤ val < +2` |
| `2'b10` | `+3` | `val ≥ +2` |

Each 4-bit symbol is encoded as `{i_bits, q_bits}`, so adjacent constellation points differ by only 1 bit.

## Verification Results

From the Vivado behavioral simulation of `tb_qam_system` (`RUN_WORDS = 8000`, `CLKS_PER_SYM = 128`, 100 MHz clock):

```text
Symbols sent / received : 32000 / 32000
Channel changes         : 0
Symbol errors           : 0 of 32000
Bit errors              : 0 of 128000
Number errors           : 0 of 8000
PASS: everything sent was received exactly; notebooks written
$finish called at time : 40960735 ns
```

### Generated Plots

![16-QAM Constellation](constellation.png)

![Original vs Reconstructed Audio](audio_compare.png)

## Project Structure

```text
qam/
├── qam.xpr
├── qam.srcs/
│   ├── sources_1/new/
│   │   ├── qam_tx.v
│   │   ├── sym_timing.v
│   │   ├── tx_bit_grouper.v
│   │   ├── constellation_mapper.v
│   │   ├── tx_hold.v
│   │   ├── ideal_channel.v
│   │   ├── qam_rx_top.v
│   │   ├── rx_timing.v
│   │   ├── rx_slicer.v
│   │   ├── rx_demapper.v
│   │   ├── rx_word_builder.v
│   │   └── audio_15bit.mem          # Legacy 15-bit data file (unused by 16-bit top)
│   └── sim_1/new/
│       ├── qam_system_tb.v
│       └── audio_15bit.mem          # Legacy 15-bit copy
├── audio.py                         # Generates 2.5 s (20,000-sample) 440 Hz sine wave
├── audio_prep.py                    # Generates 1.0 s (8,000-sample) 440 Hz sine wave
├── plot.py                          # Checks CSVs, exports WAVs, generates plots
├── audio_16bit.mem                  # Quantized 16-bit PCM hex input (20,000 lines)
├── audio_16bit_golden.csv           # Golden reference samples
├── tx_symbols.csv                   # Simulated TX symbols (32,000 rows)
├── rx_symbols.csv                   # Simulated RX symbols (32,000 rows)
├── rx_audio.csv                     # Reconstructed 16-bit PCM audio (8,000 rows)
├── original_audio.wav               # Reference 440 Hz tone
├── received_audio.wav               # Demodulated/reconstructed tone
├── audio_prep_plot.png              # Input sine waveform plot
├── constellation.png                # 16-QAM constellation diagram
├── audio_compare.png                # Original vs reconstructed waveform + error plot
├── 16QAM_Modulator_Demodulator.pptx # Presentation deck
├── .gitignore
└── README.md
```

## Tool & Target Info

- **EDA Tool:** AMD Xilinx Vivado v2025.2 (64-bit)
- **Target Part:** `xc7a12ticsg325-1L`
- **Timescale:** `1ns / 1ps`
- **Python Dependencies (for helper scripts):** `numpy`, `matplotlib`, `scipy` (optional: `sounddevice` for audio playback)

## How to Run

1. **Generate test signal (optional — `audio_16bit.mem` is already included):**
   ```bash
   python audio_prep.py
   ```
   *(Or `python audio.py` for a 2.5 s tone.)*
2. **Simulate in Vivado:**
   - Open `qam.xpr` in Vivado.
   - Click **Run Simulation → Run Behavioral Simulation** (`tb_qam_system`).
   - Wait for completion (~40.96 ms simulated time) to regenerate `tx_symbols.csv`, `rx_symbols.csv`, and `rx_audio.csv`.
3. **Analyze and plot results:**
   ```bash
   python plot.py
   ```

## Code Notes

- **Hardcoded paths:** `qam_system_tb.v`, `audio_prep.py`, `audio.py`, and `plot.py` reference `D:/VIVADO/qam/`. Update those paths if cloning the project to a different location.
- **Sample count mismatch warning:** `audio.py` generates `20,000` samples (`DURATION = 2.5` s), while `tb_qam_system` sets `NUM_WORDS = 8000` (`RUN_WORDS = 8000`). Vivado simulates the first 8,000 samples cleanly and prints `WARNING: Too many words specified in data file`. Running `audio_prep.py` (`DURATION = 1.0` s) produces exactly 8,000 samples.
- **`rx_demapper.v`:** The `case (i_dec)` / `case (q_dec)` blocks omit a `default:` branch. Adding a `default:` assignment is recommended if synthesizing standalone to avoid inferred latches.
- **`rx_timing.v` comments:** Inline comments mention 3 symbols `(0,1,2)` from an earlier 15-bit revision, while the actual parameters use `SYMS_PER_WORD = 4` (indices `0`–`3`) for 16-bit audio.
