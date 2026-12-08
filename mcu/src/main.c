


#include <string.h>
#include <stdlib.h>
#include <stdio.h>
#include "main.h"
#include "game.h"   // helper functions (game.c)

// Redirect printf to the debugger's SWO/ITM console (same as lab 5)
int _write(int file, char *ptr, int len) {
  int i = 0;
  for (i = 0; i < len; i++) {
    ITM_SendChar((*ptr++));
  }
  return len;
}

int main(void) {
    initSystem();      // flash, clock, GPIO, button, accelerometer, FPGA + sprites, TRNG
    initRoundTimer();  // TIM2 interrupt every TIMEOUT_MS

    // enable interrupt globally
    __enable_irq();

    int user_input = 0;

    int required_spell = nextSpellGenerator(); // generating first move 1-4
    fpgaSendRound(required_spell, FPGA_FLAG_NONE);
    printTargetSpell(required_spell);
    restartRoundTimer();

    while (1) {
        if (buttonPressedDebounced()) {
            // send signal to say a button press happened
            fpgaSendRound(required_spell, FPGA_FLAG_BUTTON);

            if (readSpell(&user_input)) {
                // check whether the input matches the required spell
                if (user_input == required_spell) {
                    // correct: take next spell and restart the timer
                    required_spell = nextRound(FPGA_FLAG_RIGHT);
                    restartRoundTimer();
                } else {
                    // wrong spell cast but time did not run out:
                    // keep the same spell, report the wrong cast
                    fpgaSendRound(required_spell, FPGA_FLAG_WRONG);
                }
            }
        }

        waitForButtonRelease();

        if (time_up) {
            // ran out of time: new spell, report the timeout
            required_spell = nextRound(FPGA_FLAG_TIMEOUT);
            restartRoundTimer();
        }
    }
}
