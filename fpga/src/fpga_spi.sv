// fpga_spi.sv
// SPI receiver for MCU -> FPGA game-state packets (MCU uses SPI3: SCK=PB3, MOSI=PB5, MISO=PB4, CS=PA8).
//
// Protocol (MCU side, see STM32L432KC_SPI3.h):
//   pull cs low
//   apply 8 sclks to shift in the packet, starting with packet[7] (MSB first)
//   wait for the last bit to finish, then raise cs
//   the packet is latched into `packet` on the rising edge of cs
//
// SPI mode 3 (cpol = 1, cpha = 1): sck idles high, the MCU changes MOSI on the falling
// edge and the FPGA samples on the rising edge. (Mode 0 also samples on the rising edge,
// so this module works for either.)
//
// sdo is "garbage": it just echoes back the bits received, delayed by N. The MCU ignores
// it, but it is handy for a loopback test on a logic analyzer.

///////////////////////////////////////////////////////////////////////////////
// Packet format (1 byte, sent MSB first -> lands in packet[7:0] on the FPGA)
//
//   bit:   7   6    |       5        |   4  3     |    2     |   1   |   0
//         unused(0) | button pressed | next spell | time out | wrong | right
//
//   next spell: the direction the player must cast next (shown by the FPGA),
//               2 bits using the display's arrow_dir encoding (see FPGA_DIR_*)
//   right:      1 = the player cast the correct spell in time  (FPGA: score + 1)
//   wrong:      1 = the player cast the wrong spell            (FPGA: lives stays the same)
//   time out:   1 = the player ran out of time                 (FPGA: lives - 1)
//
// The MCU sends one packet per round: the result of the round that just ended
// plus the spell for the next round. For the very first round, send the first
// spell with no flags set. Lives, score and game over are handled on the FPGA.
//
// FPGA decode:  arrow_dir = packet[4:3], timeout = packet[2],
//               wrong     = packet[1],   right   = packet[0]
///////////////////////////////////////////////////////////////////////////////

module fpga_spi #(parameter N = 8)        // packet width in bits (1 byte)
              (input  logic         sck,
               input  logic         sdi,  // MOSI from MCU
               output logic         sdo,  // MISO to MCU (garbage)
               input  logic         cs,   // active-low chip select from MCU
               output logic [N-1:0] packet);

    logic [N-1:0] shiftreg;
    logic         sdodelayed;

    // shift in one bit on every rising edge of sck while cs is low, MSB first
    always_ff @(posedge sck)
        if (!cs) shiftreg <= {shiftreg[N-2:0], sdi};

    // cs rising = end of packet: copy the last N bits received to the output
    always_ff @(posedge cs)
        packet <= shiftreg;

    // sdo should change on the negative edge of sck
    always_ff @(negedge sck)
        sdodelayed <= shiftreg[N-1];

    assign sdo = sdodelayed;
endmodule
