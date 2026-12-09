// Jessica Li & Ellen Yu  |  jesli@g.hmc.edu & ellyu@g.hmc.edu  |  12/8/2026
// Submodule that contains all the score keeping logic and game over/win
// breaks score into ones and tens digit for easier display logic, but effectively keeps score
// After the game ends (lose or win), score and lives are frozen; the next button press
// from the MCU (packet[5]) starts a new game: score 00, 3 lives.

module game_logic (
    input  logic  clk, nrst, cs_rise,
	input  logic time_out, correct_spell, // packet[2], packet[0] respectively
	input  logic button,                  // packet[5]: button pressed
    output logic [3:0] score_tens,
	output logic [3:0] score_ones,
	output logic [3:0] life_count,
	output logic game_over_lose, game_over_win,
	output logic new_game                 // 1-cycle pulse: game restarted by the button
);

	logic game_over;
	assign game_over = game_over_lose | game_over_win;

	// after the game ends, the next button press starts a new game
	assign new_game = cs_rise && button && game_over;

    // correct (frozen while game over, so the score can't go past the win score)
    always_ff @(posedge clk)
        if (~nrst || new_game) begin
			score_ones <= 4'b0;
			score_tens <= 4'b0;
			end
        else if (cs_rise && correct_spell && !game_over) begin
			if (score_ones == 4'd9) begin
				score_ones <= 4'd0;
				score_tens <= score_tens + 4'd1;
			end else begin
				score_ones <= score_ones + 4'd1;
			end
		end

    // timeout (frozen while game over, so lives stop at 0 and can't wrap around to 15)
    always_ff @(posedge clk)
        if (~nrst || new_game)                      life_count <= 4'd3;
        else if (cs_rise && time_out && !game_over) life_count <= life_count - 4'b1;

    // game over lost: lives hit 0 -> show the face sprite until the button is pressed
    assign game_over_lose = (life_count == 4'd0);
    assign game_over_win  = ((score_ones == 4'd2) & (score_tens == 4'd4));

endmodule
