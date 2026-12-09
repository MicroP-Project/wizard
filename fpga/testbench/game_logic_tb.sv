// Jessica Li & Ellen Yu  |  jesli@g.hmc.edu & ellyu@g.hmc.edu  |  12/09/2026
// Testbench for the game_logic module (score digits, lives, game over win / lose)

`timescale 1 ns/1 ns

module game_logic_tb();
	logic       clk, nrst, cs_rise;
	logic       time_out, correct_spell;
	logic [3:0] score_tens, score_ones, life_count;
	logic       game_over_lose, game_over_win;

	game_logic dut(.clk, .nrst, .cs_rise, .time_out, .correct_spell,
	               .score_tens, .score_ones, .life_count, .game_over_lose, .game_over_win);

	// generate clock (10 ns period)
	always begin
		clk = 0; #5;
		clk = 1; #5;
	end

	// end of one SPI packet: cs_rise is high for 1 clock with the packet's flags
	task automatic end_packet(input logic t_out, input logic correct);
		time_out = t_out; correct_spell = correct; cs_rise = 1;
		#10 cs_rise = 0;
	endtask

	initial begin
		cs_rise = 0; time_out = 0; correct_spell = 0;
		nrst = 0; #22 nrst = 1;

		// check outputs: score 00, 3 lives, no game over
		assert (score_tens == 4'd0 && score_ones == 4'd0 && life_count == 4'd3) $display("PASSED! score 00, 3 lives after reset at time %0t", $time);
			else $error("FAILED! after reset score = %0d%0d lives = %0d at time %0t", score_tens, score_ones, life_count, $time);
		assert (!game_over_lose && !game_over_win) $display("PASSED! no game over after reset at time %0t", $time);
			else $error("FAILED! game over flag set after reset at time %0t", $time);

		// flags without cs_rise do nothing (packet is only read at the end of a frame)
		correct_spell = 1; time_out = 1; #30;
		assert (score_ones == 4'd0 && life_count == 4'd3) $display("PASSED! no change without cs_rise at time %0t", $time);
			else $error("FAILED! score/lives changed without cs_rise at time %0t", $time);

		// one correct spell
		end_packet(0, 1);
		assert (score_tens == 4'd0 && score_ones == 4'd1) $display("PASSED! correct spell: score 01 at time %0t", $time);
			else $error("FAILED! expected score 01, got %0d%0d at time %0t", score_tens, score_ones, $time);

		// 9 more -> ones digit carries into tens
		repeat (9) end_packet(0, 1);
		assert (score_tens == 4'd1 && score_ones == 4'd0) $display("PASSED! carry: score 10 at time %0t", $time);
			else $error("FAILED! expected score 10, got %0d%0d at time %0t", score_tens, score_ones, $time);

		// one timeout
		end_packet(1, 0);
		assert (life_count == 4'd2 && score_ones == 4'd0) $display("PASSED! timeout: 2 lives, score unchanged at time %0t", $time);
			else $error("FAILED! after timeout lives = %0d score = %0d%0d at time %0t", life_count, score_tens, score_ones, $time);

		// 31 more correct -> score 41, not a win yet
		repeat (31) end_packet(0, 1);
		assert (score_tens == 4'd4 && score_ones == 4'd1 && !game_over_win) $display("PASSED! score 41, no win yet at time %0t", $time);
			else $error("FAILED! expected score 41 and no win, got %0d%0d win = %b at time %0t", score_tens, score_ones, game_over_win, $time);

		// 42 -> win
		end_packet(0, 1);
		assert (score_tens == 4'd4 && score_ones == 4'd2 && game_over_win) $display("PASSED! score 42 -> game_over_win at time %0t", $time);
			else $error("FAILED! expected win at 42, got %0d%0d win = %b at time %0t", score_tens, score_ones, game_over_win, $time);

		// two more timeouts -> 0 lives -> lose
		end_packet(1, 0);
		end_packet(1, 0);
		assert (life_count == 4'd0 && game_over_lose) $display("PASSED! 0 lives -> game_over_lose at time %0t", $time);
			else $error("FAILED! expected 0 lives and lose, got %0d lose = %b at time %0t", life_count, game_over_lose, $time);

		// lives stop at 0 instead of wrapping to 15
		end_packet(1, 0);
		assert (life_count == 4'd0) $display("PASSED! life_count stays at 0 at time %0t", $time);
			else $error("FAILED! life_count wrapped to %0d at time %0t", life_count, $time);

		// reset starts a new game
		nrst = 0; #10;
		assert (score_tens == 4'd0 && score_ones == 4'd0 && life_count == 4'd3 && !game_over_lose && !game_over_win) $display("PASSED! reset starts a new game at time %0t", $time);
			else $error("FAILED! reset did not clear the game at time %0t", $time);

		#100 $stop;
	end
endmodule
