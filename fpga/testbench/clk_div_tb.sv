// Jessica Li & Ellen Yu  |  jesli@g.hmc.edu & ellyu@g.hmc.edu  |  12/09/2026
// Testbench for the clk_div module (DIVISOR = 4 -> clk_out toggles every 2 clk_in ticks)

`timescale 1 ns/1 ns

module clk_div_tb();
	logic clk_in, nrst;
	logic clk_out;

	clk_div #(.DIVISOR(4)) dut(.clk_in, .nrst, .clk_out);

	// generate clock (10 ns period)
	always begin
		clk_in = 0; #5;
		clk_in = 1; #5;
	end

	initial begin
		nrst = 0; #22 nrst = 1;

		// check outputs: clk_out starts low out of reset
		assert (clk_out == 1'b0) $display("PASSED! clk_out is low after reset at time %0t", $time);
			else $error("FAILED! clk_out should be low after reset at time %0t", $time);

		// first rising edge (25) counts, second (35) toggles clk_out high
		#20; // t = 42
		assert (clk_out == 1'b1) $display("PASSED! clk_out went high after 2 clk_in ticks at time %0t", $time);
			else $error("FAILED! clk_out should be high at time %0t", $time);

		// stays high for a full half period (2 ticks)
		#10; // t = 52
		assert (clk_out == 1'b1) $display("PASSED! clk_out still high at time %0t", $time);
			else $error("FAILED! clk_out should still be high at time %0t", $time);

		// toggles low on the 4th tick (55)
		#10; // t = 62
		assert (clk_out == 1'b0) $display("PASSED! clk_out went low after 2 more ticks at time %0t", $time);
			else $error("FAILED! clk_out should be low at time %0t", $time);

		// reset in the middle of a period puts clk_out back low
		#20; nrst = 0; // t = 82, clk_out is high here
		#10;           // t = 92
		assert (clk_out == 1'b0) $display("PASSED! reset forces clk_out low at time %0t", $time);
			else $error("FAILED! clk_out should be low during reset at time %0t", $time);

		#100 $stop;
	end
endmodule
