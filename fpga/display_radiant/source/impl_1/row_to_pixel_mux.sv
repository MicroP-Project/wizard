// Jessica Li & Ellen Yu  |  jesli@g.hmc.edu & ellyu@g.hmc.edu  |
// Combinational column selector: outputs 1 top pixel (rgb) and 1 bottom pixel (rgb)
// from the current 2x64x3 row-pair buffer for matrix_driver.
module row_to_pixel_mux (
    input  logic [2:0] top_row [0:63], // 64x3 bits for top half (rows 0..31)
    input  logic [2:0] bot_row [0:63], // 64x3 bits for bottom half (rows 32..63)
    input  logic [5:0] col_addr,       // 0..63 from matrix_driver
    output logic [2:0] top_rgb,        // {R1, G1, B1}
    output logic [2:0] bot_rgb         // {R2, G2, B2}
);
    assign top_rgb = top_row[col_addr];
    assign bot_rgb = bot_row[col_addr];
endmodule