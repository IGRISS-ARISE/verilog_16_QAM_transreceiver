`timescale 1ns/1ps
//------------------------------------------------------------------
// 16-QAM transmitter top joins the previous blocks together
//
//   symbol_timing -> tx_bit_grouper -> constellation_mapper -> tx_hold
//
// Outputs:
//   i_out, q_out : the steady grid position (this is what goes
//                  across the channel)
//   new_sym      : 1-clock pulse when a new symbol appears
//   code_out     : the 4-bit code that was sent (for checking only)
//------------------------------------------------------------------
module qam_tx_top #(
    parameter CLKS_PER_SYM = 128,
    parameter NUM_WORDS    = 8000,
    parameter MEM_FILE     = "audio_16bit.mem"
)(
    input  wire              clk,
    input  wire              rst,

    output wire signed [2:0] i_out,
    output wire signed [2:0] q_out,
    output wire              new_sym,
    output wire        [3:0] code_out
);

    // Block 2
    wire        sym_tick, word_tick;
    wire [1:0]  sym_idx;

    symbol_timing #(
        .CLKS_PER_SYM (CLKS_PER_SYM),
        .SYMS_PER_WORD(4)
    ) u_timing (
        .clk(clk), .rst(rst),
        .sym_tick(sym_tick), .sym_idx(sym_idx), .word_tick(word_tick)
    );

    // Block 3
    wire [15:0] word;
    wire [1:0]  i_bits;
    wire [1:0]  q_bits;
    wire        sym_valid;

    tx_bit_grouper #(
        .NUM_WORDS(NUM_WORDS),
        .MEM_FILE (MEM_FILE)
    ) u_grouper (
        .clk(clk), .rst(rst),
        .sym_tick(sym_tick), .sym_idx(sym_idx), .word_tick(word_tick),
        .word(word), .i_bits(i_bits), .q_bits(q_bits), .sym_valid(sym_valid)
    );

    // Block 4
    wire signed [2:0] i_level;
    wire signed [2:0] q_level;

    constellation_mapper u_mapper (
        .i_bits(i_bits), .q_bits(q_bits),
        .i_level(i_level), .q_level(q_level)
    );

    // Block 5
    tx_hold u_hold (
        .clk(clk), .rst(rst),
        .sym_valid(sym_valid),
        .i_level_in(i_level), .q_level_in(q_level),
        .code_in({i_bits, q_bits}),
        .i_out(i_out), .q_out(q_out),
        .code_out(code_out), .new_sym(new_sym)
    );

endmodule
