// init.h
// One-time MCU setup, split out of main.c.

#ifndef INIT_H
#define INIT_H

// Configures flash, clock, GPIO, button, accelerometer, FPGA (incl. sprite load),
// TRNG and the TIM2 round timer + interrupt, then enables interrupts globally.
void initAll(void);

#endif
