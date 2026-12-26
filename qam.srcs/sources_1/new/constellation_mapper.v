`timescale 1ns/1ps
//------------------------------------------------------------------
//  Gray order: neighbours on the grid differ by only ONE bit.
//
//     I menu (4 columns)          Q menu (4 rows)
//     00 -> -3                    00 -> -3
//     01 -> -1                    01 -> -1
//     11 -> +1                    11 -> +1
//     10 -> +3                    10 -> +3
//
//------------------------------------------------------------------
module constellation_mapper (
    input  wire [1:0]        i_bits,
    input  wire [1:0]        q_bits,
    output reg signed [2:0]  i_level,
    output reg signed [2:0]  q_level
);

    // ---- column menu (I) ----
    always @(*) begin
        case (i_bits)
            2'b00:   i_level = -3'sd3;
            2'b01:   i_level = -3'sd1;
            2'b11:   i_level =  3'sd1;
            2'b10:   i_level =  3'sd3;
            default: i_level =  3'sd0;   // only if input is unknown (x)
        endcase
    end

    // ---- row menu (Q) ----
    always @(*) begin
        case (q_bits)
            2'b00:   q_level = -3'sd3;
            2'b01:   q_level = -3'sd1;
            2'b11:   q_level =  3'sd1;
            2'b10:   q_level =  3'sd3;
            default: q_level =  3'sd0;   // only if input is unknown (x)
        endcase
    end

endmodule
