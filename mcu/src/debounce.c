// debounce.c
// Button debounce, split out of main.c (same 10000-read check as before).

#include "main.h"       // BUTTON_PIN, digitalRead()
#include "debounce.h"

int debounce(void) {
    int debounce_en = 0;
    if (digitalRead(BUTTON_PIN)) {
        for (int i = 0; i < 10000; i++) {
            if (!digitalRead(BUTTON_PIN)) {
                debounce_en = 0;
                break;
            } else if (i == 9999) {
                debounce_en = 1;
            }
        }
    }
    return debounce_en;
}
