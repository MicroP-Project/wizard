// Jessica Li & Ellen Yu  |  jesli@g.hmc.edu & ellyu@g.hmc.edu  |  12/8/2026
// Submodule that contains all the score keeping logic and game over/win
// breaks score into ones and tens digit for easier display logic, but effectively keeps score 

module game_logic (
    input  logic  clk, nrst, cs_rise,
	input  logic time_out, correct_spell, // packet[2], packet[0] respectively
    output logic [3:0] score_tens,
	output logic [3:0] score_ones,
	output logic [3:0] life_count,
	output logic game_over_lose, game_over_win
); 

    // correct
    always_ff @(posedge clk)
        if (~nrst) begin
			score_ones <= 4'b0;
			score_tens <= 4'b0;
			end
        else if (cs_rise && correct_spell) begin
			if (score_ones == 4'd9) begin
				score_ones <= 4'd0;
				score_tens <= score_tens + 4'd1;
			end else begin
				score_ones <= score_ones + 4'd1;
			end
		end

    // timeout (stops at 0 so it can't wrap around to 15 after game over)
    always_ff @(posedge clk)
        if (~nrst)                  life_count <= 4'd3;
        else if (cs_rise && time_out && life_count != 4'd0) life_count <= life_count - 4'b1;

    // game over lost: lives hit 0 -> show the face sprite until the FPGA is reset
    assign game_over_lose = (life_count == 4'd0);
    assign game_over_win  = ((score_ones == 4'd1) & (score_tens == 4'd1));
	
endmodule