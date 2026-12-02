// sprites.c
// Ellen Yu & Jessica Li
// ellyu@g.hmc.edu & jesli@hmc.edu
// Dec 2, 2026
// Sprite art (moved here from fpga/src/sprite_init_rom.sv). See sprites.h.

#include "sprites.h"

// 3x5 digits 0..9, one row per entry, top row first
const uint16_t digit_sprites[10][DIGIT_ROWS] = {
    {0b111, 0b101, 0b101, 0b101, 0b111},   // 0
    {0b010, 0b110, 0b010, 0b010, 0b111},   // 1
    {0b111, 0b001, 0b111, 0b100, 0b111},   // 2
    {0b111, 0b001, 0b111, 0b001, 0b111},   // 3
    {0b101, 0b101, 0b111, 0b001, 0b001},   // 4
    {0b111, 0b100, 0b111, 0b001, 0b111},   // 5
    {0b111, 0b100, 0b111, 0b101, 0b111},   // 6
    {0b111, 0b001, 0b001, 0b001, 0b001},   // 7
    {0b111, 0b101, 0b111, 0b101, 0b111},   // 8
    {0b111, 0b101, 0b111, 0b001, 0b111},   // 9
};

// 12x12 arrows, one row per entry, top row first
const uint16_t arrow_sprites[4][ARROW_ROWS] = {
    // dir 0 (+x Right)
    {0x0000, 0x0000, 0x0008, 0x000C, 0x0FFE, 0x0FFF,
     0x0FFF, 0x0FFE, 0x000C, 0x0008, 0x0000, 0x0000},
    // dir 1 (-x Left)
    {0x0000, 0x0000, 0x0100, 0x0300, 0x07FF, 0x0FFF,
     0x0FFF, 0x07FF, 0x0300, 0x0100, 0x0000, 0x0000},
    // dir 2 (+y Up: 8px head + 4px stem)
    {0x0060, 0x00F0, 0x01F8, 0x03FC, 0x00F0, 0x00F0,
     0x00F0, 0x00F0, 0x00F0, 0x00F0, 0x00F0, 0x00F0},
    // dir 3 (-y Down)
    {0x00F0, 0x00F0, 0x00F0, 0x00F0, 0x00F0, 0x00F0,
     0x00F0, 0x00F0, 0x03FC, 0x01F8, 0x00F0, 0x0060},
};

uint16_t spriteWord(uint8_t addr) {
    if ((addr & 0x80) == 0) {
        // 0_dddd_rrr: digit
        uint8_t digit = (addr >> 3) & 0xF;
        uint8_t row   = addr & 0x7;
        if (digit < 10 && row < DIGIT_ROWS) return digit_sprites[digit][row];
    } else if ((addr & 0x40) == 0) {
        // 1_0_dd_rrrr: arrow
        uint8_t dir = (addr >> 4) & 0x3;
        uint8_t row = addr & 0xF;
        if (row < ARROW_ROWS) return arrow_sprites[dir][row];
    }
    return 0x0000;   // unused address
}
