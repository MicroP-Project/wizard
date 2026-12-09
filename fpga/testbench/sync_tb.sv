// Jessica Li & Ellen Yu  |  jesli@g.hmc.edu & ellyu@g.hmc.edu  |  12/09/2026
// Testbench for the sync module (2-flop synchronizer, WIDTH = 3)

`timescale 1 ns/1 ns

module sync_tb();
	logic       clk;
	logic [2:0] d, q;

	sync #(.WIDTH(3)) dut(.clk, .d, .q);

	// generate clock (10 ns period)
	always begin
		clk = 0; #5;
		clk = 1; #5;
	end

	initial begin
		// let 0 flush through both flops (edges at 5, 15)
		d = 3'b000; #22;
		assert (q == 3'b000) $display("PASSED! q is 000 at time %0t", $time);
			else $error("FAILED! q should be 000, got %b at time %0t", q, $time);

		// change the input between clock edges
		d = 3'b101;
		#10; // t = 32, one edge: value only in the first flop
		assert (q == 3'b000) $display("PASSED! q has not changed after 1 clock at time %0t", $time);
			else $error("FAILED! q should still be 000 after 1 clock, got %b at time %0t", q, $time);

		#10; // t = 42, second edge: value reaches q
		assert (q == 3'b101) $display("PASSED! q = 101 after 2 clocks at time %0t", $time);
			else $error("FAILED! q should be 101 after 2 clocks, got %b at time %0t", q, $time);

		// another value
		d = 3'b010;
		#20; // t = 62
		assert (q == 3'b010) $display("PASSED! q = 010 after 2 clocks at time %0t", $time);
			else $error("FAILED! q should be 010, got %b at time %0t", q, $time);

		#100 $stop;
	end
endmodule
