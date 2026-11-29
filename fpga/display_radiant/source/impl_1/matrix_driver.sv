module matrix_driver (
    input  logic       clk,          // 48 MHz int_osc
    input  logic       nrst,
    input  logic       shift_en,     // 1-cycle pulse every 16 clocks
    input  logic       display_en,
    input  logic [2:0] top_rgb,
    input  logic [2:0] bot_rgb,
    output logic [4:0] row_addr,
    output logic [5:0] col_addr,
    output logic       R1, G1, B1,
    output logic       R2, G2, B2,
    output logic       A, B, C, D, E,
    output logic       CLK,
    output logic       LAT,
    output logic       OE
);
    logic row_done;

    counter #(
        .WIDTH     (5),
        .MAX_COUNT (32)
    ) u_row_cnt (
        .clk   (clk),
        .nrst  (nrst),
        .en    (row_done),
        .count (row_addr)
    );

    assign {E, D, C, B, A} = row_addr;

    row_driver u_row_driver (
        .clk        (clk),
        .nrst       (nrst),
        .shift_en   (shift_en),
        .display_en (display_en),
        .top_rgb    (top_rgb),
        .bot_rgb    (bot_rgb),
        .col_addr   (col_addr),
        .row_done   (row_done),
        .R1(R1), .G1(G1), .B1(B1),
        .R2(R2), .G2(G2), .B2(B2),
        .CLK        (CLK),
        .LAT        (LAT),
        .OE         (OE)
    );
endmodule