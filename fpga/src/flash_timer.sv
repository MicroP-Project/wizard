// Jessica Li & Ellen Yu  |  jesli@g.hmc.edu & ellyu@g.hmc.edu  |  12/02/2026
// Stretches a 1-cycle trigger pulse into a flash that stays high for FLASH_MS.
// Used to turn the arrow red for 0.1 s when the player casts a wrong spell.
// Triggering again while the flash is on restarts the full FLASH_MS.

module flash_timer #(
    parameter int CLK_HZ   = 24_000_000,   // int_osc: HSOSC with CLKHF_DIV = 0b01 -> 24 MHz
    parameter int FLASH_MS = 100            // how long the flash lasts
) (
    input  logic clk,
    input  logic nrst,      // active-low synchronized reset
    input  logic trigger,   // 1-cycle pulse: start (or restart) the flash
    output logic flash      // high for FLASH_MS after the last trigger
);
    localparam int FLASH_CYCLES = (CLK_HZ / 1000) * FLASH_MS;   // 2,400,000 at 24 MHz
    localparam int CW           = $clog2(FLASH_CYCLES + 1);

    logic [CW-1:0] remaining;   // clocks left in the flash; 0 = off

    always_ff @(posedge clk) begin
        if (!nrst)               remaining <= '0;
        else if (trigger)        remaining <= CW'(FLASH_CYCLES);
        else if (remaining != 0) remaining <= remaining - 1'b1;
    end

    assign flash = (remaining != 0);
endmodule
