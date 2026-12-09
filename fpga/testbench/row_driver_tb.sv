// Jessica Li & Ellen Yu  |  jesli@g.hmc.edu & ellyu@g.hmc.edu  |  12/09/2026
// Testbench for the row_driver module
// shift_en is held high, so the panel CLK toggles every system clock (1 row = 129 * 2 clocks)

`timescale 1 ns/1 ns

module row_driver_tb();
	logic       clk, nrst, shift_en, display_en;
	logic [2:0] top_rgb, bot_rgb;
	logic [5:0] col_addr;
	logic       row_done;
	logic       R1, G1, B1, R2, G2, B2;
	logic       CLK, LAT, OE;
	int         clk_rises;   // panel CLK rising edges in the current row

	row_driver dut(.clk, .nrst, .shift_en, .display_en, .top_rgb, .bot_rgb, .col_addr, .row_done,
	               .R1, .G1, .B1, .R2, .G2, .B2, .CLK, .LAT, .OE);

	// generate clock (10 ns period)
	always begin
		clk = 0; #5;
		clk = 1; #5;
	end

	// count the panel CLK rising edges (one per shifted column)
	always @(posedge CLK) clk_rises++;

	initial begin
		shift_en = 1; display_en = 1; top_rgb = 3'b101; bot_rgb = 3'b011; clk_rises = 0;
		nrst = 0; #22;

		// check outputs: LEDs off, LAT and CLK low during reset
		assert (OE == 1'b1 && LAT == 1'b0 && CLK == 1'b0) $display("PASSED! OE high, LAT/CLK low during reset at time %0t", $time);
			else $error("FAILED! reset outputs wrong: OE = %b LAT = %b CLK = %b at time %0t", OE, LAT, CLK, $time);
		nrst = 1;

		// while shifting, the RGB pins follow top_rgb / bot_rgb
		#100;
		assert ({R1, G1, B1} == 3'b101 && {R2, G2, B2} == 3'b011) $display("PASSED! RGB pins follow the pixel colors while shifting at time %0t", $time);
			else $error("FAILED! RGB pins = %b %b while shifting at time %0t", {R1, G1, B1}, {R2, G2, B2}, $time);
		assert (OE == 1'b1) $display("PASSED! OE high (LEDs off) while shifting at time %0t", $time);
			else $error("FAILED! OE should be high while shifting at time %0t", $time);

		// latch after all 64 columns are shifted in
		wait (LAT == 1'b1);
		assert (clk_rises == 64) $display("PASSED! 64 panel CLK pulses before LAT at time %0t", $time);
			else $error("FAILED! expected 64 panel CLK pulses, got %0d at time %0t", clk_rises, $time);
		assert ({R1, G1, B1, R2, G2, B2} == 6'b0) $display("PASSED! RGB pins cleared after shifting at time %0t", $time);
			else $error("FAILED! RGB pins should be 0 after shifting at time %0t", $time);

		// dwell: OE goes low to turn the row on
		wait (OE == 1'b0);
		assert (LAT == 1'b0 && CLK == 1'b0) $display("PASSED! OE low during dwell with LAT/CLK low at time %0t", $time);
			else $error("FAILED! LAT = %b CLK = %b during dwell at time %0t", LAT, CLK, $time);

		// end of the row: row_done pulse, then the next row starts at column 0 with LEDs off
		wait (row_done == 1'b1);
		clk_rises = 0;
		#25; // 2.5 clocks: past the cnt -> 0 edge and the OE update edge
		assert (OE == 1'b1 && col_addr <= 6'd1) $display("PASSED! next row starts with OE high at col %0d at time %0t", col_addr, $time);
			else $error("FAILED! after row_done OE = %b col_addr = %0d at time %0t", OE, col_addr, $time);

		// display_en = 0 keeps the LEDs off during the dwell
		display_en = 0;
		wait (LAT == 1'b1);
		#200; // well into the dwell
		assert (OE == 1'b1) $display("PASSED! OE stays high during dwell when display_en = 0 at time %0t", $time);
			else $error("FAILED! OE should stay high when display_en = 0 at time %0t", $time);

		#100 $stop;
	end
endmodule
