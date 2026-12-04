// Jessica Li & Ellen Yu  |  jesli@g.hmc.edu & ellyu@g.hmc.edu  |  11/28/2026
// Top-level wrapper for Target 1 continuous 64x64 right-arrow display

module display_top (
    input  logic nrst_in,
    input  logic sck,  // SPI clock from MCU (PB3)
    input  logic sdi,  // MOSI from MCU (PB5)
    output logic sdo,  // MISO to MCU (PB4)
    input  logic cs,   // active-low chip select from MCU (PA8)
    output logic R1, G1, B1,
    output logic R2, G2, B2,
    output logic A, B, C, D, E,
    output logic CLK,
    output logic LAT,
    output logic OE
);

	//**************** internal connections declarations ***********************
    logic        int_osc;
    logic        nrst_sync;
    logic        nrst_int;
    logic        clk_shift;
 
    logic [4:0]  row_addr;
    logic [5:0]  col_addr;
    logic [2:0]  top_rgb;
    logic [2:0]  bot_rgb;

    logic [7:0]  packet;
    logic [2:0]  cs_sync;
    logic        cs_rise;

	// **************** SUBMODULE INSTANTIATIONS *******************************
    // 1. 48 MHz internal high-speed oscillator
    HSOSC #(
        .CLKHF_DIV("0b01") // 0b01 0b00
    ) u_hfosc (
        .CLKHFPU(1'b1),
        .CLKHFEN(1'b1),
        .CLKHF(int_osc)
    );

    // 2. 2-FF synchronizer on Pin 34 external reset button
    sync #(.WIDTH(1)) u_sync (
        .clk(int_osc),
        .d(nrst_in),
        .q(nrst_sync)
    );

    // 3. Power-On Reset + Button Reset (~1.36 ms hold @ 48 MHz)
    pwr_rst #(
		.WIDTH(26), 
		.MAX_COUNT(65536)
	) u__pwr_rst (
		.clk(int_osc), 
		.nrst_in(nrst_sync),
		.nrst_out(nrst_int)
	);
	

    // 4. Divide 24 MHz down to 3 MHz shift clock
    clk_div #(
        .DIVISOR(8)
    ) u_clk_div (
        .clk_in(int_osc),
        .nrst(nrst_int),
        .clk_out(clk_shift)
    );

    // SPI receiver: packet updates on the rising edge of cs
    // packet = {2'b00, next_spell[1:0], timeout, wrong, right}
    fpga_spi #(.N(8)) spi(.sck, .sdi, .sdo, .cs, .packet);

    // bring cs into the clk domain (2 flops for metastability + 1 for edge detect)
    always_ff @(posedge int_osc)
        cs_sync <= {cs_sync[1:0], cs};

    // end of a packet; packet was latched on the real cs edge a few clks ago, so it is stable now
    assign cs_rise = cs_sync[1] & ~cs_sync[2];

    logic [7:0] score_count_ones;
	logic [7:0] score_count_tens;
    logic [3:0] life_count;

    // correct
    always_ff @(posedge int_osc)
        if (~nrst_int) begin
			score_count_ones <= 8'b0;
			score_count_tens <= 8'b0;
			end
        else if (cs_rise && packet[0]) begin
			if (score_count_ones == 8'd9) begin
				score_count_ones <= 8'd0;
				score_count_tens <= score_count_tens + 8'd1;
			end else begin
				score_count_ones <= score_count_ones + 8'd1;
			end
		end

    // wrong spell -> arrow turns red for 0.1 s (pixel_assembler uses WRONG_COLOR while wrong_flash = 1)
    logic wrong_flash;
    flash_timer #(
        .CLK_HZ   (24_000_000),
        .FLASH_MS (100)
    ) u_wrong_flash (
        .clk     (int_osc),
        .nrst    (nrst_int),
        .trigger (cs_rise && packet[1]),
        .flash   (wrong_flash)
    );

    // always_ff @(posedge int_osc)
    //     if (nrst_int)                  life_count <= 8'b0;
    //     else if (cs_rise && packet[1]) life_count <= life_count - 8'b1;
    
    // timeout (stops at 0 so it can't wrap around to 15 after game over)
    always_ff @(posedge int_osc)
        if (~nrst_int)                  life_count <= 4'd3;
        else if (cs_rise && packet[2] && life_count != 4'd0) life_count <= life_count - 4'b1;

    // game over: lives hit 0 -> show the face sprite until the FPGA is reset
    logic game_over;
    assign game_over = (life_count == 4'd0);
    

    logic        init_we, fully_loaded_en, init_done;
    logic [6:0]  pixel_ff_en;
    logic [13:0] spram_addr;
    logic [15:0] init_data;
    logic        load_we, load_done;
    logic [9:0]  load_addr;
    logic [7:0]  face_ff_en;
    logic [63:0] face_top_bits, face_bot_bits;
    logic [2:0]  score_tens_row, score_ones_row, life_ones_row;
    logic [15:0] arrow_row_bits, ghost_row_bits;
	logic [19:0] cat_row_bits;
    logic [4:0]  ghost_x;
    logic        ghost_frame, cat_frame;

    // Ghost walks 1/3 of the screen left in 5 s, swapping frames each step.
    // Restarts with each new round, same as the MCU's 5 s round timer (TIMEOUT_MS):
    // the first packet, a "right" or a "timeout" starts a new round; "wrong" does not.
    ghost_animator #(
        .CLK_HZ  (24_000_000),
        .MOVE_MS (5000),
        .STEPS   (21)
    ) u_ghost_anim (
        .clk         (int_osc),
        .nrst        (nrst_int),
        .restart     (cs_rise && !packet[1] && !packet[5]),
        .ghost_x     (ghost_x),
        .ghost_frame (ghost_frame)
    );

    // Sprite table comes from the MCU over SPI at boot (replaces sprite_init_rom).
    // Listens on the same pins as fpga_spi; game packets are ignored by this module.
    sprite_spi_loader u_sprite_loader (
        .clk       (int_osc),
        .nrst      (nrst_int),
        .sck       (sck),
        .sdi       (sdi),
        .cs        (cs),
        .load_we   (load_we),
        .load_addr (load_addr),
        .load_data (init_data),
        .load_done (load_done)
    );

    // Synchronize row_addr from clk_shift domain into 48 MHz int_osc domain
    logic [4:0] row_addr_sync;
    sync #(.WIDTH(5)) u_row_sync (
        .clk (int_osc),
        .d   (row_addr),
        .q   (row_addr_sync)
    );

    // Temporary test values until game logic module is connected
    logic [3:0] score_tens;
	logic [3:0] score_ones;

	assign score_tens = score_count_tens[3:0];
	assign score_ones = score_count_ones[3:0];
    // logic [3:0] life_ones  = ;
    // logic [1:0] arrow_dir  = ; // Up arrow

    spram_controller u_spram_ctrl (
        .clk             (int_osc),
        .nrst            (nrst_int),
        .row_addr        (row_addr_sync),
        .score_tens      (score_tens),
        .score_ones      (score_ones),
        .life_ones       (life_count), // originally life_ones, should change when clean up code and stuff
        .arrow_dir       (packet[4:3]), // originally arrow_dir
        .ghost_frame     (ghost_frame),
		.cat_frame       (packet[5]),  // FROM MCU SPI PACKET 
        .game_over       (game_over),
        .load_we         (load_we),
        .load_addr       (load_addr),
        .load_done       (load_done),
        .init_we         (init_we),
        .addr            (spram_addr),
        .fully_loaded_en (fully_loaded_en),
        .pixel_ff_en     (pixel_ff_en),
        .face_ff_en      (face_ff_en),
        .init_done       (init_done)
    );

    spram_datapath u_spram_dp (
        .clk             (int_osc),
        .nrst            (nrst_int),
        .init_we         (init_we),
        .addr            (spram_addr),
        .data_in         (init_data),
        .fully_loaded_en (fully_loaded_en),
        .pixel_ff_en     (pixel_ff_en),
        .face_ff_en      (face_ff_en),
        .score_tens_row  (score_tens_row),
        .score_ones_row  (score_ones_row),
        .life_ones_row   (life_ones_row),
        .arrow_row_bits  (arrow_row_bits),
		.ghost_row_bits  (ghost_row_bits),
		.cat_row_bits    (cat_row_bits),
        .face_top_bits   (face_top_bits),
        .face_bot_bits   (face_bot_bits)
    );

    pixel_assembler #(
        .LABEL_COLOR (3'b111),
        .ARROW_COLOR (3'b010),
        .WRONG_COLOR (3'b100),
        .FACE_COLOR  (3'b111)
    ) u_pixel_assembler (
        .row_addr       (row_addr),
        .col_addr       (col_addr),
        .score_tens_row (score_tens_row),
        .score_ones_row (score_ones_row),
        .life_ones_row  (life_ones_row),
        .arrow_row_bits (arrow_row_bits),
		.ghost_row_bits  (ghost_row_bits),
		.cat_row_bits   (cat_row_bits),
        .wrong_flash    (wrong_flash),
        .game_over      (game_over),
        .face_top_bits  (face_top_bits),
        .face_bot_bits  (face_bot_bits),
        .ghost_x        (ghost_x),
        .top_rgb        (top_rgb),
        .bot_rgb        (bot_rgb)
    );

    // 6. 64x64 HUB75 LED matrix driver
    matrix_driver u_matrix_driver (
        .clk_shift(clk_shift),
        .nrst(nrst_int),
        .display_en(init_done),
        .top_rgb(top_rgb),
        .bot_rgb(bot_rgb),
        .row_addr(row_addr),
        .col_addr(col_addr),
        .R1(R1), .G1(G1), .B1(B1),
        .R2(R2), .G2(G2), .B2(B2),
        .A(A), .B(B), .C(C), .D(D), .E(E),
        .CLK(CLK),
        .LAT(LAT),
        .OE(OE)
    );

endmodule
