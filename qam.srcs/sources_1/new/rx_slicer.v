`timescale 1ns/1ps
//------------------------------------------------------------------
//  Sampler + 2D slicers (16-QAM RX)
//
//  1. SAMPLER: grabs I and Q off the wire when mid_tick pulses and
//     holds them.
//  2. SLICERS: snap each held value to the nearest grid level using
//     dividing lines halfway between levels:
//
//        I lines : -2, 0, +2  -> levels -3 -1 +1 +3
//        Q lines : -2, 0, +2  -> levels -3 -1 +1 +3 (symmetric 16-QAM!)
//------------------------------------------------------------------
module rx_slicer (
    input  wire              clk,
    input  wire              rst,
    input  wire              mid_tick,      // from rx_timing
    input  wire              word_end,      // from rx_timing
    input  wire signed [2:0] i_in,          // from the channel
    input  wire signed [2:0] q_in,          // from the channel

    output reg  signed [2:0] i_dec,         // decided column level
    output reg  signed [2:0] q_dec,         // decided row level
    output reg               dec_valid,
    output reg               dec_word_end
);

    // ---------- sampler ----------
    reg signed [2:0] i_s;
    reg signed [2:0] q_s;

    always @(posedge clk) begin
        if (rst) begin
            i_s          <= 3'sd0;
            q_s          <= 3'sd0;
            dec_valid    <= 1'b0;
            dec_word_end <= 1'b0;
        end else begin
            dec_valid    <= mid_tick;       // decisions are ready next clock
            dec_word_end <= word_end;
            if (mid_tick) begin             // grab
                i_s <= i_in;
                q_s <= q_in;
            end
        end
    end

    // ---------- I slicer: 3 lines, 4 columns ----------
    always @(*) begin
        if      (i_s < -3'sd2) i_dec = -3'sd3;
        else if (i_s <  3'sd0) i_dec = -3'sd1;
        else if (i_s <  3'sd2) i_dec =  3'sd1;
        else                   i_dec =  3'sd3;
    end

    // ---------- Q slicer: 3 lines, 4 rows (symmetric with I) ----------
    always @(*) begin
        if      (q_s < -3'sd2) q_dec = -3'sd3;
        else if (q_s <  3'sd0) q_dec = -3'sd1;
        else if (q_s <  3'sd2) q_dec =  3'sd1;
        else                   q_dec =  3'sd3;
    end

endmodule
