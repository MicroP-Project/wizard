// Jessica Li & Ellen Yu  |  jesli@g.hmc.edu & ellyu@g.hmc.edu  |  11/28/2026
// Datapath for the SPRAM memory controller. Handles writes from sprite_spi_loader and reads for pixel_assembler.
// Made up of a few stages of registers to collect the sprite slices for a row-pair, and then commit them all together once the full row-pair is loaded.

module spram_datapath (
    input  logic        clk,             // 24 MHz system clock
    input  logic        nrst,            // Active-low reset
    // Input signals from controller
    input  logic        init_we,
    input  logic [13:0] addr,
    input  logic [15:0] data_in,
    input  logic        fully_loaded_en, // Pulses when all 5 sprite slices for the row-pair are ready
    input  logic [6:0]  pixel_ff_en,     // [0]=tens, [1]=ones, [2]=life, [3]=arrow, [4]=ghost, [5]=cat0, [6]=cat1
    input  logic [7:0]  face_ff_en,      // [0..3] = top face row q0..q3, [4..7] = bottom face row q0..q3
    // Outputs to pixel_assembler
    output logic [2:0]  score_tens_row,  // 3-bit row slice from SPRAM sprite register
    output logic [2:0]  score_ones_row,  // 3-bit row slice from SPRAM sprite register
    output logic [2:0]  life_ones_row,   // 3-bit row slice from SPRAM sprite register
    output logic [15:0] arrow_row_bits,   // Up to 16-bit wide arrow slice from SPRAM
	output logic [15:0] ghost_row_bits,   // ghost row, pixels 15..0 (the h=1 word; pixel 16 not read yet)
	output logic [19:0] cat_row_bits,    // cat row, pixels need to be read by two SPRAM reads instead of one 16-bit SPRAM read
    output logic [63:0] face_top_bits,    // game-over face, top-half row (bit 63 = column 0)
    output logic [63:0] face_bot_bits     // game-over face, bottom-half row (bit 63 = column 0)
);
    logic [15:0] rdata;

    // Staging registers that collect each sprite slice one by one during the row prefetch
    logic [2:0]  tens_stage;
    logic [2:0]  ones_stage;
    logic [2:0]  life_stage;
    logic [15:0] arrow_stage;
	logic [15:0] ghost_stage;
	logic [3:0] cat0_stage; // left most 4 pixels
	logic [15:0] cat1_stage; // right most 16 pixels (cat0 and cat1 make the 20 pixels that the cat sprite takes up per row
    logic [127:0] face_stage;   // {top q0, q1, q2, q3, bottom q0, q1, q2, q3}

    // Lattice Radiant SP256K primitive (16K x 16-bit SPRAM)
    SP256K u_spram (
        .AD       (addr),
        .DI       (data_in),
        .MASKWE   (4'b1111),
        .WE       (init_we),
        .CS       (1'b1),
        .CK       (clk),
        .STDBY    (1'b0),
        .SLEEP    (1'b0),
        .PWROFF_N (1'b1),
        .DO       (rdata)
    );

    // Stage 1: Capture each 16-bit SPRAM read into its corresponding sprite slice register
    enable_flop #(.FLOP_SIZE(3)) u_tens_stage_ff (
        .clk(clk), .nreset(nrst), .enable(pixel_ff_en[0]),
        .d_in(rdata[2:0]), .d_out(tens_stage)
    );

    enable_flop #(.FLOP_SIZE(3)) u_ones_stage_ff (
        .clk(clk), .nreset(nrst), .enable(pixel_ff_en[1]),
        .d_in(rdata[2:0]), .d_out(ones_stage)
    );

    enable_flop #(.FLOP_SIZE(3)) u_life_stage_ff (
        .clk(clk), .nreset(nrst), .enable(pixel_ff_en[2]),
        .d_in(rdata[2:0]), .d_out(life_stage)
    );

    enable_flop #(.FLOP_SIZE(16)) u_arrow_stage_ff (
        .clk(clk), .nreset(nrst), .enable(pixel_ff_en[3]),
        .d_in(rdata), .d_out(arrow_stage)
    );
	
	enable_flop #(.FLOP_SIZE(16)) u_ghost_stage_ff (
        .clk(clk), .nreset(nrst), .enable(pixel_ff_en[4]),
        .d_in(rdata), .d_out(ghost_stage)
    );
	
	enable_flop #(.FLOP_SIZE(4)) u_cat0_stage_ff (
        .clk(clk), .nreset(nrst), .enable(pixel_ff_en[5]),
        .d_in(rdata[3:0]), .d_out(cat0_stage)
    );
	
	enable_flop #(.FLOP_SIZE(16)) u_cat1_stage_ff ( // right most 16 pixels (cat0 and cat1 make the 20 pixels that the cat sprite takes up per row
        .clk(clk), .nreset(nrst), .enable(pixel_ff_en[6]),
        .d_in(rdata), .d_out(cat1_stage)
    );

    // Game-over face: 8 words per row-pair. Word i lands in face_stage, leftmost first.
    genvar i;
    generate
        for (i = 0; i < 8; i++) begin : g_face_stage
            enable_flop #(.FLOP_SIZE(16)) u_face_stage_ff (
                .clk(clk), .nreset(nrst), .enable(face_ff_en[i]),
                .d_in(rdata), .d_out(face_stage[127 - 16*i -: 16])
            );
        end
    endgenerate

    // Stage 2: Commit all 5 slices together once the full row-pair is loaded
    enable_flop #(.FLOP_SIZE(61)) u_row_commit_ff (
        .clk    (clk),
        .nreset (nrst),
        .enable (fully_loaded_en),
        .d_in   ({tens_stage, ones_stage, life_stage, arrow_stage, ghost_stage, {cat0_stage, cat1_stage}}),
        .d_out  ({score_tens_row, score_ones_row, life_ones_row, arrow_row_bits, ghost_row_bits, cat_row_bits})
    );

    // Commit the face rows on the same pulse (during game over only the face is refetched)
    enable_flop #(.FLOP_SIZE(128)) u_face_commit_ff (
        .clk    (clk),
        .nreset (nrst),
        .enable (fully_loaded_en),
        .d_in   (face_stage),
        .d_out  ({face_top_bits, face_bot_bits})
    );

endmodule