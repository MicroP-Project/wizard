// Jessica Li & Ellen Yu  |  jesli@g.hmc.edu & ellyu@g.hmc.edu  |  12/09/2026
// Testbench for the spram_datapath module
// Writes a few sprite words into the SPRAM, reads them back the same way spram_controller does
// (address on one clock, staging flop enable on the next), then commits with fully_loaded_en.
// NOTE: SP256K is a Lattice primitive, so compile with the Radiant iCE40UP simulation library.

`timescale 1 ns/1 ns

module spram_datapath_tb();
	logic        clk, nrst;
	logic        init_we;
	logic [13:0] addr;
	logic [15:0] data_in;
	logic        fully_loaded_en;
	logic [6:0]  pixel_ff_en;
	logic [7:0]  face_ff_en;
	logic [2:0]  score_tens_row, score_ones_row, life_ones_row;
	logic [15:0] arrow_row_bits, ghost_row_bits;
	logic [19:0] cat_row_bits;
	logic [63:0] face_top_bits, face_bot_bits;

	spram_datapath dut(.clk, .nrst, .init_we, .addr, .data_in, .fully_loaded_en, .pixel_ff_en, .face_ff_en,
	                   .score_tens_row, .score_ones_row, .life_ones_row, .arrow_row_bits, .ghost_row_bits,
	                   .cat_row_bits, .face_top_bits, .face_bot_bits);

	// generate clock (10 ns period)
	always begin
		clk = 0; #5;
		clk = 1; #5;
	end

	initial begin
		init_we = 0; addr = 14'd0; data_in = 16'd0;
		fully_loaded_en = 0; pixel_ff_en = 7'd0; face_ff_en = 8'd0;
		nrst = 0; #22 nrst = 1;

		// check outputs: all sprite rows cleared by reset
		assert (score_tens_row == 3'd0 && arrow_row_bits == 16'd0 && face_top_bits == 64'd0) $display("PASSED! outputs cleared after reset at time %0t", $time);
			else $error("FAILED! outputs should be 0 after reset at time %0t", $time);

		// ---------------- write sprite words (like S1_INIT) ----------------
		init_we = 1;
		addr = 14'h003; data_in = 16'h0005; #10;   // a digit row: 101
		addr = 14'h050; data_in = 16'hABCD; #10;   // an arrow row
		addr = 14'h101; data_in = 16'h1234; #10;   // a ghost row (h = 1)
		addr = 14'h200; data_in = 16'h8001; #10;   // face row 0, q0
		init_we = 0;

		// ---------------- read them back (like S2_READ) ----------------
		addr = 14'h003;           #10;  // SPRAM read takes one clock
		pixel_ff_en = 7'b0000001; #10;  // capture into tens stage
		pixel_ff_en = 7'b0;
		addr = 14'h050;           #10;
		pixel_ff_en = 7'b0001000; #10;  // capture into arrow stage
		pixel_ff_en = 7'b0;
		addr = 14'h101;           #10;
		pixel_ff_en = 7'b0010000; #10;  // capture into ghost stage
		pixel_ff_en = 7'b0;
		addr = 14'h200;            #10;
		face_ff_en = 8'b0000_0001; #10; // capture into top face q0
		face_ff_en = 8'b0;

		// nothing reaches the outputs until the row is committed
		assert (score_tens_row == 3'd0 && arrow_row_bits == 16'd0) $display("PASSED! outputs unchanged before fully_loaded_en at time %0t", $time);
			else $error("FAILED! outputs changed before commit at time %0t", $time);

		fully_loaded_en = 1; #10;
		fully_loaded_en = 0;

		assert (score_tens_row == 3'b101) $display("PASSED! score_tens_row = 101 at time %0t", $time);
			else $error("FAILED! score_tens_row = %b, expected 101 at time %0t", score_tens_row, $time);
		assert (arrow_row_bits == 16'hABCD) $display("PASSED! arrow_row_bits = ABCD at time %0t", $time);
			else $error("FAILED! arrow_row_bits = %h, expected ABCD at time %0t", arrow_row_bits, $time);
		assert (ghost_row_bits == 16'h1234) $display("PASSED! ghost_row_bits = 1234 at time %0t", $time);
			else $error("FAILED! ghost_row_bits = %h, expected 1234 at time %0t", ghost_row_bits, $time);
		assert (face_top_bits[63:48] == 16'h8001) $display("PASSED! face_top_bits q0 = 8001 at time %0t", $time);
			else $error("FAILED! face_top_bits[63:48] = %h, expected 8001 at time %0t", face_top_bits[63:48], $time);
		assert (score_ones_row == 3'd0 && life_ones_row == 3'd0) $display("PASSED! stages that were not enabled stay 0 at time %0t", $time);
			else $error("FAILED! unused stages changed at time %0t", $time);

		// outputs hold between commits
		addr = 14'h003; #50;
		assert (arrow_row_bits == 16'hABCD) $display("PASSED! outputs hold until the next commit at time %0t", $time);
			else $error("FAILED! arrow_row_bits changed without a commit at time %0t", $time);

		#100 $stop;
	end
endmodule
