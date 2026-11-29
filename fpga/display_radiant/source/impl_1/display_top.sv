// Jessica Li & Ellen Yu  |  jesli@g.hmc.edu & ellyu@g.hmc.edu  |  11/28/2026
// Top-level wrapper for Target 1 continuous 64x64 right-arrow display

module display_top (
    input  logic nrst_in,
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
    logic [15:0] por_cnt = 16'd0;
    logic        nrst_int;
    logic        clk_shift;

    logic [4:0]  row_addr;
    logic [5:0]  col_addr;
    logic [2:0]  top_rgb;
    logic [2:0]  bot_rgb;
	
	// **************** SUBMODULE INSTANTIATIONS *******************************
    // 1. 48 MHz internal high-speed oscillator
    HSOSC #(
        .CLKHF_DIV("0b00")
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
	

    // 4. Divide 48 MHz down to 3 MHz shift clock
    clk_div #(
        .DIVISOR(16)
    ) u_clk_div (
        .clk_in(int_osc),
        .nrst(nrst_int),
        .clk_out(clk_shift)
    );

    // 5. Pixel source 
    // Dummy sprite slices to verify alignment without SPRAM
    logic [2:0]  test_tens_row;
    logic [2:0]  test_ones_row;
    logic [2:0]  test_life_row;
    logic [15:0] test_arrow_row;

    always_comb begin
        // Dummy digit "7" on rows 2..6
        case (row_addr)
            5'd2:    test_tens_row = 3'b111;
            5'd3:    test_tens_row = 3'b001;
            5'd4:    test_tens_row = 3'b001;
            5'd5:    test_tens_row = 3'b001;
            5'd6:    test_tens_row = 3'b001;
            default: test_tens_row = 3'b000;
        endcase

        // Dummy digit "3" on rows 2..6
        case (row_addr)
            5'd2:    test_ones_row = 3'b111;
            5'd3:    test_ones_row = 3'b001;
            5'd4:    test_ones_row = 3'b111;
            5'd5:    test_ones_row = 3'b001;
            5'd6:    test_ones_row = 3'b111;
            default: test_ones_row = 3'b000;
        endcase

        // Dummy digit "5" on rows 8..12
        case (row_addr)
            5'd8:    test_life_row = 3'b111;
            5'd9:    test_life_row = 3'b100;
            5'd10:   test_life_row = 3'b111;
            5'd11:   test_life_row = 3'b001;
            5'd12:   test_life_row = 3'b111;
            default: test_life_row = 3'b000;
        endcase

        // Dummy 12x12 arrow on row_addr 18..29 (uses lower 12 bits)
        case (row_addr)
            5'd18, 5'd29: test_arrow_row = 16'h0060; // ..##..
            5'd19, 5'd28: test_arrow_row = 16'h00F0; // .####.
            5'd20, 5'd27: test_arrow_row = 16'h01F8; // ######
            5'd21, 5'd26: test_arrow_row = 16'h03FC;
            5'd22, 5'd25: test_arrow_row = 16'h00F0;
            5'd23, 5'd24: test_arrow_row = 16'h00F0;
            default:      test_arrow_row = 16'h0000;
        endcase
    end

    // Replace u_arrow_rom with u_pixel_assembler
    pixel_assembler #(
        .LABEL_COLOR (3'b111),
        .ARROW_COLOR (3'b100)
    ) u_pixel_assembler (
        .row_addr       (row_addr),
        .col_addr       (col_addr),
        .score_tens_row (test_tens_row),
        .score_ones_row (test_ones_row),
        .life_ones_row  (test_life_row),
        .arrow_row_bits (test_arrow_row),
        .top_rgb        (top_rgb),
        .bot_rgb        (bot_rgb)
    );

    // 6. 64x64 HUB75 LED matrix driver
    matrix_driver u_matrix_driver (
        .clk_shift(clk_shift),
        .nrst(nrst_int),
        .display_en(1'b1),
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
