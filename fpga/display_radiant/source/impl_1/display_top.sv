// Jessica Li & Ellen Yu  |  jesli@g.hmc.edu & ellyu@g.hmc.edu  |  11/28/2026
// Top-level wrapper for Target 1 continuous 64x64 sprite display

module display_top (
    input  logic nrst_in,
    output logic R1, G1, B1,
    output logic R2, G2, B2,
    output logic A, B, C, D, E,
    output logic CLK,
    output logic LAT,
    output logic OE
);

    // **************** INTERNAL CONNECTIONS *********************************
    logic        int_osc;
    logic        nrst_sync;
    logic        nrst_int;
    logic        shift_en;

    logic [4:0]  row_addr;
    logic [5:0]  col_addr;
    logic [2:0]  top_rgb;
    logic [2:0]  bot_rgb;

    logic        init_we, fully_loaded_en, init_done;
    logic [3:0]  pixel_ff_en;
    logic [13:0] spram_addr;
    logic [15:0] init_data;
    logic [2:0]  score_tens_row, score_ones_row, life_ones_row;
    logic [15:0] arrow_row_bits;

    // Temporary test values until game logic module is connected
    logic [3:0]  score_tens = 4'd7;
    logic [3:0]  score_ones = 4'd3;
    logic [3:0]  life_ones  = 4'd5;
    logic [1:0]  arrow_dir  = 2'd2; // Up arrow

    // **************** SUBMODULE INSTANTIATIONS *******************************
    // 1. 24 MHz internal high-speed oscillator (41.67 ns period for clean SPRAM timing)
    HSOSC #(
        .CLKHF_DIV("0b01")
    ) u_hfosc (
        .CLKHFPU (1'b1),
        .CLKHFEN (1'b1),
        .CLKHF   (int_osc)
    );

    // 2. 2-FF synchronizer on external reset button
    sync #(.WIDTH(1)) u_sync (
        .clk (int_osc),
        .d   (nrst_in),
        .q   (nrst_sync)
    );

    // 3. Power-On Reset + Button Reset (~1.36 ms hold @ 24 MHz)
    pwr_rst #(
        .WIDTH     (16),
        .MAX_COUNT (32768)
    ) u_pwr_rst (
        .clk      (int_osc),
        .nrst_in  (nrst_sync),
        .nrst_out (nrst_int)
    );

    // 4. Generate 1-cycle shift_en pulse every 8 clocks (24 MHz / 8 = 3 MHz)
    clk_div #(
        .DIVISOR(8)
    ) u_clk_div (
        .clk  (int_osc),
        .nrst (nrst_int),
        .tick (shift_en)
    );

    // 5. Boot-loader ROM for SPRAM initialization
    sprite_init_rom u_sprite_init_rom (
        .addr     (spram_addr[7:0]),
        .data_out (init_data)
    );

    // 6. SPRAM controller & datapath
    spram_controller u_spram_ctrl (
        .clk             (int_osc),
        .nrst            (nrst_int),
        .row_addr        (row_addr),
        .score_tens      (score_tens),
        .score_ones      (score_ones),
        .life_ones       (life_ones),
        .arrow_dir       (arrow_dir),
        .init_we         (init_we),
        .addr            (spram_addr),
        .fully_loaded_en (fully_loaded_en),
        .pixel_ff_en     (pixel_ff_en),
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
        .score_tens_row  (score_tens_row),
        .score_ones_row  (score_ones_row),
        .life_ones_row   (life_ones_row),
        .arrow_row_bits  (arrow_row_bits)
    );

    // 7. Combinational HUD + sprite pixel assembler
    pixel_assembler #(
        .LABEL_COLOR (3'b111),
        .ARROW_COLOR (3'b010)
    ) u_pixel_assembler (
        .row_addr       (row_addr),
        .col_addr       (col_addr),
        .score_tens_row (score_tens_row),
        .score_ones_row (score_ones_row),
        .life_ones_row  (life_ones_row),
        .arrow_row_bits (arrow_row_bits),
        .top_rgb        (top_rgb),
        .bot_rgb        (bot_rgb)
    );

    // 8. 64x64 HUB75 LED matrix driver
    matrix_driver u_matrix_driver (
        .clk        (int_osc),
        .nrst       (nrst_int),
        .shift_en   (shift_en),
        .display_en (init_done),
        .top_rgb    (top_rgb),
        .bot_rgb    (bot_rgb),
        .row_addr   (row_addr),
        .col_addr   (col_addr),
        .R1(R1), .G1(G1), .B1(B1),
        .R2(R2), .G2(G2), .B2(B2),
        .A(A), .B(B), .C(C), .D(D), .E(E),
        .CLK        (CLK),
        .LAT        (LAT),
        .OE         (OE)
    );

endmodule