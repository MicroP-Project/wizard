// game.c
// Helper functions for the Witch Cat Academy game loop in main.c.
// See game.h for descriptions.

#include <stdio.h>
#include "game.h"

volatile int time_up;

///////////////////////////////////////////////////////////////////////////////
// Startup
///////////////////////////////////////////////////////////////////////////////

void initSystem(void) {
    configureFlash();
    configureClock();

    gpioEnable(GPIO_PORT_A); // enabling PA pins
    gpioEnable(GPIO_PORT_B); // enabling PB pins

    // Button input initialization (for accelerometer sampling enable)
    pinMode(BUTTON_PIN, GPIO_INPUT);

    // initialize spi for accelerometer (which also calls initSPI for MCU)
    initAccel(); // assumes 80 Mhz, which is how system clock is configured in RCC
    /*Enables GPIOB, initializes SPI1 in Mode 3 at 2.5 MHz, verifies the sensor responds with 0x33 on WHO_AM_I, and configures the LIS3DH for 100 Hz output, X/Y/Z enabled, 12-bit high-resolution mode, $\pm 2g$ range, and Block Data Update (returns 1 on success, 0 on failure). */

    initFPGA();
    fpgaLoadSprites();   // send the sprite art to the FPGA's SPRAM (FPGA waits for this)
    initTRNG();
}

void initRoundTimer(void) {
    RCC->APB1ENR1 |= (1 << 0); // TIM2EN
    initTIM(TIM2);

    // Enable interrupt for TIM2
    NVIC->ISER[0] |= (1 << 28);

    TIM2->ARR = TIMEOUT_ARR; // round timeout = TIMEOUT_MS (set in main.h)
    TIM2->EGR |= 1;     // Force update
    TIM2->SR &= ~(0x1); // Clear UIF
    TIM2->DIER |= TIM_DIER_UIE;
}

void restartRoundTimer(void) {
    TIM2->CNT = 0;
    time_up = 0;
}

void TIM2_IRQHandler(void) {
    if (TIM2->SR & TIM_SR_UIF) {      // was it the overflow?
        TIM2->SR &= ~TIM_SR_UIF;
        time_up = 1;
    }
}

///////////////////////////////////////////////////////////////////////////////
// Rounds
///////////////////////////////////////////////////////////////////////////////

void printTargetSpell(int spell) {
    if (spell == SPELL_RIGHT) {
        printf("target spell: right \n");
    } else if (spell == SPELL_LEFT) {
        printf("target spell: left \n");
    } else if (spell == SPELL_UP) {
        printf("target spell: up \n");
    } else {
        printf("target spell: down \n");
    }
}

int nextRound(uint8_t result) {
    int spell = nextSpellGenerator(); // generating next move 1 to 4
    printTargetSpell(spell);
    fpgaSendRound(spell, result);
    return spell;
}

///////////////////////////////////////////////////////////////////////////////
// Button
///////////////////////////////////////////////////////////////////////////////

int buttonPressedDebounced(void) {
    volatile int en;
    if (!digitalRead(BUTTON_PIN)) {
        return 0;
    }
    for (int i = 0; i < 10000; i++) {
        en = digitalRead(BUTTON_PIN);
        if (!en) {
            return 0;
        }
    }
    return 1;
}

void waitForButtonRelease(void) {
    while (digitalRead(BUTTON_PIN)) {
        if (time_up) {
            break;
        }
    }
}

///////////////////////////////////////////////////////////////////////////////
// Spell detection (accelerometer)
///////////////////////////////////////////////////////////////////////////////

int forwardDirection(int16_t x, int16_t y, int16_t z) {
    int big_swing = (x * x + y * y + z * z) > 2000000;

    if ((y > THRESH_X_Y) & big_swing) {
        return SPELL_RIGHT;
    } else if ((y < -THRESH_X_Y) & big_swing) {
        return SPELL_LEFT;
    } else if (z > THRESH_Z_UP) {
        return SPELL_UP;
    } else if ((z < THRESH_Z_DOWN) & ((z * z) > 500000)) {
        return SPELL_DOWN;
    }
    return SPELL_NONE;
}

int oppositeDirection(int16_t y, int16_t z) {
    if (y < -THRESH_X_Y_OPP) {
        return SPELL_RIGHT;
    } else if (y > THRESH_X_Y_OPP) {
        return SPELL_LEFT;
    } else if (z < -THRESH_Z_UP_OPP) {
        return SPELL_UP;
    } else if (z > THRESH_Z_DOWN_OPP) {
        return SPELL_DOWN;
    }
    return SPELL_NONE;
}

void updateStreak(int dir, int *last_dir, int *same_count) {
    if (dir != 0 && dir == *last_dir) {
        (*same_count)++;
    } else {
        *same_count = (dir != 0) ? 1 : 0;
    }
    *last_dir = dir;
}

int readSpell(int *user_input) {
    int first_half_done = 0; // 1 once the forward swing is seen; starts at 0 every call
    int last_dir       = 0; // direction seen on the previous sample (0 = none)
    int last_dir_opp   = 0;
    int same_count     = 0; // how many samples in a row have shown last_dir
    int same_count_opp = 0;

    while (!time_up) {
        // only look at fresh samples (100 Hz); otherwise the same sample
        // would be counted several times and the debounce would do nothing
        if (!accelDataReady()) {
            continue;
        }
        accel_t accel_mg;
        accelReadMg(&accel_mg);
        int16_t x_only = accel_mg.x;
        int16_t y_only = accel_mg.y;
        int16_t z_only = accel_mg.z;

        printf("z: %d \n", z_only);

        // which direction (if any) does THIS sample satisfy?
        int dir     = forwardDirection(x_only, y_only, z_only);
        int dir_opp = first_half_done ? oppositeDirection(y_only, z_only) : SPELL_NONE;

        updateStreak(dir_opp, &last_dir_opp, &same_count_opp);
        updateStreak(dir, &last_dir, &same_count);

        if (same_count > ACCEL_DEBOUNCE_READS) {
            first_half_done = 1;
        }
        if ((same_count_opp > ACCEL_DEBOUNCE_READS) & first_half_done) {
            *user_input = dir;
            printf("user_input: %d \n", *user_input);
            return 1;
        }
    }
    return 0; // round timed out
}
