// fpga_spi.h
// Ellen Yu & Jessica Li
// ellyu@g.hmc.edu & jesli@hmc.edu
// Nov 14, 2026
// Driver for sending game state to the FPGA over SPI3.
// Built on top of STM32L432KC_SPI3 (SPI3: SCK=PB3, MISO=PB4, MOSI=PB5, CS=PA8).
// FPGA side: fpga/src/fpga_spi.sv (8-bit packet, latched on CS rising edge).

#ifndef FPGA_SPI_H
#define FPGA_SPI_H

#include <stdint.h>
#include <stm32l432xx.h>
#include "STM32L432KC_GPIO.h"
#include "STM32L432KC_SPI3.h"
#include "STM32L432KC_TIM.h"
#include "sprites.h"

///////////////////////////////////////////////////////////////////////////////
// Wiring / SPI settings
///////////////////////////////////////////////////////////////////////////////

// Chip select: active low, idles HIGH. Software-controlled GPIO.
#define FPGA_CS_PIN   SPI3_CS_PIN   // PA8

// Same mode as the accelerometer: SCK idles high, MCU changes MOSI on the falling
// edge, FPGA samples on the rising edge -> SPI mode 3 (CPOL = 1, CPHA = 1). MSB first.
#define FPGA_SPI_CPOL 1
#define FPGA_SPI_CPHA 1

// f = 80 MHz / 2^(BR+1). BR = 0b100 -> 2.5 MHz: slow enough for the FPGA to
// handle easily and safe with jumper wires.
#define FPGA_SPI_BR   0b100

///////////////////////////////////////////////////////////////////////////////
// Packet format (1 byte, sent MSB first -> lands in packet[7:0] on the FPGA)
//
//   bit:   7   6    |       5        |   4  3     |    2     |   1   |   0
//         unused(0) | button pressed | next spell | time out | wrong | right
//
//   next spell: the direction the player must cast next (shown by the FPGA),
//               2 bits using the display's arrow_dir encoding (see FPGA_DIR_*)
//   right:      1 = the player cast the correct spell in time  (FPGA: score + 1)
//   wrong:      1 = the player cast the wrong spell            (FPGA: lives - 1)
//   time out:   1 = the player ran out of time                 (FPGA: lives - 1)
//
// The MCU sends one packet per round: the result of the round that just ended
// plus the spell for the next round. For the very first round, send the first
// spell with no flags set. Lives, score and game over are handled on the FPGA.
//
// FPGA decode:  arrow_dir = packet[4:3], timeout = packet[2],
//               wrong     = packet[1],   right   = packet[0]
///////////////////////////////////////////////////////////////////////////////

// spell directions sent to the FPGA (2 bits) -- same as arrow_dir in the
// display's spram_controller and arrow_sprites[] in sprites.c
#define FPGA_DIR_RIGHT 0b00   // main.c spell 1 (+y); also the default
#define FPGA_DIR_LEFT  0b01   // main.c spell 2 (-y)
#define FPGA_DIR_UP    0b10   // main.c spell 3 (+z)
#define FPGA_DIR_DOWN  0b11   // main.c spell 4 (-z)

// result flags (one bit each)
#define FPGA_FLAG_NONE    0b000000 // no result yet (first round)
#define FPGA_FLAG_RIGHT   0b000001 // bit 0
#define FPGA_FLAG_WRONG   0b000010 // bit 1
#define FPGA_FLAG_TIMEOUT 0b000100 // bit 2
#define FPGA_FLAG_BUTTON  0b100000 // bit 5

///////////////////////////////////////////////////////////////////////////////
// Sprite load frame (sent once after reset by fpgaLoadSprites)
//
// One CS-low frame:  [0xA5] [word0 hi] [word0 lo] ... [word767 hi] [word767 lo] [0x00]
//   0xA5:  load command. Game packets always have bits 7-5 = 0, so the FPGA can
//          tell the two apart (fpga/src/sprite_spi_loader.sv).
//   words: SPRAM addresses 0..SPRITE_WORDS-1, see sprites.h for the address map.
//   0x00:  pad byte. fpga_spi.sv keeps the LAST byte of every frame as `packet`,
//          so this makes the load frame look like "no flags" to the game logic.
// The FPGA only accepts the load once per FPGA reset; it shows nothing until then.
///////////////////////////////////////////////////////////////////////////////

#define FPGA_SPRITE_LOAD_CMD 0xA5 // 0b10100101

// Time to wait after MCU reset before sending sprites, so the FPGA has finished
// configuring from flash and leaving reset (otherwise the frame is lost).
#define FPGA_BOOT_WAIT_MS    500
#define FPGA_DELAY_TIM       TIM15   // timer used only for that wait (TIM2 is the game timer)

///////////////////////////////////////////////////////////////////////////////
// Function prototypes
///////////////////////////////////////////////////////////////////////////////

/* Configures SPI3 for the FPGA (mode 3, 2.5 MHz) and leaves CS high (idle).
 * Call configureClock() first. */
void    initFPGA(void);

/* Waits FPGA_BOOT_WAIT_MS, then sends every sprite in sprites.c to the FPGA's SPRAM
 * in one load frame. Call once after initFPGA() and before the first fpgaSendRound(). */
void    fpgaLoadSprites(void);

/* Sends one raw 1-byte packet as a single CS-framed transaction.
 * The FPGA latches it when CS goes back high. */
void    fpgaSendPacket(uint8_t packet);

/* Builds the packet from the next spell and a result flag, then sends it.
 *    -- next_spell: required_spell from main.c (1 = right, 2 = left, 3 = up, 4 = down);
 *                   converted to FPGA_DIR_*; anything else is sent as 00 (right)
 *    -- result:     FPGA_FLAG_NONE, FPGA_FLAG_RIGHT, FPGA_FLAG_WRONG or FPGA_FLAG_TIMEOUT
 * Example: fpgaSendRound(required_spell, FPGA_FLAG_RIGHT); */
void    fpgaSendRound(uint8_t next_spell, uint8_t result);

#endif
