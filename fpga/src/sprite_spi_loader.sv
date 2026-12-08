// Jessica Li & Ellen Yu  |  jesli@g.hmc.edu & ellyu@g.hmc.edu  |  12/02/2026
// Receives the sprite table from the MCU over SPI at boot and hands it to the SPRAM
// one 16-bit word at a time. Replaces sprite_init_rom: the sprite art now lives on the
// MCU (mcu/lib/sprites.c) and is sent by fpgaLoadSprites() after the MCU resets.
//
// Load frame (one CS-low frame, SPI mode 3, MSB first, sent by fpgaLoadSprites()):
//   byte 0             : SPRITE_LOAD_CMD (0xA5). Game packets always have bits [7:5] = 0,
//                        so a 1-byte game packet can never be mistaken for a load frame.
//   bytes 1 .. 2*WORDS : WORDS words, high byte first, for SPRAM addresses 0 .. WORDS-1
//   any extra bytes    : ignored (the MCU sends one 0x00 pad byte so that fpga_spi's
//                        `packet` ends up as 0x00 = no score/life flags)
//
// Address map (same as mcu/lib/sprites.h):
//   addr = 10'b0_0_0_dddd_rrr  -> 3x5 digits 0..9 (bits [2:0])
//   addr = 10'b0_0_1_0_dd_rrrr -> 12x12 arrows 0..3 (bits [11:0])
//   addr = 10'b0_1_0_s_rrrrr_h -> 17x18 ghost frame s, row r; h=0: bit 0 = pixel 16,
//                                 h=1: bits [15:0] = pixels 15..0
//   addr = 10'b1_0_rrrrrr_qq   -> 64x64 game-over face row r, quarter q
//                                 (q=0 = columns 0..15, row = {q0, q1, q2, q3})
//
// sck / sdi / cs are oversampled in the clk domain (clk must be several times faster than
// sck: 24 or 48 MHz vs 2.5 MHz is fine), so the SPRAM write port stays on one clock.
// fpga_spi.sv keeps listening to the same pins for game packets; nothing there changes.

module sprite_spi_loader #(
    parameter logic [7:0] SPRITE_LOAD_CMD = 8'hA5,
    parameter int         WORDS           = 1024     // SPRAM addresses 0..767 (= SPRITE_WORDS in sprites.h)
) (
    input  logic        clk,        // system clock (int_osc)
    input  logic        nrst,       // active-low synchronized reset
    input  logic        sck,        // raw SPI pins from the MCU
    input  logic        sdi,
    input  logic        cs,
    output logic        load_we,    // 1-cycle pulse: write load_data to load_addr
    output logic [9:0]  load_addr,  // 10 bits: ghost at 0x100..0x17F, face at 0x200..0x2FF
    output logic [15:0] load_data,
    output logic        load_done   // sticky: all WORDS words have been received
);
    // ---------------- synchronize the SPI pins into clk ----------------
    // 2 flops for metastability + 1 for edge detection. sdi goes through the same
    // number of flops as sck so it is sampled at (about) the real sck rising edge.
    logic [2:0] sck_s, cs_s;
    logic [1:0] sdi_s;

    always_ff @(posedge clk) begin
        sck_s <= {sck_s[1:0], sck};
        cs_s  <= {cs_s[1:0],  cs};
        sdi_s <= {sdi_s[0],   sdi};
    end

    logic sck_rise, cs_fall, cs_low;
    assign sck_rise = sck_s[1] & ~sck_s[2];
    assign cs_fall  = ~cs_s[1] &  cs_s[2];
    assign cs_low   = ~cs_s[1];

    // ---------------- byte receiver ----------------
    logic [2:0] bit_cnt;
    logic [7:0] shift;
    logic       byte_valid;
    logic [7:0] rx_byte;

    always_ff @(posedge clk) begin
        if (!nrst) begin
            bit_cnt    <= 3'd0;
            shift      <= 8'd0;
            byte_valid <= 1'b0;
            rx_byte    <= 8'd0;
        end else begin
            byte_valid <= 1'b0;
            if (cs_fall) begin
                bit_cnt <= 3'd0;                       // new frame starts byte-aligned
            end else if (cs_low && sck_rise) begin
                shift   <= {shift[6:0], sdi_s[1]};     // MSB first
                bit_cnt <= bit_cnt + 3'd1;
                if (bit_cnt == 3'd7) begin
                    rx_byte    <= {shift[6:0], sdi_s[1]};
                    byte_valid <= 1'b1;
                end
            end
        end
    end

    // ---------------- frame decoder -> SPRAM writes ----------------
    logic       first_byte;     // next byte is the command byte
    logic       frame_ok;       // command byte matched SPRITE_LOAD_CMD
    logic       have_hi;        // high byte of the current word received
    logic [7:0] hi_byte;
    logic [9:0] word_cnt;       // words written so far in this frame

    always_ff @(posedge clk) begin
        if (!nrst) begin
            first_byte <= 1'b1;
            frame_ok   <= 1'b0;
            have_hi    <= 1'b0;
            hi_byte    <= 8'd0;
            word_cnt   <= 10'd0;
            load_we    <= 1'b0;
            load_addr  <= 10'd0;
            load_data  <= 16'd0;
            load_done  <= 1'b0;
        end else begin
            load_we <= 1'b0;

            if (cs_fall) begin
                // every frame starts over; a short/aborted load frame is simply retried
                first_byte <= 1'b1;
                frame_ok   <= 1'b0;
                have_hi    <= 1'b0;
                word_cnt   <= 10'd0;
            end else if (byte_valid) begin
                if (first_byte) begin
                    first_byte <= 1'b0;
                    frame_ok   <= (rx_byte == SPRITE_LOAD_CMD) && !load_done;
                end else if (frame_ok && word_cnt < WORDS) begin
                    if (!have_hi) begin
                        hi_byte <= rx_byte;
                        have_hi <= 1'b1;
                    end else begin
                        have_hi   <= 1'b0;
                        load_we   <= 1'b1;
                        load_addr <= word_cnt;
                        load_data <= {hi_byte, rx_byte};
                        word_cnt  <= word_cnt + 10'd1;
                        if (word_cnt == WORDS - 1)
                            load_done <= 1'b1;         // last word: SPRAM is fully loaded
                    end
                end
            end
        end
    end
endmodule
