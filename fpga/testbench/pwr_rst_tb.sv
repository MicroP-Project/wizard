// Jessica Li & Ellen Yu  |  jesli@g.hmc.edu & ellyu@g.hmc.edu  |  12/09/2026
// Testbench for the pwr_rst module (WIDTH = 4, MAX_COUNT = 8 -> reset released after 7 clocks)

`timescale 1 ns/1 ns

module pwr_rst_tb();
	logic clk, nrst_in;
	logic nrst_out;

	pwr_rst #(.WIDTH(4), .MAX_COUNT(8)) dut(.clk, .nrst_in, .nrst_out);

	// generate clock (10 ns period)
	always begin
		clk = 0; #5;
		clk = 1; #5;
	end

	initial begin
		nrst_in = 0; #22;

		// check outputs: reset held while the button/power reset is low
		assert (nrst_out == 1'b0) $display("PASSED! nrst_out low while nrst_in low at time %0t", $time);
			else $error("FAILED! nrst_out should be low at time %0t", $time);

		nrst_in = 1;
		// edges at 25..85 count 1..7; at t = 82 the count is only 6
		#60; // t = 82
		assert (nrst_out == 1'b0) $display("PASSED! nrst_out still low before count hits MAX_COUNT-1 at time %0t", $time);
			else $error("FAILED! nrst_out released too early at time %0t", $time);

		#10; // t = 92, count = 7
		assert (nrst_out == 1'b1) $display("PASSED! nrst_out released after the hold time at time %0t", $time);
			else $error("FAILED! nrst_out should be high at time %0t", $time);

		// counter stops once released, so nrst_out stays high
		#100; // t = 192
		assert (nrst_out == 1'b1) $display("PASSED! nrst_out stays high at time %0t", $time);
			else $error("FAILED! nrst_out should stay high at time %0t", $time);

		// pressing the reset button starts the hold over
		nrst_in = 0;
		#10; // t = 202
		assert (nrst_out == 1'b0) $display("PASSED! nrst_out low again after nrst_in goes low at time %0t", $time);
			else $error("FAILED! nrst_out should be low at time %0t", $time);

		#100 $stop;
	end
endmodule
