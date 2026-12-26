"""
Block 1 - Audio / Sine Wave Generator for 16-QAM Chain
-------------------------------------------------------
Generates a standard sine wave of user-defined frequency, quantizes it
to 16-bit signed PCM integers, and exports:
  1. D:/VIVADO/qam/audio_16bit.mem         (hex format for Verilog $readmemh)
  2. D:/VIVADO/qam/audio_16bit_golden.csv  (CSV reference for Python validation)
  3. D:/VIVADO/qam/audio_prep_plot.png     (plot of the test waveform)
  4. D:/VIVADO/qam/original_audio.wav      (clean input audio for comparison)

ALL files are strictly created and stored inside "D:/VIVADO/qam/".
"""

import os
import numpy as np
import matplotlib.pyplot as plt
from scipy.io import wavfile

try:
    import sounddevice as sd
except Exception:
    sd = None

# ==============================================================================
# USER CONFIGURATION - CHANGE SINE FREQUENCY & DURATION HERE
# ==============================================================================
SINE_FREQ = 440.0   # Frequency in Hertz (Hz)
                    # Examples to try:
                    #   261.63 -> Middle C (C4)
                    #   440.00 -> Concert A (A4) - standard tuning pitch 
                    #   523.25 -> C5
                    #   880.00 -> A5 (one octave higher)
                    #   1000.0 -> Standard 1 kHz test tone

DURATION  = 2.5     # Duration in seconds (1.0 s at 8 kHz = 8,000 samples)
FS_OUT    = 8000    # Sampling rate in Hz
BITS      = 16      # 16-bit quantization (4 symbols x 4 bits per sample in 16-QAM)

# ==============================================================================
# TARGET DIRECTORY: STRICTLY D:/VIVADO/qam/
# ==============================================================================
BASE_DIR  = r"D:\VIVADO\qam"
MEM_FILE  = os.path.join(BASE_DIR, "audio_16bit.mem")
CSV_FILE  = os.path.join(BASE_DIR, "audio_16bit_golden.csv")
PLOT_FILE = os.path.join(BASE_DIR, "audio_prep_plot.png")
ORIG_WAV  = os.path.join(BASE_DIR, "original_audio.wav")


# ==============================================================================
# REAL VOICE SIGNAL ANALYSIS (COMMENTED OUT AS REQUESTED)
# ==============================================================================
# To use real microphone voice or WAV file in the future, uncomment this block:
#
# REC_FS = 48000
# FALLBACK_WAV = os.path.join(BASE_DIR, "input.wav")
#
# def get_voice_audio():
#     """Records from microphone or loads input.wav."""
#     if sd is not None:
#         try:
#             print(f"Recording {DURATION} s from microphone...")
#             rec = sd.rec(int(DURATION * REC_FS), samplerate=REC_FS, channels=1, dtype="float32")
#             sd.wait()
#             return rec[:, 0].astype(np.float64), REC_FS
#         except Exception as e:
#             print("Mic recording failed:", e)
#     if os.path.exists(FALLBACK_WAV):
#         print(f"Loading {FALLBACK_WAV}")
#         fs, data = wavfile.read(FALLBACK_WAV)
#         if data.ndim > 1:
#             data = data.mean(axis=1)
#         if np.issubdtype(data.dtype, np.integer):
#             data = data / np.iinfo(data.dtype).max
#         return data.astype(np.float64), int(fs)
#     raise RuntimeError("No microphone or fallback input.wav found.")
# ==============================================================================


def generate_sine_wave(freq_hz, duration_s, fs):
    """
    Generates a standard pure sine wave of user-specified frequency.
    Amplitude is normalized to 90% peak scale to prevent clipping.
    """
    n_samples = int(duration_s * fs)
    t = np.arange(n_samples) / fs
    wave = 0.90 * np.sin(2.0 * np.pi * freq_hz * t)
    return wave, n_samples, t


def main():
    print("=" * 60)
    print("Generating Standard Sine Wave Test Signal (16-QAM)")
    print(f"  Frequency : {SINE_FREQ} Hz")
    print(f"  Duration  : {DURATION} seconds")
    print(f"  Rate      : {FS_OUT} samples/second")
    print(f"  Target Dir: {BASE_DIR}")
    print("=" * 60)

    # Step 1: Generate the standard sine wave
    wave, n, t = generate_sine_wave(SINE_FREQ, DURATION, FS_OUT)

    # Step 2: Quantize to 16-bit signed integer grid
    # 16-bit signed range: -32768 to +32767
    top = (2 ** (BITS - 1)) - 1     # +32767
    bottom = -(2 ** (BITS - 1))     # -32768
    q = np.clip(np.round(wave * top), bottom, top).astype(np.int32)

    # Step 3: Compute 16-bit unsigned representation (for hex export)
    # Negative numbers wrap around in 16-bit two's complement
    u = q & ((2 ** BITS) - 1)

    # Step 4: Write MEM file (hex lines for Verilog $readmemh)
    os.makedirs(BASE_DIR, exist_ok=True)
    with open(MEM_FILE, "w") as f:
        for val in u:
            f.write(f"{int(val):04X}\n")
    print(f"  -> Written MEM file : {MEM_FILE} ({n} lines)")

    # Step 5: Write golden reference CSV for validation
    np.savetxt(CSV_FILE,
               np.column_stack([np.arange(n), q, u]),
               fmt="%d", delimiter=",",
               header="index,signed_value,u16_value", comments="")
    print(f"  -> Written CSV file : {CSV_FILE}")

    # Step 6: Save reference audio WAV (native 16-bit PCM for listening)
    audio_16bit = q.astype(np.int16)
    wavfile.write(ORIG_WAV, FS_OUT, audio_16bit)
    print(f"  -> Written WAV file : {ORIG_WAV}")

    # Step 7: Verify round-trip read
    with open(MEM_FILE, "r") as f:
        back = np.array([int(line, 16) for line in f if line.strip()])
    back = np.where(back >= 2 ** (BITS - 1), back - (2 ** BITS), back)
    assert np.array_equal(back, q), "Error: MEM file contents do not match generated values!"
    print(f"  -> Verification     : OK (MEM file perfectly matches quantization)")

    # Step 8: Plot waveform and save figure
    fig, ax = plt.subplots(2, 1, figsize=(10, 6))
    ax[0].plot(t, wave, color="tab:blue")
    ax[0].set_title(f"Standard Sine Wave ({SINE_FREQ} Hz at {FS_OUT} Hz Sampling)")
    ax[0].set_xlabel("Time (seconds)")
    ax[0].set_ylabel("Normalized Amplitude (-1 to +1)")
    ax[0].grid(True, linestyle="--", alpha=0.6)

    # Zoom in to the first few cycles (e.g. 50 samples)
    zoom_n = min(100, n)
    ax[1].stem(np.arange(zoom_n), q[:zoom_n])
    ax[1].set_title(f"Zoomed Quantized Samples (First {zoom_n} 16-bit values sent to 16-QAM)")
    ax[1].set_xlabel("Sample Index")
    ax[1].set_ylabel("16-bit Signed Value")
    ax[1].grid(True, linestyle="--", alpha=0.6)

    plt.tight_layout()
    plt.savefig(PLOT_FILE, dpi=120)
    plt.close(fig)
    print(f"  -> Saved Plot       : {PLOT_FILE}")

    # Optional: play generated tone so user can hear what was sent
    if sd is not None:
        try:
            print(f"\nPlaying {DURATION}s sine tone ({SINE_FREQ} Hz)...")
            sd.play(audio_16bit.astype(np.float32) / 32768.0, FS_OUT)
            sd.wait()
        except Exception as e:
            print(f"Sound playback skipped: {e}")

    print("\n16-QAM sine wave preparation complete! You can now run the Vivado testbench.")


if __name__ == "__main__":
    main()
