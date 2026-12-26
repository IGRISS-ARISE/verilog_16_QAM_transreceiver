`timescale 1ns/1ps
//------------------------------------------------------------------
//  Word builder (16-QAM RX)
//
//  Collects four 4-bit pieces into the 16-bit audio number.
//
//  Every time code_valid pulses, the 16-bit register slides left by
//  4 places and the new piece drops in on the right. After 4 pieces
//  the FIRST piece sits on the far left, exactly like the TX cut it.
//
//  word_valid : 1-clock pulse, one clock after the 4th piece arrived
//               ("word / audio hold the complete number right now").
//
//  audio : the rebuilt number as native 16-bit signed PCM audio.
//------------------------------------------------------------------
module rx_word_builder (
    input  wire               clk,
    input  wire               rst,
    input  wire        [3:0]  code,         // from rx_demapper (4-bit symbol)
    input  wire               code_valid,   // from rx_slicer (dec_valid)
    input  wire               word_end,     // from rx_slicer (dec_word_end)

    output wire        [15:0] word,         // the 16-bit number
    output wire signed [15:0] audio,        // native 16-bit signed audio
    output reg                word_valid
);

    reg [15:0] shift;

    always @(posedge clk) begin
        if (rst) begin
            shift      <= 16'd0;
            word_valid <= 1'b0;
        end else begin
            word_valid <= 1'b0;
            if (code_valid) begin
                shift <= {shift[11:0], code};       // slide left 4, new piece in
                if (word_end)
                    word_valid <= 1'b1;             // that was the 4th piece
            end
        end
    end

    assign word  = shift;
    assign audio = shift;                           // native 16-bit signed PCM

endmodule
