`timescale 1ns/1ps

module tx_bit_grouper #(
        parameter NUM_WORDS = 8000,                // numbers in the .mem file
        parameter MEM_FILE  = "audio_16bit.mem"
    )(
        input  wire        clk,
        input  wire        rst, 
        input  wire        sym_tick,    // from symbol_timing
        input  wire [1:0]  sym_idx,     // from symbol_timing (0,1,2,3)
        input  wire        word_tick,   // from symbol_timing
    
        output reg  [15:0] word,        // the 16-bit audio number being sent
        output wire [1:0]  i_bits,      // column bits
        output wire [1:0]  q_bits,      // row bits (2 bits in 16-QAM)
        output reg         sym_valid    // "bits are ready now read its"
    );

    // ---------- the audio list ----------
    reg [15:0] mem [0:NUM_WORDS-1];
    initial $readmemh(MEM_FILE, mem);

    reg [$clog2(NUM_WORDS)-1:0] addr;          // the "finger" on the list

    always @(posedge clk) begin
        if (rst) begin
            addr <= 0;
            word <= 16'd0;
        end else if (word_tick) begin
            word <= mem[addr];                 // grab the next number
            if (addr == NUM_WORDS - 1)
                addr <= 0;                     // end of list -> start over
            else
                addr <= addr + 1'b1;           // move finger down one line
        end
    end

    // ---------- "ready" flag: one clock after sym_tick ----------
    always @(posedge clk) begin
        if (rst) sym_valid <= 1'b0;
        else     sym_valid <= sym_tick;
    end

    // ---------- cut the number into 4-bit pieces ----------
    reg [3:0] piece;
    always @(*) begin
        case (sym_idx)
            2'd0:    piece = word[15:12];
            2'd1:    piece = word[11:8];
            2'd2:    piece = word[7:4];
            default: piece = word[3:0];
        endcase
    end

    // ---------- split the piece: 2 bits I + 2 bits Q ----------
    assign i_bits = piece[3:2];
    assign q_bits = piece[1:0];

endmodule
