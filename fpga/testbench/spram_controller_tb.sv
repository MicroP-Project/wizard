// Jessica Li & Ellen Yu  |  jesli@g.hmc.edu & ellyu@g.hmc.edu  |  12/09/2026
// Testbench for the spram_controller module
// Walks through S0_WAIT -> S1_INIT (sprite load from SPI) -> S2_READ (per-row prefetch)
// and checks the SPRAM addresses / enables for the game sprites and the game-over face.

`timescale 1 ns/1 ns

module spram_controller_tb();
	logic        clk, nrst;
	logic [4:0]  row_addr;
	logic [3:0]  score_tens, score_ones, life_ones;
	logic [1:0]  arrow_dir;
	logic        ghost_frame, cat_frame;
	logic        game_over_lose, game_over_win;
	logic        load_we, load_done;
	logic [9:0]  load_addr;
	logic        init_we;
	logic [13:0] addr;
	logic        fully_loaded_en;
	logic [6:0]  pixel_ff_en;
	logic [7:0]  face_ff_en;
	logic        init_done;

	typedef enum logic [1:0] { S0_WAIT, S1_INIT, S2_READ } statetype;

	spram_controller dut(.clk, .nrst, .row_addr, .score_tens, .score_ones, .life_ones, .arrow_dir,
	                     .ghost_frame, .cat_frame, .game_over_lose, .game_over_win,
	                     .load_we, .load_addr, .load_done,
	                     .init_we, .addr, .fully_loaded_en, .pixel_ff_en, .face_ff_en, .init_done);

	// generate clock (10 ns period)
	always begin
		clk = 0; #5;
		clk = 1; #5;
	end

	initial begin
		row_addr = 5'd2; score_tens = 4'd3; score_ones = 4'd5; life_ones = 4'd2; arrow_dir = 2'd1;
		ghost_frame = 0; cat_frame = 0; game_over_lose = 0; game_over_win = 0;
		load_we = 0; load_addr = 10'd0; load_done = 0;
		nrst = 0; #22 nrst = 1;

		// check outputs: waiting after reset
		assert (dut.state == S0_WAIT && init_done == 1'b0) $display("PASSED! controller in S0_WAIT after reset at time %0t", $time);
			else $error("FAILED! controller should be in S0_WAIT at time %0t", $time);

		// S0_WAIT lasts 16 clocks, then S1_INIT
		wait (dut.state == S1_INIT);
		#2;
		assert (init_we == 1'b0) $display("PASSED! now in S1_INIT, no write without load_we at time %0t", $time);
			else $error("FAILED! init_we should be 0 without load_we at time %0t", $time);

		// a write from sprite_spi_loader passes straight to the SPRAM
		load_we = 1; load_addr = 10'h123;
		#1;
		assert (init_we == 1'b1 && addr == 14'h0123) $display("PASSED! load_we -> init_we, addr = 0x0123 at time %0t", $time);
			else $error("FAILED! expected init_we = 1, addr = 0x0123, got %b, %h at time %0t", init_we, addr, $time);
		#10 load_we = 0;

		// stays in S1_INIT until load_done
		#100;
		assert (dut.state == S1_INIT && init_done == 1'b0) $display("PASSED! still in S1_INIT while load_done = 0 at time %0t", $time);
			else $error("FAILED! should stay in S1_INIT until load_done at time %0t", $time);

		load_done = 1;
		wait (dut.state == S2_READ);

		// ---------------- game sprite prefetch for row 2 ----------------
		wait (dut.cnt == 8'd1); #1;
		assert (init_done == 1'b1) $display("PASSED! init_done high once prefetching at time %0t", $time);
			else $error("FAILED! init_done should be high in S2_READ at time %0t", $time);
		assert (addr == {7'd0, 4'd3, 3'd0}) $display("PASSED! cnt 1: score tens digit address at time %0t", $time);
			else $error("FAILED! cnt 1: addr = %h, expected score tens digit 3 row 0 at time %0t", addr, $time);

		#10; // cnt 2
		assert (pixel_ff_en == 7'b0000001) $display("PASSED! cnt 2: tens staging flop enabled at time %0t", $time);
			else $error("FAILED! cnt 2: pixel_ff_en = %b at time %0t", pixel_ff_en, $time);

		#10; // cnt 3
		assert (addr == {7'd0, 4'd5, 3'd0}) $display("PASSED! cnt 3: score ones digit address at time %0t", $time);
			else $error("FAILED! cnt 3: addr = %h, expected score ones digit 5 at time %0t", addr, $time);

		#20; // cnt 5
		assert (addr == {7'd0, 4'd2, 3'd0}) $display("PASSED! cnt 5: life digit address at time %0t", $time);
			else $error("FAILED! cnt 5: addr = %h, expected life digit 2 at time %0t", addr, $time);

		#20; // cnt 7
		assert (addr == {7'b1, 1'b0, 2'd1, 4'd0}) $display("PASSED! cnt 7: arrow address at time %0t", $time);
			else $error("FAILED! cnt 7: addr = %h, expected arrow dir 1 at time %0t", addr, $time);

		wait (fully_loaded_en == 1'b1); #1;
		assert (dut.cnt == 8'd15 && pixel_ff_en == 7'b0) $display("PASSED! row commit on cnt 15 at time %0t", $time);
			else $error("FAILED! fully_loaded_en at cnt %0d at time %0t", dut.cnt, $time);

		#20; // prefetch done, idle until the row changes
		assert (dut.cnt == 8'd0 && fully_loaded_en == 1'b0) $display("PASSED! controller idle after prefetch at time %0t", $time);
			else $error("FAILED! controller should be idle, cnt = %0d at time %0t", dut.cnt, $time);

		// ---------------- new row starts a new prefetch ----------------
		row_addr = 5'd3;
		wait (dut.cnt == 8'd1); #1;
		assert (addr == {7'd0, 4'd3, 3'd1}) $display("PASSED! row change refetches with digit row 1 at time %0t", $time);
			else $error("FAILED! row 3 cnt 1: addr = %h at time %0t", addr, $time);

		// ---------------- game over: fetch the face instead ----------------
		wait (dut.cnt == 8'd0);
		game_over_lose = 1; row_addr = 5'd4;
		wait (dut.cnt == 8'd1); #1;
		assert (addr == {4'd0, 2'b10, 1'b0, 5'd4, 2'd0}) $display("PASSED! game over: top face row q0 address at time %0t", $time);
			else $error("FAILED! game over cnt 1: addr = %h at time %0t", addr, $time);

		#10; // cnt 2
		assert (face_ff_en == 8'b0000_0001 && pixel_ff_en == 7'b0) $display("PASSED! game over: face flop 0 enabled at time %0t", $time);
			else $error("FAILED! game over cnt 2: face_ff_en = %b at time %0t", face_ff_en, $time);

		wait (fully_loaded_en == 1'b1); #1;
		assert (dut.cnt == 8'd17) $display("PASSED! face commit on cnt 17 at time %0t", $time);
			else $error("FAILED! face commit at cnt %0d, expected 17 at time %0t", dut.cnt, $time);

		#100 $stop;
	end
endmodule
