`timescale 1ns/1ps
//------------------------------------------------------------------
// Sample and hold (16-QAM TX)
//
//  Grabs the grid position when sym_valid pulses, then keeps holding
//  it steady until the next grab. So I and Q stay still for the whole
//  symbol (CLKS_PER_SYM clocks).
//
//------------------------------------------------------------------
module tx_hold (
    input  wire              clk,
    input  wire              rst,
    input  wire              sym_valid,     // "grab now"
    input  wire signed [2:0] i_level_in,
    input  wire signed [2:0] q_level_in,
    input  wire        [3:0] code_in,       // {i_bits, q_bits} (4 bits)

    output reg  signed [2:0] i_out,
    output reg  signed [2:0] q_out,
    output reg         [3:0] code_out,
    output reg               new_sym
);

    always @(posedge clk) begin
        if (rst) begin
            i_out    <= 3'sd0;
            q_out    <= 3'sd0;
            code_out <= 4'd0;
            new_sym  <= 1'b0;
        end else begin
            new_sym <= sym_valid;           // pulse lines up with the new values

            if (sym_valid) begin            // grab
                i_out    <= i_level_in;
                q_out    <= q_level_in;
                code_out <= code_in;
            end                             // otherwise: keep holding
        end
    end

endmodule
