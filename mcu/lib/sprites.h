// sprites.h
// Ellen Yu & Jessica Li
// ellyu@g.hmc.edu & jesli@hmc.edu
// Dec 2, 2026
// Sprite art for the LED matrix. Stored on the MCU and sent to the FPGA's SPRAM over
// SPI3 by fpgaLoadSprites() (fpga_spi.c) after reset. FPGA side: sprite_spi_loader.sv.

#ifndef SPRITES_H
#define SPRITES_H

#include <stdint.h>

// SPRAM address map (must match spram_controller.sv on the FPGA):
//   addr = 0b0_dddd_rrr   -> 3x5 digit d (0..9), row r (0..4), pixels in bits [2:0]
//   addr = 0b1_0_dd_rrrr  -> 12x12 arrow dir d (0..3), row r (0..11), pixels in bits [11:0]
// Addresses that are not a real sprite row are sent as 0.
#define SPRITE_WORDS   192   // SPRAM addresses 0..191 are sent

#define DIGIT_ROWS     5
#define ARROW_ROWS     12

// Leftmost pixel is the highest bit (bit 2 for digits, bit 11 for arrows).
extern const uint16_t digit_sprites[10][DIGIT_ROWS];
extern const uint16_t arrow_sprites[4][ARROW_ROWS];   // index = FPGA_DIR_* (fpga_spi.h)

/* Returns the 16-bit SPRAM word for one address of the map above. */
uint16_t spriteWord(uint8_t addr);

#endif
