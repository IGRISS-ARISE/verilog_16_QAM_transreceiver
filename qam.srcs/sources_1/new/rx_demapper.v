`timescale 1ns/1ps
//------------------------------------------------------------------
//  Demapper (16-QAM RX)
//
//  The TX menu read BACKWARDS: decided grid level -> 4-bit code.
//  Pure lookup, no clock.
//
//     I menu                      Q menu
//     -3 -> 00    +1 -> 11        -3 -> 00    +1 -> 11
//     -1 -> 01    +3 -> 10        -1 -> 01    +3 -> 10
//
//  code = {i_bits, q_bits}  (2 bits + 2 bits = 4 bits)
//------------------------------------------------------------------
module rx_demapper (
    input  wire signed [2:0] i_dec,
    input  wire signed [2:0] q_dec,
    output wire        [3:0] code
);

    reg [1:0] i_bits;
    reg [1:0] q_bits;

    always @(*) begin
        case (i_dec)
            -3'sd3:  i_bits = 2'b00;
            -3'sd1:  i_bits = 2'b01;
             3'sd1:  i_bits = 2'b11;
             3'sd3:  i_bits = 2'b10;
        endcase
    end

    always @(*) begin
        case (q_dec)
            -3'sd3:  q_bits = 2'b00;
            -3'sd1:  q_bits = 2'b01;
             3'sd1:  q_bits = 2'b11;
             3'sd3:  q_bits = 2'b10;
        endcase
    end

    assign code = {i_bits, q_bits};

endmodule
