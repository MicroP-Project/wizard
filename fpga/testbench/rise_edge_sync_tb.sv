// Jessica Li & Ellen Yu  |  jesli@g.hmc.edu & ellyu@g.hmc.edu  |  12/09/2026
// Testbench for the rise_edge_sync module (2-flop synchronizer + 1-clock rising-edge pulse)

`timescale 1 ns/1 ns

module rise_edge_sync_tb();
	logic clk, d;
	logic sync_out, rise;

	rise_edge_sync dut(.clk, .d, .sync_out, .rise);

	// generate clock (10 ns period)
	always begin
		clk = 0; #5;
		clk = 1; #5;
	end

	initial begin
		// let d = 0 flush through the flops (edges at 5, 15, 25)
		d = 0; #32;

		// check outputs: no edge yet
		assert (sync_out == 1'b0 && rise == 1'b0) $display("PASSED! sync_out and rise low while d = 0 at time %0t", $time);
			else $error("FAILED! sync_out = %b rise = %b while d = 0 at time %0t", sync_out, rise, $time);

		// d rises (like cs going high at the end of a packet)
		d = 1;
		#10; // t = 42, only in the first sync flop
		assert (rise == 1'b0) $display("PASSED! no rise pulse yet after 1 clock at time %0t", $time);
			else $error("FAILED! rise came 1 clock too early at time %0t", $time);

		#10; // t = 52, reaches sync_out
		assert (sync_out == 1'b1 && rise == 1'b1) $display("PASSED! rise pulse 2 clocks after d went high at time %0t", $time);
			else $error("FAILED! expected sync_out = 1, rise = 1, got %b %b at time %0t", sync_out, rise, $time);

		#10; // t = 62
		assert (sync_out == 1'b1 && rise == 1'b0) $display("PASSED! rise is only 1 clock long at time %0t", $time);
			else $error("FAILED! rise should be back low at time %0t", $time);

		// falling edge of d must not make a rise pulse
		d = 0;
		#30; // t = 92
		assert (sync_out == 1'b0 && rise == 1'b0) $display("PASSED! no rise pulse on the falling edge at time %0t", $time);
			else $error("FAILED! sync_out = %b rise = %b after d fell at time %0t", sync_out, rise, $time);

		#100 $stop;
	end
endmodule
