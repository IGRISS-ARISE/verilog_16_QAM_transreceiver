"""
Block 10 - Check and Plot 16-QAM Results
-----------------------------------------
Reads simulation results strictly from "D:/VIVADO/qam/":
  1. Compares received symbols and words against audio_16bit_golden.csv
  2. Plots the symmetric 16-QAM constellation diagram
  3. Compares original vs received reconstructed sine waveforms
  4. Saves received_audio.wav and plays the reconstructed audio

ALL files are strictly loaded from and saved to "D:/VIVADO/qam/".
"""

import os
import sys
import numpy as np
import matplotlib.pyplot as plt
from scipy.io import wavfile

try:
    import sounddevice as sd
except Exception:
    sd = None

# ==============================================================================
# DIRECTORY CONFIGURATION - STRICTLY D:/VIVADO/qam/
# ==============================================================================
BASE_DIR  = r"D:\VIVADO\qam"
GOLD_FILE = os.path.join(BASE_DIR, "audio_16bit_golden.csv")
TX_FILE   = os.path.join(BASE_DIR, "tx_symbols.csv")
RX_FILE   = os.path.join(BASE_DIR, "rx_symbols.csv")
RXA_FILE  = os.path.join(BASE_DIR, "rx_audio.csv")
ORIG_WAV  = os.path.join(BASE_DIR, "original_audio.wav")
RECV_WAV  = os.path.join(BASE_DIR, "received_audio.wav")
CONST_PNG = os.path.join(BASE_DIR, "constellation.png")
COMP_PNG  = os.path.join(BASE_DIR, "audio_compare.png")
FS        = 8000


def gray_to_bin(g):
    """2-bit Gray code to standard binary conversion."""
    return g ^ (g >> 1)


def main():
    print("=" * 60)
    print("16-QAM Result Analysis & Reconstruction Check")
    print(f"Working Directory : {BASE_DIR}")
    print("=" * 60)

    # Verify input files exist
    required_files = [GOLD_FILE, TX_FILE, RX_FILE, RXA_FILE]
    for rf in required_files:
        if not os.path.exists(rf):
            sys.exit(f"\nERROR: Missing required file '{rf}'.\nPlease run audio.py and the Vivado simulation first.")

    # Load simulation outputs and golden reference
    print(f"Loading files from {BASE_DIR}...")
    gold = np.loadtxt(GOLD_FILE, delimiter=",", skiprows=1, dtype=np.int64)
    tx   = np.loadtxt(TX_FILE, delimiter=",", skiprows=1, dtype=np.int64)
    rx   = np.loadtxt(RX_FILE, delimiter=",", skiprows=1, dtype=np.int64)
    rxa  = np.loadtxt(RXA_FILE, delimiter=",", skiprows=1, dtype=np.int64)

    n_sym  = min(len(tx), len(rx))
    n_word = len(rxa)
    tx, rx = tx[:n_sym], rx[:n_sym]

    # Reference mathematical values (4 symbols per 16-bit word)
    u16    = gold[:, 2]
    signed = gold[:, 1]

    k      = np.arange(n_sym)
    piece  = (u16[k // 4] >> (12 - 4 * (k % 4))) & 0xF
    exp_i  = 2 * gray_to_bin(piece >> 2) - 3
    exp_q  = 2 * gray_to_bin(piece & 0x3) - 3

    # Verification checks
    sym_bad   = np.count_nonzero(rx[:, 1] != piece)
    wire_bad  = np.count_nonzero((rx[:, 2] != exp_i) | (rx[:, 3] != exp_q))
    tx_bad    = np.count_nonzero(tx[:, 1] != piece)
    word_bad  = np.count_nonzero(rxa[:, 1] != u16[:n_word])
    audio_bad = np.count_nonzero(rxa[:, 2] != signed[:n_word])

    print("-" * 60)
    print(f"Total Symbols Checked      : {n_sym}")
    print(f"TX Codes Incorrect         : {tx_bad}")
    print(f"RX Demapped Codes Incorrect: {sym_bad}")
    print(f"Wire Constellation Errors  : {wire_bad}")
    print(f"Audio Samples Reconstructed: {n_word}")
    print(f"Reconstructed Words Bad    : {word_bad}")
    print(f"Reconstructed Audio Bad    : {audio_bad}")
    print("-" * 60)

    all_good = (tx_bad == sym_bad == wire_bad == word_bad == audio_bad == 0)
    if all_good:
        print("--> [PASS] 100% MATCH: 16-QAM Transmitter, Channel, Demapper, and Audio Reconstruction are flawless!")
    else:
        print("--> [FAIL] Mismatches detected. See counts above.")

    # Save audio files (native 16-bit PCM)
    original = signed[:n_word]
    received = rxa[:, 2]  # True demodulated 16-bit output from rx_word_builder

    wavfile.write(ORIG_WAV, FS, original.astype(np.int16))
    wavfile.write(RECV_WAV, FS, received.astype(np.int16))
    print(f"\nSaved Reconstructed Audio: {RECV_WAV}")
    print(f"Saved Original Reference : {ORIG_WAV}")

    # Plot 1: 16-QAM Constellation
    fig1, ax = plt.subplots(figsize=(7, 7))
    levels_i = np.array([-3, -1, 1, 3])
    levels_q = np.array([-3, -1, 1, 3])

    for x in (-2, 0, 2):
        ax.axvline(x, color="0.8", linestyle="--", linewidth=1)
    for y in (-2, 0, 2):
        ax.axhline(y, color="0.8", linestyle="--", linewidth=1)

    gi, gq = np.meshgrid(levels_i, levels_q)
    ax.scatter(gi, gq, s=260, facecolors="none", edgecolors="tab:blue", linewidths=1.2,
               label="Ideal 16-QAM Grid Spot", zorder=2)
    ax.scatter(rx[:, 2], rx[:, 3], s=18, color="tab:red", alpha=0.6,
               label=f"Received Wire Values ({n_sym} symbols)", zorder=3)

    code_at = {}
    for c, i, q in zip(rx[:, 1], rx[:, 2], rx[:, 3]):
        code_at.setdefault((int(i), int(q)), int(c))
    for (i, q), c in code_at.items():
        ax.annotate(f"{c:04b}", (i, q), textcoords="offset points",
                    xytext=(0, 13), ha="center", fontsize=8)

    ax.set_xlim(-4.5, 4.5)
    ax.set_ylim(-4.5, 4.5)
    ax.set_xticks(levels_i)
    ax.set_yticks(levels_q)
    ax.set_xlabel("In-Phase (I)")
    ax.set_ylabel("Quadrature (Q)")
    ax.set_title("16-QAM Constellation Diagram (Ideal Channel)")
    ax.set_aspect("equal")
    ax.legend(loc="upper center", bbox_to_anchor=(0.5, -0.08), ncol=2, fontsize=8)
    fig1.tight_layout()
    fig1.savefig(CONST_PNG, dpi=130)
    plt.close(fig1)
    print(f"Saved Constellation Plot : {CONST_PNG}")

    # Plot 2: Waveform Comparison
    t = np.arange(n_word) / FS
    zoom = min(200, n_word)

    fig2, axs = plt.subplots(3, 1, figsize=(10, 8))
    axs[0].plot(t, original, label="Original Input Sine", linewidth=1.5, color="tab:blue")
    axs[0].plot(t, received, "--", label="Reconstructed Sine", linewidth=1.2, color="tab:orange")
    axs[0].set_title("Full Signal: Original vs Reconstructed")
    axs[0].set_xlabel("Time (s)")
    axs[0].set_ylabel("16-bit Amplitude")
    axs[0].legend(loc="upper right")
    axs[0].grid(True, linestyle="--", alpha=0.5)

    axs[1].plot(np.arange(zoom), original[:zoom], "o-", label="Original", markersize=4, color="tab:blue")
    axs[1].plot(np.arange(zoom), received[:zoom], "x--", label="Reconstructed", markersize=5, color="tab:orange")
    axs[1].set_title(f"Zoomed Comparison (First {zoom} Samples)")
    axs[1].set_xlabel("Sample Index")
    axs[1].set_ylabel("16-bit Amplitude")
    axs[1].legend(loc="upper right")
    axs[1].grid(True, linestyle="--", alpha=0.5)

    axs[2].plot(t, received - original, color="tab:green")
    axs[2].set_title("Difference Error (Received - Original) [0 = Perfect Transmission]")
    axs[2].set_xlabel("Time (s)")
    axs[2].set_ylabel("Error")
    axs[2].set_ylim(-1, 1)
    axs[2].grid(True, linestyle="--", alpha=0.5)

    fig2.tight_layout()
    fig2.savefig(COMP_PNG, dpi=130)
    plt.close(fig2)
    print(f"Saved Comparison Plot    : {COMP_PNG}")

    # Play reconstructed audio
    if sd is not None:
        try:
            print("\nPlaying RECONSTRUCTED audio from 16-QAM receiver...")
            sd.play(received.astype(np.float32) / 32768.0, FS)
            sd.wait()
            print("Playback finished.")
        except Exception as e:
            print(f"Audio playback error: {e}")
    else:
        print("\n'sounddevice' not installed. Open 'received_audio.wav' to listen to the reconstructed tone.")


if __name__ == "__main__":
    main()
