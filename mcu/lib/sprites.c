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

// 17x18 ghost, 2 frames, one row per entry, top row first.
// 17 pixels per row: leftmost pixel = bit 16, rightmost = bit 0. 1 = lit, 0 = off
// (the eyes and the gaps between the feet are 0). Both frames use the same
// crop so they line up when you swap between them.
const uint32_t ghost_sprites[GHOST_FRAMES][GHOST_ROWS] = {
    // frame 0
    {
        0x01F80,   // ....######.......
        0x03FC0,   // ...########......
        0x03FE0,   // ...#########.....
        0x03FF0,   // ...##########....
        0x0FFF0,   // .############....
        0x07FF0,   // ..###########....
        0x07FF0,   // ..###########....
        0x0E730,   // .###..###..##....   <- eyes
        0x0FFF8,   // .#############...
        0x0FFF8,   // .#############...
        0x0FFFC,   // .##############..
        0x0FFFC,   // .##############..
        0x0FFFC,   // .##############..
        0x0FFFE,   // .###############.
        0x1FFFE,   // ################.
        0x1BF4E,   // ##.######.#..###.
        0x06493,   // ..##..#..#..#..##
        0x00000,   // .................
    },
    // frame 1
    {
        0x00180,   // ........##.......
        0x01FC0,   // ....#######......
        0x01FE0,   // ....########.....
        0x03FF0,   // ...##########....
        0x07FF0,   // ..###########....
        0x07FF8,   // ..############...
        0x07FF8,   // ..############...
        0x0FFF8,   // .#############...
        0x0E73C,   // .###..###..####..   <- eyes
        0x0FFFC,   // .##############..
        0x0FFFC,   // .##############..
        0x0FFFC,   // .##############..
        0x0FFFE,   // .###############.
        0x0FFFE,   // .###############.
        0x1FFFE,   // ################.
        0x07FEE,   // ..##########.###.
        0x04773,   // ..#...###.###..##
        0x00012,   // ............#..#.
    },
};

uint16_t spriteWord(uint16_t addr) {
    if (addr & 0x100) {
        // 1_0_s_rrrrr_h: ghost, two words per row
        uint8_t frame = (addr >> 6) & 0x1;
        uint8_t row   = (addr >> 1) & 0x1F;
        uint8_t half  = addr & 0x1;
        if (row < GHOST_ROWS) {
            uint32_t bits = ghost_sprites[frame][row];
            return half ? (uint16_t)(bits & 0xFFFF)          // pixels 15..0
                        : (uint16_t)((bits >> 16) & 0x1);    // pixel 16 (leftmost)
        }
        return 0x0000;
    }
    if ((addr & 0x80) == 0) {
        // 0_0_dddd_rrr: digit
        uint8_t digit = (addr >> 3) & 0xF;
        uint8_t row   = addr & 0x7;
        if (digit < 10 && row < DIGIT_ROWS) return digit_sprites[digit][row];
    } else if ((addr & 0x40) == 0) {
        // 0_1_0_dd_rrrr: arrow
        uint8_t dir = (addr >> 4) & 0x3;
        uint8_t row = addr & 0xF;
        if (row < ARROW_ROWS) return arrow_sprites[dir][row];
    }
    return 0x0000;   // unused address
}
