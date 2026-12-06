// Jessica Li & Ellen Yu  |  jesli@g.hmc.edu & ellyu@g.hmc.edu  |  12/02/2026
// Walks the ghost to the left and flips between its two animation frames.
//
// Every STEP_CYCLES clocks the ghost moves 1 column left (ghost_x + 1) and swaps frame
// (ghost_frame toggles), so it covers STEPS columns in MOVE_MS:
//   64-column screen / 3 = 21 columns in 5000 ms -> one step every ~238 ms (~4 Hz walk).
// After the last step it wraps back to the start. `restart` sends it back to the start
// immediately (display_top pulses it when a new round starts).
//
// ghost_x is a left offset in columns: 0 = start position, STEPS = 1/3 of the screen left.
// ghost_frame selects the frame bit `s` of the ghost's SPRAM address (1_0_s_rrrrr_h).

module ghost_animator #(
    parameter int CLK_HZ  = 24_000_000,   // int_osc: HSOSC with CLKHF_DIV = 0b01 -> 24 MHz
    parameter int MOVE_MS = 5000,         // time to cross STEPS columns
    parameter int STEPS   = 21            // 64 / 3 columns
) (
    input  logic       clk,
    input  logic       nrst,              // active-low synchronized reset
    input  logic       restart,           // 1-cycle pulse: go back to the start position
    output logic [4:0] ghost_x,           // 0..STEPS columns moved left
    output logic       ghost_frame        // 0 / 1: which ghost frame to draw
);
    localparam int STEP_CYCLES = (CLK_HZ / 1000) * MOVE_MS / STEPS;   // 5,714,285 at 24 MHz
    localparam int CW          = $clog2(STEP_CYCLES);

    logic [CW-1:0] cnt;

    always_ff @(posedge clk) begin
        if (!nrst || restart) begin
            cnt         <= '0;
            ghost_x     <= 5'd0;
            ghost_frame <= 1'b0;
        end else if (cnt == CW'(STEP_CYCLES - 1)) begin
            cnt         <= '0;
            ghost_frame <= ~ghost_frame;                               // swap frame every step
            ghost_x     <= (ghost_x == 5'(STEPS)) ? 5'd0 : ghost_x + 5'd1;  // move 1 column left
        end else begin
            cnt <= cnt + 1'b1;
        end
    end
endmodule
