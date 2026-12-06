// Jessica Li & Ellen Yu  |  jesli@g.hmc.edu & ellyu@g.hmc.edu  |  11/29/2026
// Pure combinational lookup table for SPRAM boot initialization.
// Address map:
//   addr = 8'b0_dddd_rrr   -> 3x5 digits 0..9 (bits [2:0])
//   addr = 8'b1_0_dd_rrrr  -> 12x12 arrows 0..3 (bits [11:0])

module sprite_init_rom (
    input  logic [7:0]  addr,
    output logic [15:0] data_out
);
    always_comb begin
        data_out = 16'h0000;

        case (addr)
            // =================================================================
            // DIGITS 0..9 (3x5 pixels, stored in bits [2:0])
            // Address format: {1'b0, digit[3:0], row[2:0]}
            // =================================================================

            // Digit 0
            8'b0_0000_000: data_out = 16'b111;
            8'b0_0000_001: data_out = 16'b101;
            8'b0_0000_010: data_out = 16'b101;
            8'b0_0000_011: data_out = 16'b101;
            8'b0_0000_100: data_out = 16'b111;

            // Digit 1
            8'b0_0001_000: data_out = 16'b010;
            8'b0_0001_001: data_out = 16'b110;
            8'b0_0001_010: data_out = 16'b010;
            8'b0_0001_011: data_out = 16'b010;
            8'b0_0001_100: data_out = 16'b111;

            // Digit 2
            8'b0_0010_000: data_out = 16'b111;
            8'b0_0010_001: data_out = 16'b001;
            8'b0_0010_010: data_out = 16'b111;
            8'b0_0010_011: data_out = 16'b100;
            8'b0_0010_100: data_out = 16'b111;

            // Digit 3
            8'b0_0011_000: data_out = 16'b111;
            8'b0_0011_001: data_out = 16'b001;
            8'b0_0011_010: data_out = 16'b111;
            8'b0_0011_011: data_out = 16'b001;
            8'b0_0011_100: data_out = 16'b111;

            // Digit 4
            8'b0_0100_000: data_out = 16'b101;
            8'b0_0100_001: data_out = 16'b101;
            8'b0_0100_010: data_out = 16'b111;
            8'b0_0100_011: data_out = 16'b001;
            8'b0_0100_100: data_out = 16'b001;

            // Digit 5
            8'b0_0101_000: data_out = 16'b111;
            8'b0_0101_001: data_out = 16'b100;
            8'b0_0101_010: data_out = 16'b111;
            8'b0_0101_011: data_out = 16'b001;
            8'b0_0101_100: data_out = 16'b111;

            // Digit 6
            8'b0_0110_000: data_out = 16'b111;
            8'b0_0110_001: data_out = 16'b100;
            8'b0_0110_010: data_out = 16'b111;
            8'b0_0110_011: data_out = 16'b101;
            8'b0_0110_100: data_out = 16'b111;

            // Digit 7
            8'b0_0111_000: data_out = 16'b111;
            8'b0_0111_001: data_out = 16'b001;
            8'b0_0111_010: data_out = 16'b001;
            8'b0_0111_011: data_out = 16'b001;
            8'b0_0111_100: data_out = 16'b001;

            // Digit 8
            8'b0_1000_000: data_out = 16'b111;
            8'b0_1000_001: data_out = 16'b101;
            8'b0_1000_010: data_out = 16'b111;
            8'b0_1000_011: data_out = 16'b101;
            8'b0_1000_100: data_out = 16'b111;

            // Digit 9
            8'b0_1001_000: data_out = 16'b111;
            8'b0_1001_001: data_out = 16'b101;
            8'b0_1001_010: data_out = 16'b111;
            8'b0_1001_011: data_out = 16'b001;
            8'b0_1001_100: data_out = 16'b111;

            // =================================================================
            // DIRECTIONAL ARROWS (12x12 pixels, stored in bits [11:0])
            // Address format: {1'b1, 1'b0, arrow_dir[1:0], row[3:0]}
            // =================================================================

            // Dir 0 (+x Right)
            8'b1_0_00_0000: data_out = 16'h0000;
            8'b1_0_00_0001: data_out = 16'h0000;
            8'b1_0_00_0010: data_out = 16'h0008;
            8'b1_0_00_0011: data_out = 16'h000C;
            8'b1_0_00_0100: data_out = 16'h0FFE;
            8'b1_0_00_0101: data_out = 16'h0FFF;
            8'b1_0_00_0110: data_out = 16'h0FFF;
            8'b1_0_00_0111: data_out = 16'h0FFE;
            8'b1_0_00_1000: data_out = 16'h000C;
            8'b1_0_00_1001: data_out = 16'h0008;
            8'b1_0_00_1010: data_out = 16'h0000;
            8'b1_0_00_1011: data_out = 16'h0000;

            // Dir 1 (-x Left)
            8'b1_0_01_0000: data_out = 16'h0000;
            8'b1_0_01_0001: data_out = 16'h0000;
            8'b1_0_01_0010: data_out = 16'h0100;
            8'b1_0_01_0011: data_out = 16'h0300;
            8'b1_0_01_0100: data_out = 16'h07FF;
            8'b1_0_01_0101: data_out = 16'h0FFF;
            8'b1_0_01_0110: data_out = 16'h0FFF;
            8'b1_0_01_0111: data_out = 16'h07FF;
            8'b1_0_01_1000: data_out = 16'h0300;
            8'b1_0_01_1001: data_out = 16'h0100;
            8'b1_0_01_1010: data_out = 16'h0000;
            8'b1_0_01_1011: data_out = 16'h0000;

            // Dir 2 (+y Up — matches your exact 8px head + 4px stem design)
            8'b1_0_10_0000: data_out = 16'h0060;
            8'b1_0_10_0001: data_out = 16'h00F0;
            8'b1_0_10_0010: data_out = 16'h01F8;
            8'b1_0_10_0011: data_out = 16'h03FC;
            8'b1_0_10_0100: data_out = 16'h00F0;
            8'b1_0_10_0101: data_out = 16'h00F0;
            8'b1_0_10_0110: data_out = 16'h00F0;
            8'b1_0_10_0111: data_out = 16'h00F0;
            8'b1_0_10_1000: data_out = 16'h00F0;
            8'b1_0_10_1001: data_out = 16'h00F0;
            8'b1_0_10_1010: data_out = 16'h00F0;
            8'b1_0_10_1011: data_out = 16'h00F0;

            // Dir 3 (-y Down)
            8'b1_0_11_0000: data_out = 16'h00F0;
            8'b1_0_11_0001: data_out = 16'h00F0;
            8'b1_0_11_0010: data_out = 16'h00F0;
            8'b1_0_11_0011: data_out = 16'h00F0;
            8'b1_0_11_0100: data_out = 16'h00F0;
            8'b1_0_11_0101: data_out = 16'h00F0;
            8'b1_0_11_0110: data_out = 16'h00F0;
            8'b1_0_11_0111: data_out = 16'h00F0;
            8'b1_0_11_1000: data_out = 16'h03FC;
            8'b1_0_11_1001: data_out = 16'h01F8;
            8'b1_0_11_1010: data_out = 16'h00F0;
            8'b1_0_11_1011: data_out = 16'h0060;

            default:        data_out = 16'h0000;
        endcase
    end
endmodule