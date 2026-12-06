// Jessica Li & Ellen Yu  |  jesli@g.hmc.edu & ellyu@g.hmc.edu  |
// drives one row-pair top half and bottom half (64 shift clocks + 1 latch clock + 64 dwell clocks)
// Everything runs on the single system clock. shift_en pulses once per panel CLK
// half-period; each pulse is alternately a rising or falling edge of the panel CLK.

module row_driver (
    input  logic       clk,
    input  logic       nrst,
    input  logic       shift_en,    // 1 sys-clk pulse per panel CLK half-period
    input  logic       display_en,
    input  logic [2:0] top_rgb,
    input  logic [2:0] bot_rgb,
    output logic [5:0] col_addr,
    output logic       row_done,    // 1-cycle pulse when the 129-clock row cycle ends
    output logic       R1, G1, B1,
    output logic       R2, G2, B2,
    output logic       CLK,
    output logic       LAT,
    output logic       OE
);
    logic [7:0] cnt;
	logic shifting, dwelling;
    logic phase;   // 0: next shift_en is a rising edge, 1: next shift_en is a falling edge
    logic advance; // falling edge of the panel CLK: move to the next column

    assign advance = shift_en && phase; 
    // Count 0..128, advancing once per panel CLK period (on its falling edge)
    counter #(
        .WIDTH     (8),
        .MAX_COUNT (129)
    ) u_col_cnt (
        .clk   (clk),
        .nrst  (nrst),
        .en    (advance),
        .count (cnt)
    );

    assign shifting = (cnt < 8'd64); // still shifting info bits into the row of 64 pixels
    assign dwelling = (cnt >= 8'd65); // hold OE (turn LEDs on for that row for as long as this)

    assign col_addr = cnt[5:0];
    assign row_done = advance && (cnt == 8'd128);

    // All panel outputs come straight from flops: no glitches, fully timed.
    // cnt changes on a falling edge; RGB/LAT/OE settle one sys clock later,
    // well before CLK rises half a panel period later.
    always_ff @(posedge clk) begin
        if (~nrst) begin
            phase        <= 1'b0;
            CLK          <= 1'b0;
            LAT          <= 1'b0;
            OE           <= 1'b1;   // LEDs off
            {R1, G1, B1} <= 3'b000;
            {R2, G2, B2} <= 3'b000;
        end else begin
            if (shift_en) begin
                phase <= ~phase;
                CLK   <= phase ? 1'b0 : shifting; // fall, or rise only while shifting
            end

            LAT          <= (cnt == 8'd64);
            OE           <= (dwelling && display_en) ? 1'b0 : 1'b1;
            {R1, G1, B1} <= shifting ? top_rgb : 3'b000;
            {R2, G2, B2} <= shifting ? bot_rgb : 3'b000;
        end
    end

endmodule
