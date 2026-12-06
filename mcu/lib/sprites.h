// sprites.h
// Ellen Yu & Jessica Li
// ellyu@g.hmc.edu & jesli@hmc.edu
// Dec 2, 2026
// Sprite art for the LED matrix. Stored on the MCU and sent to the FPGA's SPRAM over
// SPI3 by fpgaLoadSprites() (fpga_spi.c) after reset. FPGA side: sprite_spi_loader.sv.

#ifndef SPRITES_H
#define SPRITES_H

#include <stdint.h>

// SPRAM address map (must match spram_controller.sv on the FPGA). Addresses are 10 bits:
//   addr = 0b0_0_0_dddd_rrr    -> 3x5 digit d (0..9), row r (0..4), pixels in bits [2:0]
//   addr = 0b0_0_1_0_dd_rrrr   -> 12x12 arrow dir d (0..3), row r (0..11), pixels in bits [11:0]
//   addr = 0b0_1_0_s_rrrrr_h   -> 17x18 ghost frame s (0..1), row r (0..17), half h:
//                                   h = 0: bit 0 = leftmost pixel (pixel bit 16)
//                                   h = 1: bits [15:0] = the other 16 pixels (pixel bits 15..0)
//                                 frame 0 = 0x100..0x13F, frame 1 = 0x140..0x17F
//                                 The FPGA reads only the h=1 word; ghost_animator.sv picks
//                                 frame s (spram_controller.sv). Pixel 16 needs a second read.
//   addr = 0b0_1_1_f_rrrrr_h   -> 20x20 wizard frame f (0 = idle, 1 = casting), row r (0..19), half h:
//                                   h = 0: bits [3:0]  = leftmost 4 pixels (pixel bits 19..16)
//                                   h = 1: bits [15:0] = the other 16 pixels (pixel bits 15..0)
//                                 frame 0 = 0x180..0x1A7, frame 1 = 0x1C0..0x1E7
//   addr = 0b1_0_rrrrrr_qq    -> 64x64 game-over face, row r (0..63), quarter q (0..3):
//                                   q = 0: columns 0..15 (leftmost), q = 3: columns 48..63
//                                   in each word the leftmost pixel of that quarter is bit 15
//                                 0x200..0x2FF. FPGA rebuilds the row as {q0, q1, q2, q3}.
//   addr = 0b1_1_rrrrrr_qq    -> 64x64 win screen, same layout as the face, 0x300..0x3FF
// Addresses that are not a real sprite row are sent as 0.
#define SPRITE_WORDS   1024  // SPRAM addresses 0..1023 are sent

#define DIGIT_ROWS     5
#define ARROW_ROWS     12
#define GHOST_ROWS     18
#define GHOST_COLS     17
#define GHOST_FRAMES   2
#define WIZARD_ROWS    20
#define WIZARD_COLS    20
#define WIZARD_FRAMES  2     // 0 = idle, 1 = casting
#define FACE_ROWS      64
#define FACE_WORDS_PER_ROW 4
#define WIN_ROWS       64
#define WIN_WORDS_PER_ROW  4

// Leftmost pixel is the highest bit (bit 2 for digits, bit 11 for arrows, bit 16 for the ghost,
// bit 19 for the wizard).
extern const uint16_t digit_sprites[10][DIGIT_ROWS];
extern const uint16_t arrow_sprites[4][ARROW_ROWS];   // index = FPGA_DIR_* (fpga_spi.h)
// 17 pixels per row, right-aligned: leftmost pixel = bit 16, rightmost = bit 0.
extern const uint32_t ghost_sprites[GHOST_FRAMES][GHOST_ROWS];
// 20 pixels per row, right-aligned: leftmost pixel = bit 19, rightmost = bit 0. 1 = lit.
extern const uint32_t wizard_sprites[WIZARD_FRAMES][WIZARD_ROWS];
// 64 pixels per row: leftmost pixel = bit 63, rightmost = bit 0. 1 = lit.
extern const uint64_t face_sprite[FACE_ROWS];
// 64x64 win screen, same format as face_sprite. 1 = lit.
extern const uint64_t win_sprite[WIN_ROWS];

/* Returns the 16-bit SPRAM word for one address of the map above. */
uint16_t spriteWord(uint16_t addr);

#endif