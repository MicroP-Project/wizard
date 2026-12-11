// Jessica Li & Ellen Yu  |  jesli@g.hmc.edu & ellyu@g.hmc.edu  |  12/8/2026
// Top-level module for FPGA project. Instantiates submodules for SPI, game logic, 
//sprite RAM controller, pixel assembler, and matrix driver.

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
    logic        nrst_int;
 
    logic [4:0]  row_addr;
    logic [5:0]  col_addr;
    logic [2:0]  top_rgb;
    logic [2:0]  bot_rgb;

    logic [7:0]  packet;
    logic        cs_rise;

	// **************** SUBMODULE INSTANTIATIONS *******************************
    // 24 MHz internal high-speed oscillator
    HSOSC #(
        .CLKHF_DIV("0b01") // 0b01 for 24 Mhz, 0b00 for 48 Mhz
    ) u_hfosc (
        .CLKHFPU(1'b1),
        .CLKHFEN(1'b1),
        .CLKHF(int_osc)
    );

    // Power-On Reset + Button Reset (~2.72 ms hold @ 24 MHz)
    pwr_rst #(
		.WIDTH(26), 
		.MAX_COUNT(65536)
	) u__pwr_rst (
		.clk(int_osc), 
		.nrst_in(nrst_in),
		.nrst_out(nrst_int)
	);
	
    // SPI receiver: packet updates on the rising edge of cs
    // packet = {2'b00, next_spell[1:0], timeout, wrong, right}
    fpga_spi #(.N(8)) spi (
		.sck, 
		.sdi, 
		.sdo, 
		.cs, 
		.packet
	);
	
	// synchronizes cs and detects rising edge of cs (used in score keeper, wrong flash, ghost animator)
	rise_edge_sync u_cs_sync (
		.clk      (int_osc),
		.d        (cs),
		.sync_out (),        // leave unconnected since it is unused
		.rise     (cs_rise)
	);
	
	logic [3:0] score_tens;
	logic [3:0] score_ones;
    logic [3:0] life_count;
	logic game_over_lose, game_over_win;
	logic new_game;   // button pressed after game over -> score/lives reset

	game_logic u_game_logic(
		.clk(int_osc),
		.nrst(nrst_int),
		.cs_rise,
		.time_out(packet[2]),
		.correct_spell(packet[0]),
		.button(packet[5]),
		.score_tens,
		.score_ones,
		.life_count,
		.game_over_lose,
		.game_over_win,
		.new_game
);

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
    // A new game (button after game over) also sends the ghost back to the start.
    ghost_animator #(
        .CLK_HZ  (24_000_000),
        .MOVE_MS (5000),
        .STEPS   (25)
    ) u_ghost_anim (
        .clk         (int_osc),
        .nrst        (nrst_int),
        .restart     ((cs_rise && !packet[1] && !packet[5]) | new_game),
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

    // Memory controller for sprite RAM. Handles writes from sprite_spi_loader and reads for pixel_assembler.
    spram_controller u_spram_ctrl (
        .clk             (int_osc),
        .nrst            (nrst_int),
        .row_addr        (row_addr),  // same clock domain as matrix_driver, no sync needed
        .score_tens      (score_tens),
        .score_ones      (score_ones),
        .life_ones       (life_count), // originally life_ones, should change when clean up code and stuff
        .arrow_dir       (packet[4:3]), // originally arrow_dir
        .ghost_frame     (ghost_frame),
		.cat_frame       (packet[5]),  // FROM MCU SPI PACKET (see MCU code or comment in fpga_spi for packet format)
        .game_over_lose  (game_over_lose),
        .game_over_win   (game_over_win),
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

    // Memory datapath for sprite RAM. Handles writes from sprite_spi_loader and reads for pixel_assembler.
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

    // Pixel assembler: takes in row/col addresses, sprite RAM data, and game state to output RGB values for the matrix driver.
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
		.ghost_row_bits (ghost_row_bits),
		.cat_row_bits   (cat_row_bits),
        .wrong_flash    (wrong_flash),
        .game_over_lose (game_over_lose),
        .game_over_win  (game_over_win),
        .face_top_bits  (face_top_bits),
        .face_bot_bits  (face_bot_bits),
        .ghost_x        (ghost_x),
        .top_rgb        (top_rgb),
        .bot_rgb        (bot_rgb)
    );

    // 64x64 HUB75 LED matrix driver (3 MHz panel CLK made with enables, 24 MHz / 8)
    // The matrix driver takes in the top and bottom RGB values from pixel_assembler, along with row and column addresses, and outputs the appropriate signals to drive the LED matrix.
    matrix_driver #(
        .SHIFT_DIV(8)
    ) u_matrix_driver (
        .clk(int_osc),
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
