`timescale 1ns/1ps

//------------------------------------------------------------------
// 16-QAM receiver top
//
//   rx_timing -> rx_slicer -> rx_demapper -> rx_word_builder
//
// Inputs : i_in, q_in = what comes out of the channel
// Outputs:
//   rx_code, rx_code_valid : the 4-bit code of each symbol
//   rx_word, rx_audio      : the rebuilt number (16-bit PCM audio)
//   rx_word_valid          : 1-clock pulse, the rebuilt number is complete
//------------------------------------------------------------------
module qam_rx_top #(
    parameter CLKS_PER_SYM = 128
)(
    input  wire               clk,
    input  wire               rst,
    input  wire signed [2:0]  i_in,
    input  wire signed [2:0]  q_in,

    output wire        [3:0]  rx_code,
    output wire               rx_code_valid,
    output wire        [15:0] rx_word,
    output wire signed [15:0] rx_audio,
    output wire               rx_word_valid
);

    // Block 7
    wire mid_tick, word_end;

    rx_timing #(
        .CLKS_PER_SYM (CLKS_PER_SYM),
        .SYMS_PER_WORD(4)
    ) u_timing (
        .clk(clk), .rst(rst),
        .mid_tick(mid_tick), .sym_idx(), .word_end(word_end)
    );

    // Block 8
    wire signed [2:0] i_dec;
    wire signed [2:0] q_dec;
    wire              dec_valid, dec_word_end;

    rx_slicer u_slicer (
        .clk(clk), .rst(rst),
        .mid_tick(mid_tick), .word_end(word_end),
        .i_in(i_in), .q_in(q_in),
        .i_dec(i_dec), .q_dec(q_dec),
        .dec_valid(dec_valid), .dec_word_end(dec_word_end)
    );

    // Block 9
    rx_demapper u_demap (
        .i_dec(i_dec), .q_dec(q_dec),
        .code(rx_code)
    );

    assign rx_code_valid = dec_valid;

    rx_word_builder u_builder (
        .clk(clk), .rst(rst),
        .code(rx_code), .code_valid(dec_valid), .word_end(dec_word_end),
        .word(rx_word), .audio(rx_audio), .word_valid(rx_word_valid)
    );

endmodule
