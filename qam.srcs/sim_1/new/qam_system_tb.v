`timescale 1ns/1ps

//------------------------------------------------------------------
// System testbench: TX -> ideal channel -> RX (16-QAM)
//
//  * makes the clock and presses reset
//  * checks the channel output is identical to the TX output
//  * checks every received symbol, bit and audio number
//  * writes three notebooks (CSV files) for the Python plots:
//
//      tx_symbols.csv : sym_index, code, i_level, q_level      (sent)
//      rx_symbols.csv : sym_index, code, i_wire,  q_wire       (seen)
//      rx_audio.csv   : word_index, word(16-bit), audio(16-bit) (rebuilt)
//
//  RUN_WORDS = 8000
//------------------------------------------------------------------
module tb_qam_system;

    localparam N         = 128;               // clocks per symbol (real value)
    localparam NUM_WORDS = 8000;              // numbers in the .mem file (1.0s sine wave at 8kHz)
    localparam RUN_WORDS = 8000;              // how many to send (full 1.0s tone for audible playback)
    localparam MEM_FILE  = "D:/VIVADO/qam/audio_16bit.mem";
    localparam TX_CSV    = "D:/VIVADO/qam/tx_symbols.csv";
    localparam RX_CSV    = "D:/VIVADO/qam/rx_symbols.csv";
    localparam AUDIO_CSV = "D:/VIVADO/qam/rx_audio.csv";

    reg clk = 0;
    reg rst = 1;
    reg sim_done = 0;
    always #5 begin
        if (!sim_done)
            clk = ~clk;                        // 100 MHz, stops when test completes
    end

    // ---------- transmitter ----------
    wire signed [2:0] tx_i;
    wire signed [2:0] tx_q;
    wire              new_sym;
    wire        [3:0] tx_code;

    qam_tx_top #(
        .CLKS_PER_SYM(N), .NUM_WORDS(NUM_WORDS), .MEM_FILE(MEM_FILE)
    ) u_tx (
        .clk(clk), .rst(rst),
        .i_out(tx_i), .q_out(tx_q),
        .new_sym(new_sym), .code_out(tx_code)
    );

    // ---------- channel ----------
    wire signed [2:0] ch_i;
    wire signed [2:0] ch_q;

    ideal_channel u_ch (
        .i_in(tx_i),  .q_in(tx_q),
        .i_out(ch_i), .q_out(ch_q)
    );

    // ---------- receiver ----------
    wire        [3:0]  rx_code;
    wire               rx_code_valid;
    wire        [15:0] rx_word;
    wire signed [15:0] rx_audio;
    wire               rx_word_valid;

    qam_rx_top #(.CLKS_PER_SYM(N)) u_rx (
        .clk(clk), .rst(rst),
        .i_in(ch_i), .q_in(ch_q),
        .rx_code(rx_code), .rx_code_valid(rx_code_valid),
        .rx_word(rx_word), .rx_audio(rx_audio), .rx_word_valid(rx_word_valid)
    );

    // ---------- reference list copy for checking ----------
    reg [15:0] ref_mem [0:NUM_WORDS-1];
    initial $readmemh(MEM_FILE, ref_mem);

    function integer ones4(input [3:0] x);       // counts the 1s in 4-bit symbol
        ones4 = x[0] + x[1] + x[2] + x[3];
    endfunction

    // ---------- notebooks ----------
    integer fdt = 0, fdr = 0, fda = 0;

    initial begin
        fdt = $fopen(TX_CSV, "w");
        fdr = $fopen(RX_CSV, "w");
        fda = $fopen(AUDIO_CSV, "w");
        if (fdt != 0) $fwrite(fdt, "sym_index,code,i_level,q_level\n");
        if (fdr != 0) $fwrite(fdr, "sym_index,code,i_wire,q_wire\n");
        if (fda != 0) $fwrite(fda, "word_index,word,audio\n");
    end

    integer nT = 0;          // symbols sent (logged)
    integer nC = 0;          // symbols received
    integer nW = 0;          // numbers received
    integer chErr   = 0;     // channel changed something
    integer symErr  = 0;     // symbols with a wrong code
    integer bitErr  = 0;     // wrong bits (out of 4 per symbol in 16-QAM)
    integer wordErr = 0;     // numbers rebuilt wrong

    always @(posedge clk) begin
        if (!rst) begin
            if (ch_i !== tx_i || ch_q !== tx_q)
                chErr = chErr + 1;

            if (new_sym && nT < RUN_WORDS * 4) begin
                if (fdt != 0) $fwrite(fdt, "%0d,%0d,%0d,%0d\n", nT, tx_code, ch_i, ch_q);
                nT = nT + 1;
            end

            // at rx_code_valid the wire still holds the symbol just looked at,
            // and tx_code is the code of that same symbol
            if (rx_code_valid && nC < RUN_WORDS * 4) begin
                if (fdr != 0) $fwrite(fdr, "%0d,%0d,%0d,%0d\n", nC, rx_code, ch_i, ch_q);
                if (rx_code !== tx_code) begin
                    symErr = symErr + 1;
                    bitErr = bitErr + ones4(rx_code ^ tx_code);
                end
                nC = nC + 1;
            end

            if (rx_word_valid && nW < RUN_WORDS) begin
                if (fda != 0) $fwrite(fda, "%0d,%0d,%0d\n", nW, rx_word, rx_audio);
                if (rx_word !== ref_mem[nW])
                    wordErr = wordErr + 1;
                nW = nW + 1;
            end
        end
    end

    initial begin
        #43 rst = 0;
        wait (nW >= RUN_WORDS);
        #(N * 10);
        sim_done = 1;
        if (fdt != 0) begin $fclose(fdt); fdt = 0; end
        if (fdr != 0) begin $fclose(fdr); fdr = 0; end
        if (fda != 0) begin $fclose(fda); fda = 0; end

        $display("Symbols sent / received : %0d / %0d", nT, nC);
        $display("Channel changes         : %0d", chErr);
        $display("Symbol errors           : %0d of %0d", symErr, nC);
        $display("Bit errors              : %0d of %0d", bitErr, nC * 4);
        $display("Number errors           : %0d of %0d", wordErr, nW);
        if (chErr == 0 && symErr == 0 && bitErr == 0 && wordErr == 0 && nT == nC)
            $display("PASS: everything sent was received exactly; notebooks written");
        else
            $display("FAIL: see the counts above");
        $finish;
    end

    initial begin                              // safety stop
        #(RUN_WORDS * 4 * N * 10 + 200000);
        if (!sim_done) begin
            $display("TIMEOUT");
            if (fdt != 0) begin $fclose(fdt); fdt = 0; end
            if (fdr != 0) begin $fclose(fdr); fdr = 0; end
            if (fda != 0) begin $fclose(fda); fda = 0; end
            $finish;
        end
    end

endmodule
