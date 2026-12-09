// Jessica Li & Ellen Yu  |  jesli@g.hmc.edu & ellyu@g.hmc.edu  |  12/09/2026
// Testbench for the counter module (WIDTH = 3, MAX_COUNT = 5 -> counts 0..4 then wraps)

`timescale 1 ns/1 ns

module counter_tb();
	logic       clk, nrst, en;
	logic [2:0] count;

	counter #(.WIDTH(3), .MAX_COUNT(5)) dut(.clk, .nrst, .en, .count);

	// generate clock (10 ns period)
	always begin
		clk = 0; #5;
		clk = 1; #5;
	end

	initial begin
		en = 1;
		nrst = 0; #22 nrst = 1;

		// check outputs: count is 0 out of reset
		assert (count == 3'd0) $display("PASSED! count is 0 after reset at time %0t", $time);
			else $error("FAILED! count should be 0 after reset, got %0d at time %0t", count, $time);

		// 4 rising edges (25, 35, 45, 55) -> count = 4 = MAX_COUNT - 1
		#40; // t = 62
		assert (count == 3'd4) $display("PASSED! count reached MAX_COUNT-1 (4) at time %0t", $time);
			else $error("FAILED! count should be 4, got %0d at time %0t", count, $time);

		// next edge wraps back to 0
		#10; // t = 72
		assert (count == 3'd0) $display("PASSED! count wrapped to 0 at time %0t", $time);
			else $error("FAILED! count should wrap to 0, got %0d at time %0t", count, $time);

		#10; // t = 82, count = 1
		// turn off enable, count should hold
		en = 0;
		#30; // t = 112
		assert (count == 3'd1) $display("PASSED! count holds at 1 while en = 0 at time %0t", $time);
			else $error("FAILED! count should hold at 1, got %0d at time %0t", count, $time);

		// reset clears the count
		nrst = 0;
		#10; // t = 122
		assert (count == 3'd0) $display("PASSED! reset clears count at time %0t", $time);
			else $error("FAILED! count should be 0 during reset, got %0d at time %0t", count, $time);

		#100 $stop;
	end
endmodule
