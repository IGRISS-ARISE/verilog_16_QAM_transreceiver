`timescale 1ns/1ps

module symbol_timing #(
    parameter CLKS_PER_SYM  = 128,   // fast clocks in one symbol
    parameter SYMS_PER_WORD = 4      // 16-bit audio number = 4 x 4 bits (16-QAM)
)(
    input  wire       clk,           // 100MHz
    input  wire       rst,           // active high
    output reg        sym_tick,      // high for every 128 clock_cycles
    output reg  [1:0] sym_idx,       // counts how many words are and which one is being sent 
    output reg        word_tick      // valid signal saying one word sent 
);

    // counts 0 .. CLKS_PER_SYM-1
    reg [$clog2(CLKS_PER_SYM)-1:0] clk_cnt;

    always @(posedge clk) begin
        if (rst) begin
            // start "one step before the beginning" so the first
            // clock after reset starts symbol 0 with a tick
            clk_cnt   <= CLKS_PER_SYM - 1;
            sym_idx   <= SYMS_PER_WORD - 1;
            sym_tick  <= 1'b0;
            word_tick <= 1'b0;
        end else begin
            // pulses last only one clock unless set again below
            sym_tick  <= 1'b0;
            word_tick <= 1'b0;

            if (clk_cnt == CLKS_PER_SYM - 1) begin
                // end of a symbol -> next symbol starts
                clk_cnt  <= 0;                // 128 clcock cycle over
                 // high every 128 clock cycles representing to load new data, instead of counting 128 clock cycles in every module the other modules sees this one flash 
                sym_tick <= 1'b1;            
                if (sym_idx == SYMS_PER_WORD - 1) begin
                    sym_idx   <= 0;         // new audio number
                    word_tick <= 1'b1;
                end else begin
                    sym_idx   <= sym_idx + 1'b1;
                end
            end else begin
                clk_cnt <= clk_cnt + 1'b1;
            end
        end
    end

endmodule