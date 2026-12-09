// Jessica Li & Ellen Yu  |  jesli@g.hmc.edu & ellyu@g.hmc.edu  |  12/09/2026
// Testbench for the enable_flop module (FLOP_SIZE = 4)

`timescale 1 ns/1 ns

module enable_flop_tb();
	logic       clk, nreset, enable;
	logic [3:0] d_in, d_out;

	enable_flop #(.FLOP_SIZE(4)) dut(.clk, .nreset, .enable, .d_in, .d_out);

	// generate clock (10 ns period)
	always begin
		clk = 0; #5;
		clk = 1; #5;
	end

	initial begin
		enable = 1; d_in = 4'hA;
		nreset = 0; #22;

		// check outputs: reset wins over enable
		assert (d_out == 4'h0) $display("PASSED! d_out is 0 during reset at time %0t", $time);
			else $error("FAILED! d_out should be 0 during reset, got %h at time %0t", d_out, $time);

		nreset = 1; enable = 0;
		#10; // t = 32, one clock edge with enable low
		assert (d_out == 4'h0) $display("PASSED! d_out holds while enable = 0 at time %0t", $time);
			else $error("FAILED! d_out should hold at 0, got %h at time %0t", d_out, $time);

		enable = 1;
		#10; // t = 42, one clock edge with enable high
		assert (d_out == 4'hA) $display("PASSED! d_out loads d_in when enabled at time %0t", $time);
			else $error("FAILED! d_out should be A, got %h at time %0t", d_out, $time);

		enable = 0; d_in = 4'h5;
		#10; // t = 52
		assert (d_out == 4'hA) $display("PASSED! d_out ignores new d_in while enable = 0 at time %0t", $time);
			else $error("FAILED! d_out should still be A, got %h at time %0t", d_out, $time);

		nreset = 0;
		#10; // t = 62
		assert (d_out == 4'h0) $display("PASSED! reset clears d_out at time %0t", $time);
			else $error("FAILED! d_out should be 0 after reset, got %h at time %0t", d_out, $time);

		#100 $stop;
	end
endmodule
