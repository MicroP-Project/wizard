// Jessica Li & Ellen Yu  |  jesli@g.hmc.edu & ellyu@g.hmc.edu  |  12/09/2026
// Testbench for the ghost_animator module
// CLK_HZ = 1 kHz, MOVE_MS = 12, STEPS = 3 -> one step every 4 clocks, ghost_x goes 0,1,2,3,0

`timescale 1 ns/1 ns

module ghost_animator_tb();
	logic       clk, nrst, restart;
	logic [4:0] ghost_x;
	logic       ghost_frame;

	ghost_animator #(.CLK_HZ(1000), .MOVE_MS(12), .STEPS(3)) dut(.clk, .nrst, .restart, .ghost_x, .ghost_frame);

	// generate clock (10 ns period)
	always begin
		clk = 0; #5;
		clk = 1; #5;
	end

	initial begin
		restart = 0;
		nrst = 0; #22 nrst = 1;

		// check outputs: start position, frame 0
		assert (ghost_x == 5'd0 && ghost_frame == 1'b0) $display("PASSED! ghost at start, frame 0 at time %0t", $time);
			else $error("FAILED! ghost_x = %0d, frame = %b after reset at time %0t", ghost_x, ghost_frame, $time);

		// first step on the 4th edge (55)
		#30; // t = 52
		assert (ghost_x == 5'd0) $display("PASSED! ghost has not moved yet at time %0t", $time);
			else $error("FAILED! ghost moved too early, ghost_x = %0d at time %0t", ghost_x, $time);

		#10; // t = 62
		assert (ghost_x == 5'd1 && ghost_frame == 1'b1) $display("PASSED! step 1: ghost_x = 1, frame 1 at time %0t", $time);
			else $error("FAILED! expected ghost_x = 1, frame 1, got %0d, %b at time %0t", ghost_x, ghost_frame, $time);

		#40; // t = 102
		assert (ghost_x == 5'd2 && ghost_frame == 1'b0) $display("PASSED! step 2: ghost_x = 2, frame 0 at time %0t", $time);
			else $error("FAILED! expected ghost_x = 2, frame 0, got %0d, %b at time %0t", ghost_x, ghost_frame, $time);

		#40; // t = 142
		assert (ghost_x == 5'd3 && ghost_frame == 1'b1) $display("PASSED! step 3: ghost_x = STEPS, frame 1 at time %0t", $time);
			else $error("FAILED! expected ghost_x = 3, frame 1, got %0d, %b at time %0t", ghost_x, ghost_frame, $time);

		#40; // t = 182, wraps back to the start
		assert (ghost_x == 5'd0) $display("PASSED! ghost wrapped back to start at time %0t", $time);
			else $error("FAILED! ghost should wrap to 0, got %0d at time %0t", ghost_x, $time);

		#40; // t = 222, ghost_x = 1, frame = 1
		// new round: restart sends it back immediately
		restart = 1;
		#10 restart = 0; // t = 232
		assert (ghost_x == 5'd0 && ghost_frame == 1'b0) $display("PASSED! restart sent ghost to start at time %0t", $time);
			else $error("FAILED! after restart expected 0, frame 0, got %0d, %b at time %0t", ghost_x, ghost_frame, $time);

		#100 $stop;
	end
endmodule
