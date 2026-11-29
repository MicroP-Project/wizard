// Jessica Li & Ellen Yu  |  jesli@g.hmc.edu & ellyu@g.hmc.edu  |
// row_assembler takes in the fully loaded spram sprite pieces for the selected 2 rows,
// then assembles the pieces into a full row pair to be displayed on the matrix

module row_compositor #(
    parameter logic [2:0] LABEL_COLOR   = 3'b111, // White text
) (
    input  logic [4:0]  row_addr,        // 0..31 from matrix_driver, keeps track of which row pair is selected
    input  logic [2:0]  score_tens_row,  // 3-bit row slice from SPRAM sprite register (# digits are 3 bits wide and 5 bits tall
    input  logic [2:0]  score_ones_row,  // 3-bit row slice from SPRAM sprite register
    input  logic [2:0]  life_ones_row,   // 3-bit row slice from SPRAM sprite register
    input  logic [15:0] arrow_row_bits,  // Up to 16-bit wide arrow slice from SPRAM
    output logic [2:0]  top_row [0:63],  // 64x3 bits for top half (rows 0..31)
    output logic [2:0]  bot_row [0:63]   // 64x3 bits for bottom half (rows 32..63)
);
    logic [22:0] score_bitmap;
    logic [18:0] life_bitmap;

    always_comb begin
        // 1. Default entire row pair to black (off)
        for (int c = 0; c < 64; c++) begin
            top_row[c] = 3'b000;
            bot_row[c] = 3'b000;
        end

        // 2. Hardcoded "SCORE:" (rows 2..6, cols 2..24) + SPRAM digits (cols 26..28, 30..32)
        if (row_addr >= 5'd2 && row_addr <= 5'd6) begin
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

endmodule

