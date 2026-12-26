`timescale 1ns/1ps

//------------------------------------------------------------------
// Timing strobe (RX)
//
//  Receiver side's oscilator in sync with the transmitter 
//  
//  mid_tick : 1-clock pulse, "look at the wire NOW"
//  sym_idx  : which piece of the audio number is being looked at (0,1,2)
//  word_end : pulse together with mid_tick when it is the LAST piece (2)
//
//  Where is "the middle"?
//  The TX shows each new symbol 2 clocks after its own timer starts
//  the symbol (1 clock to fetch the number + 1 clock to grab it).
//  So the symbol really sits on the wire from clock 2 to clock N+1.
//  Its true middle is at clock N/2 + 2, so SAMPLE_AT defaults to that.
//
//------------------------------------------------------------------
module rx_timing #(
    parameter CLKS_PER_SYM  = 128,
    parameter SYMS_PER_WORD = 4,
    parameter SAMPLE_AT     = CLKS_PER_SYM / 2 + 2   // which clock to look at
)(
    input  wire       clk,
    input  wire       rst,           // active high, same reset as TX
    output reg        mid_tick,
    output reg  [1:0] sym_idx,
    output reg        word_end
);

    reg [$clog2(CLKS_PER_SYM)-1:0] clk_cnt;     // 0 .. CLKS_PER_SYM-1

    always @(posedge clk) begin
        if (rst) begin
            // same starting point as the TX timer
            clk_cnt  <= CLKS_PER_SYM - 1;
            sym_idx  <= SYMS_PER_WORD - 1;
            mid_tick <= 1'b0;
            word_end <= 1'b0;
        end else begin
            mid_tick <= 1'b0;
            word_end <= 1'b0;

            // one clock BEFORE the look-clock, so the pulse is high
            // exactly during clock number SAMPLE_AT
            if (clk_cnt == SAMPLE_AT - 1) begin
                mid_tick <= 1'b1;
                word_end <= (sym_idx == SYMS_PER_WORD - 1);
            end

            if (clk_cnt == CLKS_PER_SYM - 1) begin
                clk_cnt <= 0;
                if (sym_idx == SYMS_PER_WORD - 1)
                    sym_idx <= 0;
                else
                    sym_idx <= sym_idx + 1'b1;
            end else begin
                clk_cnt <= clk_cnt + 1'b1;
            end
        end
    end

endmodule