// debounce.h
// Button debounce, split out of main.c.

#ifndef DEBOUNCE_H
#define DEBOUNCE_H

// Returns 1 if the button reads high for 10000 reads in a row, else 0.
int debounce(void);

#endif
