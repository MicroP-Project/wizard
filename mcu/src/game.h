// game.h
// Helper functions for the Witch Cat Academy game loop in main.c:
// startup, round timer (TIM2), button debounce, and spell (gesture) detection.

#ifndef GAME_H
#define GAME_H

#include <stdint.h>
#include "main.h"

// Spell / direction codes used by main.c and fpgaSendRound()
#define SPELL_NONE  0
#define SPELL_RIGHT 1   // +y
#define SPELL_LEFT  2   // -y
#define SPELL_UP    3   // +z
#define SPELL_DOWN  4   // -z

// Set to 1 by TIM2_IRQHandler when the round time runs out
extern volatile int time_up;

///////////////////////////////////////////////////////////////////////////////
// Startup
///////////////////////////////////////////////////////////////////////////////

/* Flash, clock, GPIO A/B, button input, accelerometer, FPGA SPI + sprite load, TRNG. */
void initSystem(void);

/* Enables TIM2 with the update interrupt firing every TIMEOUT_MS. */
void initRoundTimer(void);

/* Restarts the round: TIM2 counter back to 0 and time_up cleared. */
void restartRoundTimer(void);

///////////////////////////////////////////////////////////////////////////////
// Rounds
///////////////////////////////////////////////////////////////////////////////

/* Prints the target spell name (right/left/up/down) to the debug console. */
void printTargetSpell(int spell);

/* Picks a new random spell, prints it, and sends it to the FPGA along with
 * the result of the round that just ended (FPGA_FLAG_RIGHT / _TIMEOUT / ...).
 *    -- return: the new required spell */
int  nextRound(uint8_t result);

///////////////////////////////////////////////////////////////////////////////
// Button
///////////////////////////////////////////////////////////////////////////////

/* 1 if the button is pressed and stays pressed for 10000 consecutive reads. */
int  buttonPressedDebounced(void);

/* Waits until the button is released, or until the round times out. */
void waitForButtonRelease(void);

///////////////////////////////////////////////////////////////////////////////
// Spell detection (accelerometer)
///////////////////////////////////////////////////////////////////////////////

/* Direction (SPELL_*) of the forward swing shown by one sample, or SPELL_NONE. */
int  forwardDirection(int16_t x, int16_t y, int16_t z);

/* Direction (SPELL_*) whose return swing (opposite way) is shown by one sample,
 * or SPELL_NONE. */
int  oppositeDirection(int16_t y, int16_t z);

/* Debounce counter: counts consecutive samples showing the same nonzero
 * direction; a different direction or no direction restarts the count. */
void updateStreak(int dir, int *last_dir, int *same_count);

/* Reads fresh accelerometer samples until a full spell (forward swing, then
 * return swing) is detected or the round times out. Each call starts fresh
 * (no forward swing seen yet).
 *    -- user_input: the detected direction, written on success
 *    -- return:     1 if a spell was detected, 0 if time ran out */
int  readSpell(int *user_input);

#endif // GAME_H
