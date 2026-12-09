// init.c
// One-time MCU setup, split out of main.c (same steps in the same order).

#include "main.h"       // peripheral drivers, BUTTON_PIN, TIMEOUT_ARR
#include "init.h"

void initAll(void) {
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

    RCC->APB1ENR1 |= (1 << 0); // TIM2EN
    initTIM(TIM2);

    // Enable interrupt for TIM2
    NVIC->ISER[0] |= (1 << 28);

    TIM2->ARR = TIMEOUT_ARR; // round timeout = TIMEOUT_MS (set in main.h)
    TIM2->EGR |= 1;     // Force update
    TIM2->SR &= ~(0x1); // Clear UIF
    TIM2->DIER |= TIM_DIER_UIE;

    // enable interrupt globally
    __enable_irq();
}
