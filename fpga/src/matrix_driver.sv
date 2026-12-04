// Jessica Li & Ellen Yu  |  jesli@g.hmc.edu & ellyu@g.hmc.edu  |  11/28/2026
// 64x64 HUB75 LED matrix scanner (uses row_driver submodule to drive 32 row pairings)
// Runs on the system clock. A divider makes shift_en, a 1-cycle pulse every
// SHIFT_DIV/2 system clocks; row_driver toggles the panel CLK on each pulse,
// so the panel CLK runs at sys clk / SHIFT_DIV (24 MHz / 8 = 3 MHz).

module matrix_driver
    #(parameter int SHIFT_DIV = 8  // sys clocks per panel CLK period. Even integer >= 2
    ) (
    input  logic       clk,
    input  logic       nrst,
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
    localparam int HALF_DIV = SHIFT_DIV / 2;                          // sys clocks per panel CLK half-period
    localparam int DIV_W    = (HALF_DIV > 1) ? $clog2(HALF_DIV) : 1;

    logic [DIV_W-1:0] div_cnt;
    logic shift_en;
    logic row_done;

    // Divider 0..HALF_DIV-1, shift_en pulses once per panel CLK half-period
    counter #(
        .WIDTH     (DIV_W),
        .MAX_COUNT (HALF_DIV)
    ) u_div_cnt (
        .clk   (clk),
        .nrst  (nrst),
        .en    (1'b1),
        .count (div_cnt)
    );

    assign shift_en = (div_cnt == HALF_DIV - 1);

    // Advance row_addr (0..31) each time row_driver finishes a 129-clock row cycle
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
