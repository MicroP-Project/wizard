// Jessica Li & Ellen Yu  |  jesli@g.hmc.edu & ellyu@g.hmc.edu  |  12/09/2026
// Testbench for the matrix_driver module
// SHIFT_DIV = 4 -> panel CLK = clk / 4, so one row = 129 panel clocks = 516 clocks = 5160 ns

`timescale 1 ns/1 ns

module matrix_driver_tb();
	logic       clk, nrst, display_en;
	logic [2:0] top_rgb, bot_rgb;
	logic [4:0] row_addr;
	logic [5:0] col_addr;
	logic       R1, G1, B1, R2, G2, B2;
	logic       A, B, C, D, E;
	logic       CLK, LAT, OE;
	int         clk_rises;   // panel CLK rising edges in the current row
	time        t1, t2;

	matrix_driver #(.SHIFT_DIV(4)) dut(.clk, .nrst, .display_en, .top_rgb, .bot_rgb, .row_addr, .col_addr,
	                                  .R1, .G1, .B1, .R2, .G2, .B2, .A, .B, .C, .D, .E, .CLK, .LAT, .OE);

	// generate clock (10 ns period)
	always begin
		clk = 0; #5;
		clk = 1; #5;
	end

	// count the panel CLK rising edges
	always @(posedge CLK) clk_rises++;

	initial begin
		display_en = 1; top_rgb = 3'b100; bot_rgb = 3'b001; clk_rises = 0;
		nrst = 0; #22 nrst = 1;

		// check outputs: start on row 0
		assert (row_addr == 5'd0 && {E, D, C, B, A} == 5'd0) $display("PASSED! row 0 selected after reset at time %0t", $time);
			else $error("FAILED! row_addr = %0d after reset at time %0t", row_addr, $time);

		// panel CLK runs at clk / 4: check the period between two rising edges
		@(posedge CLK); t1 = $time;
		@(posedge CLK); t2 = $time;
		assert (t2 - t1 == 40) $display("PASSED! panel CLK period is 40 ns at time %0t", $time);
			else $error("FAILED! panel CLK period is %0t, expected 40 ns", t2 - t1);

		// row 0 -> row 1 after 64 shifted columns
		wait (row_addr == 5'd1); t1 = $time;
		assert (clk_rises == 64) $display("PASSED! 64 panel CLK pulses in row 0 at time %0t", $time);
			else $error("FAILED! expected 64 panel CLK pulses in row 0, got %0d at time %0t", clk_rises, $time);
		clk_rises = 0;

		// A..E row select pins follow row_addr
		#1;
		assert ({E, D, C, B, A} == 5'd1) $display("PASSED! {E,D,C,B,A} = 1 at time %0t", $time);
			else $error("FAILED! {E,D,C,B,A} = %b, expected 00001 at time %0t", {E, D, C, B, A}, $time);

		// one full row takes 129 panel clocks
		wait (row_addr == 5'd2); t2 = $time;
		assert (t2 - t1 == 5160) $display("PASSED! one row takes 5160 ns at time %0t", $time);
			else $error("FAILED! one row took %0t, expected 5160 ns", t2 - t1);

		// row_addr wraps from 31 back to 0
		wait (row_addr == 5'd31);
		wait (row_addr == 5'd0);
		assert ({E, D, C, B, A} == 5'd0) $display("PASSED! row_addr wrapped 31 -> 0 at time %0t", $time);
			else $error("FAILED! row_addr should wrap to 0 at time %0t", $time);

		#1000 $stop;
	end
endmodule
