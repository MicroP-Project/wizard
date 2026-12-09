// Jessica Li & Ellen Yu  |  jesli@g.hmc.edu & ellyu@g.hmc.edu  |  12/09/2026
// Testbench for the display_top module (whole FPGA design)
// Acts as the MCU: loads the sprite table over SPI, then sends game packets and checks
// the score / lives / win / game-over logic, the button restart after game over, and
// that the matrix turns on after the load.
// NOTE: uses HSOSC and SP256K, so compile with the Radiant iCE40UP simulation library.
// Runs about 10 ms of sim time (2.7 ms power-on hold + ~6.6 ms sprite load).

`timescale 1 ns/1 ns

module display_top_tb();
	logic nrst_in;
	logic sck, sdi, sdo, cs;
	logic R1, G1, B1, R2, G2, B2;
	logic A, B, C, D, E;
	logic CLK, LAT, OE;

	localparam int SPRITE_WORDS = 1024;   // SPRITE_WORDS in mcu/lib/sprites.h

	display_top dut(.nrst_in, .sck, .sdi, .sdo, .cs, .R1, .G1, .B1, .R2, .G2, .B2,
	                .A, .B, .C, .D, .E, .CLK, .LAT, .OE);

	// one SPI byte like the MCU (mode 3, MSB first, 2.5 MHz sck)
	task automatic spi_byte(input logic [7:0] b);
		for (int i = 7; i >= 0; i--) begin
			sck = 0; sdi = b[i]; #200;
			sck = 1;             #200;
		end
	endtask

	// one game packet in its own cs frame, then give the FPGA time to see cs rise
	// packet = {2'b00, cat_frame, dir[1:0], timeout, wrong, right}
	task automatic send_packet(input logic [7:0] b);
		cs = 0; #200;
		spi_byte(b);
		#200 cs = 1;
		#1000;
	endtask

	// watchdog so a stuck wait() doesn't hang the simulation
	initial begin
		#50_000_000;
		$error("FAILED! testbench timed out at time %0t", $time);
		$stop;
	end

	initial begin
		sck = 1; sdi = 0; cs = 1;
		nrst_in = 0; #1000 nrst_in = 1;

		// power-on reset hold (65536 clocks)
		wait (dut.nrst_int == 1'b1);
		#1000;

		// check outputs: LEDs off until the sprites are loaded, 3 lives, score 00
		assert (OE == 1'b1 && dut.init_done == 1'b0) $display("PASSED! display off before sprite load at time %0t", $time);
			else $error("FAILED! OE should be high before sprite load at time %0t", $time);
		assert (dut.life_count == 4'd3 && dut.score_tens == 4'd0 && dut.score_ones == 4'd0) $display("PASSED! 3 lives, score 00 after reset at time %0t", $time);
			else $error("FAILED! lives = %0d score = %0d%0d after reset at time %0t", dut.life_count, dut.score_tens, dut.score_ones, $time);

		// ---------------- sprite load frame (like fpgaLoadSprites) ----------------
		cs = 0; #200;
		spi_byte(8'hA5);
		for (int w = 0; w < SPRITE_WORDS; w++) begin
			spi_byte(8'hFF);   // every sprite pixel on
			spi_byte(8'hFF);
		end
		spi_byte(8'h00);       // pad byte so packet ends as 0x00
		#200 cs = 1;
		#2000;

		assert (dut.load_done == 1'b1) $display("PASSED! all sprite words loaded at time %0t", $time);
			else $error("FAILED! load_done should be high after the load frame at time %0t", $time);
		assert (dut.packet == 8'h00) $display("PASSED! packet = 00 after the pad byte at time %0t", $time);
			else $error("FAILED! packet = %h after the load frame at time %0t", dut.packet, $time);

		// controller leaves S1_INIT and the matrix turns on
		wait (dut.init_done == 1'b1);
		$display("PASSED! init_done went high at time %0t", $time);
		wait (OE == 1'b0);
		$display("PASSED! matrix OE went low (display on) at time %0t", $time);

		// ---------------- right spell: score + 1 ----------------
		send_packet(8'h01);
		assert (dut.score_ones == 4'd1 && dut.life_count == 4'd3) $display("PASSED! right spell: score 01, lives 3 at time %0t", $time);
			else $error("FAILED! after right spell score = %0d%0d lives = %0d at time %0t", dut.score_tens, dut.score_ones, dut.life_count, $time);

		// ---------------- wrong spell: arrow flashes red, no score/life change ----------------
		send_packet(8'h02);
		assert (dut.wrong_flash == 1'b1) $display("PASSED! wrong spell turned on wrong_flash at time %0t", $time);
			else $error("FAILED! wrong_flash should be on after a wrong spell at time %0t", $time);
		assert (dut.score_ones == 4'd1 && dut.life_count == 4'd3) $display("PASSED! wrong spell: score/lives unchanged at time %0t", $time);
			else $error("FAILED! wrong spell changed score/lives at time %0t", $time);

		// ---------------- timeout: lose a life ----------------
		send_packet(8'h04);
		assert (dut.life_count == 4'd2 && dut.game_over_lose == 1'b0) $display("PASSED! timeout: 2 lives left at time %0t", $time);
			else $error("FAILED! after 1 timeout life_count = %0d at time %0t", dut.life_count, $time);

		// ---------------- 41 more right spells: score 42 -> win ----------------
		repeat (41) send_packet(8'h01);
		assert (dut.score_tens == 4'd4 && dut.score_ones == 4'd2 && dut.game_over_win == 1'b1) $display("PASSED! score 42 -> game_over_win at time %0t", $time);
			else $error("FAILED! score = %0d%0d win = %b at time %0t", dut.score_tens, dut.score_ones, dut.game_over_win, $time);

		// ---------------- win screen is frozen: right / timeout packets ignored ----------------
		send_packet(8'h01);
		send_packet(8'h04);
		assert (dut.score_ones == 4'd2 && dut.life_count == 4'd2 && dut.game_over_win == 1'b1) $display("PASSED! score/lives frozen on the win screen at time %0t", $time);
			else $error("FAILED! win screen not frozen: score %0d%0d lives %0d at time %0t", dut.score_tens, dut.score_ones, dut.life_count, $time);

		// ---------------- button after the win: new game ----------------
		send_packet(8'h20);
		assert (dut.score_tens == 4'd0 && dut.score_ones == 4'd0 && dut.life_count == 4'd3 && dut.game_over_win == 1'b0) $display("PASSED! button after win: new game, score 00, 3 lives at time %0t", $time);
			else $error("FAILED! after button score %0d%0d lives %0d win %b at time %0t", dut.score_tens, dut.score_ones, dut.life_count, dut.game_over_win, $time);

		// ---------------- 3 timeouts: 0 lives -> lose ----------------
		repeat (3) send_packet(8'h04);
		assert (dut.life_count == 4'd0 && dut.game_over_lose == 1'b1) $display("PASSED! 0 lives -> game_over_lose at time %0t", $time);
			else $error("FAILED! life_count = %0d game_over_lose = %b at time %0t", dut.life_count, dut.game_over_lose, $time);

		// life count stays at 0 while the face is shown
		send_packet(8'h04);
		assert (dut.life_count == 4'd0) $display("PASSED! life_count stays at 0 at time %0t", $time);
			else $error("FAILED! life_count wrapped to %0d at time %0t", dut.life_count, $time);

		// ---------------- button after losing: new game ----------------
		send_packet(8'h20);
		assert (dut.life_count == 4'd3 && dut.game_over_lose == 1'b0) $display("PASSED! button after losing: new game, 3 lives at time %0t", $time);
			else $error("FAILED! after button life_count = %0d game_over_lose = %b at time %0t", dut.life_count, dut.game_over_lose, $time);

		#1000 $stop;
	end
endmodule
