// Jessica Li & Ellen Yu  |  jesli@g.hmc.edu & ellyu@g.hmc.edu  |  12/09/2026
// Testbench for the pixel_assembler module (combinational, no clock)
// ARROW_COLOR is set to green so the wrong-spell red flash can be told apart from it.

`timescale 1 ns/1 ns

module pixel_assembler_tb();
	logic [4:0]  row_addr;
	logic [5:0]  col_addr;
	logic [2:0]  score_tens_row, score_ones_row, life_ones_row;
	logic [15:0] arrow_row_bits, ghost_row_bits;
	logic [19:0] cat_row_bits;
	logic        wrong_flash, game_over_lose, game_over_win;
	logic [63:0] face_top_bits, face_bot_bits;
	logic [4:0]  ghost_x;
	logic [2:0]  top_rgb, bot_rgb;

	pixel_assembler #(.ARROW_COLOR(3'b010), .WRONG_COLOR(3'b100)) dut(
		.row_addr, .col_addr, .score_tens_row, .score_ones_row, .life_ones_row,
		.arrow_row_bits, .ghost_row_bits, .cat_row_bits, .wrong_flash,
		.game_over_lose, .game_over_win, .face_top_bits, .face_bot_bits, .ghost_x,
		.top_rgb, .bot_rgb);

	initial begin
		row_addr = 0; col_addr = 0;
		score_tens_row = 0; score_ones_row = 0; life_ones_row = 0;
		arrow_row_bits = 0; ghost_row_bits = 0; cat_row_bits = 0;
		wrong_flash = 0; game_over_lose = 0; game_over_win = 0;
		face_top_bits = 0; face_bot_bits = 0; ghost_x = 0;
		#10;

		// check outputs: empty area is black
		assert (top_rgb == 3'b000 && bot_rgb == 3'b000) $display("PASSED! row 0 col 0 is black");
			else $error("FAILED! row 0 col 0 should be black, got %b %b", top_rgb, bot_rgb);

		// "SCORE:" label: row 2, col 2 is the top-left of the S (on), col 5 is the gap (off)
		row_addr = 5'd2; col_addr = 6'd2; #10;
		assert (top_rgb == 3'b111) $display("PASSED! SCORE label pixel lit at row 2 col 2");
			else $error("FAILED! SCORE label pixel at row 2 col 2 should be white, got %b", top_rgb);
		col_addr = 6'd5; #10;
		assert (top_rgb == 3'b000) $display("PASSED! gap between letters is black at row 2 col 5");
			else $error("FAILED! row 2 col 5 should be black, got %b", top_rgb);

		// score tens digit: cols 26..28, leftmost column = bit 2
		row_addr = 5'd3; score_tens_row = 3'b100; col_addr = 6'd26; #10;
		assert (top_rgb == 3'b111) $display("PASSED! score tens digit bit 2 drawn at col 26");
			else $error("FAILED! score tens digit at col 26 should be white, got %b", top_rgb);
		col_addr = 6'd27; #10;
		assert (top_rgb == 3'b000) $display("PASSED! score tens digit bit 1 off at col 27");
			else $error("FAILED! score tens digit at col 27 should be black, got %b", top_rgb);

		// score ones digit: cols 30..32, rightmost column = bit 0
		score_ones_row = 3'b001; col_addr = 6'd32; #10;
		assert (top_rgb == 3'b111) $display("PASSED! score ones digit bit 0 drawn at col 32");
			else $error("FAILED! score ones digit at col 32 should be white, got %b", top_rgb);

		// "LIFE:" label and life digit (cols 22..24)
		row_addr = 5'd8; col_addr = 6'd2; #10;
		assert (top_rgb == 3'b111) $display("PASSED! LIFE label pixel lit at row 8 col 2");
			else $error("FAILED! LIFE label pixel at row 8 col 2 should be white, got %b", top_rgb);
		life_ones_row = 3'b100; col_addr = 6'd22; #10;
		assert (top_rgb == 3'b111) $display("PASSED! life digit drawn at col 22");
			else $error("FAILED! life digit at col 22 should be white, got %b", top_rgb);

		// arrow: rows 14..25, cols 26..37, col 26 = bit 11
		row_addr = 5'd14; col_addr = 6'd26; arrow_row_bits = 16'h0800; #10;
		assert (top_rgb == 3'b010) $display("PASSED! arrow pixel drawn in ARROW_COLOR");
			else $error("FAILED! arrow pixel should be 010, got %b", top_rgb);
		wrong_flash = 1; #10;
		assert (top_rgb == 3'b100) $display("PASSED! arrow turns WRONG_COLOR during wrong_flash");
			else $error("FAILED! arrow pixel should be 100 during wrong_flash, got %b", top_rgb);
		wrong_flash = 0;

		// ghost (bottom half, rows 1..18): starts at cols 47..62, col 62 = bit 0
		row_addr = 5'd1; ghost_row_bits = 16'h0001; ghost_x = 5'd0; col_addr = 6'd62; #10;
		assert (bot_rgb == 3'b111) $display("PASSED! ghost pixel at col 62 when ghost_x = 0");
			else $error("FAILED! ghost pixel at col 62 should be white, got %b", bot_rgb);

		// ghost moved 5 columns left: bit 0 is now at col 57, col 62 is empty
		ghost_x = 5'd5; #10;
		assert (bot_rgb == 3'b000) $display("PASSED! col 62 empty after the ghost moved");
			else $error("FAILED! col 62 should be black after the ghost moved, got %b", bot_rgb);
		col_addr = 6'd57; #10;
		assert (bot_rgb == 3'b111) $display("PASSED! ghost pixel moved to col 57");
			else $error("FAILED! ghost pixel should be at col 57, got %b", bot_rgb);

		// cat (bottom half, rows 1..20): cols 2..21, col 2 = bit 19
		cat_row_bits = 20'h80000; col_addr = 6'd2; #10;
		assert (bot_rgb == 3'b111) $display("PASSED! cat pixel drawn at row 1 col 2");
			else $error("FAILED! cat pixel at col 2 should be white, got %b", bot_rgb);
		row_addr = 5'd21; #10;
		assert (bot_rgb == 3'b000) $display("PASSED! nothing drawn below the cat (row 21)");
			else $error("FAILED! row 21 col 2 should be black, got %b", bot_rgb);

		// game over: the face replaces everything (col 0 = bit 63)
		row_addr = 5'd2; col_addr = 6'd2;      // a SCORE label pixel
		game_over_lose = 1; face_top_bits = 64'h8000_0000_0000_0000; #10;
		assert (top_rgb == 3'b000) $display("PASSED! SCORE label hidden during game over");
			else $error("FAILED! label should be hidden during game over, got %b", top_rgb);
		col_addr = 6'd0; #10;
		assert (top_rgb == 3'b111 && bot_rgb == 3'b000) $display("PASSED! face top pixel drawn at col 0");
			else $error("FAILED! face at col 0 should be top 111 bot 000, got %b %b", top_rgb, bot_rgb);

		// win screen uses the same face bits
		game_over_lose = 0; game_over_win = 1; face_bot_bits = 64'h8000_0000_0000_0000; #10;
		assert (top_rgb == 3'b111 && bot_rgb == 3'b111) $display("PASSED! win screen drawn at col 0");
			else $error("FAILED! win screen at col 0 should be 111 111, got %b %b", top_rgb, bot_rgb);

		#100 $stop;
	end
endmodule
