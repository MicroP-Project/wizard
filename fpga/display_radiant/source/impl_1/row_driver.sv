// Jessica Li & Ellen Yu  |  jesli@g.hmc.edu & ellyu@g.hmc.edu  |
// drives one row-pair top half and bottom half (64 shift clocks + 1 latch clock + 64 dwell clocks)

module row_driver (
    input  logic       clk,          // 24 MHz int_osc
    input  logic       nrst,
    input  logic       shift_en,     // 1-cycle pulse every 8 clocks (3 MHz)
    input  logic       display_en,
    input  logic [2:0] top_rgb,
    input  logic [2:0] bot_rgb,
    output logic [5:0] col_addr,
    output logic       row_done,
    output logic       R1, G1, B1,
    output logic       R2, G2, B2,
    output logic       CLK,
    output logic       LAT,
    output logic       OE
);
    logic [7:0] cnt;
    logic [2:0] sub_cnt;
    logic       shifting, dwelling;

    // 0..7 sub-counter between shift_en ticks for a 50% duty-cycle 3 MHz HUB75 CLK
    always_ff @(posedge clk) begin
        if (!nrst || shift_en)
            sub_cnt <= 3'd0;
        else
            sub_cnt <= sub_cnt + 3'd1;
    end

    // Count 0..128 on shift_en (0..63 = shift pixels, 64 = latch, 65..128 = OE dwell)
    counter #(
        .WIDTH     (8),
        .MAX_COUNT (129)
    ) u_col_cnt (
        .clk   (clk),
        .nrst  (nrst),
        .en    (shift_en),
        .count (cnt)
    );

    assign shifting = (cnt < 8'd64);
    assign dwelling = (cnt >= 8'd65);

    assign col_addr     = cnt[5:0];
    assign row_done     = shift_en && (cnt == 8'd128);
    assign CLK          = shifting && (sub_cnt >= 3'd4);
    assign LAT          = (cnt == 8'd64);
    assign OE           = (dwelling && display_en) ? 1'b0 : 1'b1;

    assign {R1, G1, B1} = shifting ? top_rgb : 3'b000;
    assign {R2, G2, B2} = shifting ? bot_rgb : 3'b000;
endmodule