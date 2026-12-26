`timescale 1ns/1ps
//------------------------------------------------------------------
// Block 6 - Ideal channel (16-QAM)
//
//  A plain wire: what goes in comes out, instantly, unchanged.
//  No noise, no delay, no weakening.
//------------------------------------------------------------------
module ideal_channel (
    input  wire signed [2:0] i_in,
    input  wire signed [2:0] q_in,
    output wire signed [2:0] i_out,
    output wire signed [2:0] q_out
);

    assign i_out = i_in;
    assign q_out = q_in;

endmodule
