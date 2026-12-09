// Jessica Li & Ellen Yu  |  jesli@g.hmc.edu & ellyu@g.hmc.edu  |  12/09/2026
// Testbench for the flash_timer module (CLK_HZ = 10 kHz, FLASH_MS = 1 -> flash lasts 10 clocks)

`timescale 1 ns/1 ns

module flash_timer_tb();
	logic clk, nrst, trigger;
	logic flash;

	flash_timer #(.CLK_HZ(10_000), .FLASH_MS(1)) dut(.clk, .nrst, .trigger, .flash);

	// generate clock (10 ns period)
	always begin
		clk = 0; #5;
		clk = 1; #5;
	end

	initial begin
		trigger = 0;
		nrst = 0; #22 nrst = 1;

		// check outputs: flash off out of reset
		assert (flash == 1'b0) $display("PASSED! flash is off after reset at time %0t", $time);
			else $error("FAILED! flash should be off after reset at time %0t", $time);

		// 1-cycle trigger pulse
		trigger = 1;
		#10 trigger = 0; // t = 32
		assert (flash == 1'b1) $display("PASSED! flash turned on after trigger at time %0t", $time);
			else $error("FAILED! flash should be on at time %0t", $time);

		// remaining = 10 at edge 25, counts down to 1 at edge 115
		#90; // t = 122
		assert (flash == 1'b1) $display("PASSED! flash still on after 9 clocks at time %0t", $time);
			else $error("FAILED! flash should still be on at time %0t", $time);

		#10; // t = 132, 10 clocks done
		assert (flash == 1'b0) $display("PASSED! flash turned off after 10 clocks at time %0t", $time);
			else $error("FAILED! flash should be off at time %0t", $time);

		// retrigger in the middle of a flash restarts the full 10 clocks
		trigger = 1;
		#10 trigger = 0; // t = 142
		#50;             // t = 192, halfway through
		trigger = 1;
		#10 trigger = 0; // t = 202, restarted at edge 195
		#90;             // t = 292, 9 clocks after the restart
		assert (flash == 1'b1) $display("PASSED! retrigger extended the flash at time %0t", $time);
			else $error("FAILED! flash should still be on after retrigger at time %0t", $time);

		#10; // t = 302
		assert (flash == 1'b0) $display("PASSED! flash off 10 clocks after retrigger at time %0t", $time);
			else $error("FAILED! flash should be off at time %0t", $time);

		#100 $stop;
	end
endmodule
