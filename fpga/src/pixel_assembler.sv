// Jessica Li & Ellen Yu  |  jesli@g.hmc.edu & ellyu@g.hmc.edu  |
// pixel_assembler takes in the fully loaded spram sprite pieces for the selected 2 rows,
// then takes that info and the pixel location (row, col) to figure out what top RGB and bot RGB to give to matrix_driver

module pixel_assembler #(
    parameter logic [2:0] LABEL_COLOR   = 3'b111, // White text
	parameter logic [2:0] ARROW_COLOR = 3'b100  // Red arrow
) (
    input  logic [4:0]  row_addr,        // 0..31 from matrix_driver, keeps track of which row pair is selected
	input  logic [5:0]  col_addr,        // 0..63 from matrix_driver, keeps track of which column is being shifted
    input  logic [2:0]  score_tens_row,  // 3-bit row slice from SPRAM sprite register (# digits are 3 bits wide and 5 bits tall
    input  logic [2:0]  score_ones_row,  // 3-bit row slice from SPRAM sprite register
    input  logic [2:0]  life_ones_row,   // 3-bit row slice from SPRAM sprite register
    input  logic [15:0] arrow_row_bits,  // Up to 16-bit wide arrow slice from SPRAM
    output logic [2:0] top_rgb,        // {R1, G1, B1}
    output logic [2:0] bot_rgb         // {R2, G2, B2}
);
    logic [22:0] score_bitmap;
    logic [18:0] life_bitmap;
	
	// Hardcoded 1-bit row slices for "SCORE:" (rows 2..6), each letter is 3 pixels wide, 5 pixels tall. it should have a gap of 2 rows from the top and 2 columns from the left
    always_comb begin
        case (row_addr)
            //                      S   C   O   R   E   :
            5'd2:    score_bitmap = 23'b111_0_111_0_111_0_110_0_111_0_000;
            5'd3:    score_bitmap = 23'b100_0_100_0_101_0_101_0_100_0_010;
            5'd4:    score_bitmap = 23'b111_0_100_0_101_0_110_0_111_0_000;
            5'd5:    score_bitmap = 23'b001_0_100_0_101_0_101_0_100_0_010;
            5'd6:    score_bitmap = 23'b111_0_111_0_111_0_101_0_111_0_000;
            default: score_bitmap = 23'b0;
        endcase
    end

    // Hardcoded 1-bit row slices for "LIFE:" (rows 8..12)
    always_comb begin
        case (row_addr)
            //                     L   I   F   E   :
            5'd8:    life_bitmap = 19'b100_0_111_0_111_0_111_0_000;
            5'd9:    life_bitmap = 19'b100_0_010_0_100_0_100_0_010;
            5'd10:   life_bitmap = 19'b100_0_010_0_111_0_111_0_000;
            5'd11:   life_bitmap = 19'b100_0_010_0_100_0_100_0_010;
            5'd12:   life_bitmap = 19'b111_0_111_0_100_0_111_0_000;
            default: life_bitmap = 19'b0;
        endcase
    end
	
	
	// Assumptions: the inputs from SPRAM are the right row (selected row)
    always_comb begin
        // 1. Default pixel pair to be black (off)
        top_rgb = 3'b000;
        bot_rgb = 3'b000;

        // 2. Is it in the SCORE rows? (matrix rows 2 to 6)
        if (row_addr >= 5'd2 && row_addr <= 5'd6) begin
            // 2a. "SCORE:" label -> cols 2..24 (23 pixels)
            if (col_addr >= 6'd2 && col_addr <= 6'd24)
                top_rgb = score_bitmap[6'd24 - col_addr] ? LABEL_COLOR : 3'b000;
            // Score tens digit -> cols 26..28 (3 pixels)
            else if (col_addr >= 6'd26 && col_addr <= 6'd28)
                top_rgb = score_tens_row[6'd28 - col_addr] ? LABEL_COLOR : 3'b000;
            // Score ones digit -> cols 30..32 (3 pixels)
            else if (col_addr >= 6'd30 && col_addr <= 6'd32)
                top_rgb = score_ones_row[6'd32 - col_addr] ? LABEL_COLOR : 3'b000;
        end

        // 3. Is it in the LIFE rows? (matrix rows 8..12)
        else if (row_addr >= 5'd8 && row_addr <= 5'd12) begin
            // 3a. "LIFE:" label -> cols 2..20 (19 pixels)
            if (col_addr >= 6'd2 && col_addr <= 6'd20)
                top_rgb = life_bitmap[6'd20 - col_addr] ? LABEL_COLOR : 3'b000;
            // Life ones digit -> cols 22..24 (3 pixels)
            else if (col_addr >= 6'd22 && col_addr <= 6'd24)
                top_rgb = life_ones_row[6'd24 - col_addr] ? LABEL_COLOR : 3'b000;
        end

        // 4. Is it a row that selects the Arrow rows (12x12)? (matrix rows 50..61 -> row_addr 18..29)
        if (row_addr >= 5'd18 && row_addr <= 5'd29) begin
            // 4a. Centered horizontally on cols 26..37 (12 pixels wide: 26 + 12 - 1 = 37)
            if (col_addr >= 6'd26 && col_addr <= 6'd37)
                bot_rgb = arrow_row_bits[6'd37 - col_addr] ? ARROW_COLOR : 3'b000;
        end
    end
endmodule

