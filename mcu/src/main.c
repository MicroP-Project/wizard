


#include <string.h>
#include <stdlib.h>
#include <stdio.h>
#include "main.h"

// Redirect printf to the debugger's SWO/ITM console (same as lab 5)
int _write(int file, char *ptr, int len) {
  int i = 0;
  for (i = 0; i < len; i++) {
    ITM_SendChar((*ptr++));
  }
  return len;
}

volatile int time_up;

int main(void) {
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


    volatile int en = 0;
    volatile int debounce_en = 0;
    volatile int required_spell = nextSpellGenerator(); // generating next move 1-4

    int valid_input_first_half = 0;
    int valid_input = 0;
    int user_input;

    fpgaSendRound(required_spell, FPGA_FLAG_NONE);
    //printf("target spell: %d \n", required_spell);
    if (required_spell == 1){
              printf("target spell: right \n");
            }else if (required_spell == 2){
              printf("target spell: left \n");
            }else if (required_spell == 3){
              printf("target spell: up \n");
            }else{
              printf("target spell: down \n");
            }
    TIM2->CNT = 0;
    time_up = 0;
    while (1){


        debounce_en = 0;
        if (digitalRead(BUTTON_PIN)){
            for (int i = 0; i < 10000; i++) {
                en = digitalRead(BUTTON_PIN);
                if (!en){
                    debounce_en = 0;
                    break;
                }
                else if (i == 9999){
                    debounce_en = 1;
                }
            }
        }
        // send signal to say a button press happend
        if (debounce_en){
          fpgaSendRound(required_spell, FPGA_FLAG_BUTTON);  
        }
        int last_dir   = 0; // direction seen on the previous sample (0 = none)
        int last_dir_opp = 0;
        int same_count = 0; // how many samples in a row have shown last_dir
        int same_count_opp = 0;
        while (debounce_en){
            if(time_up){
                break;
            }
            // only look at fresh samples (100 Hz); otherwise the same sample
            // would be counted several times and the debounce would do nothing
            if (!accelDataReady()){
                continue;
            }
            accel_t accel_mg;
            accelReadMg(&accel_mg);
            int16_t x_only = accel_mg.x;
            int16_t y_only = accel_mg.y;
            int16_t z_only = accel_mg.z;


            // test for x values: printf("x: %d \n", x_only);

            //printf("x: %d \n", x_only);
            //printf("y: %d \n", y_only);
            printf("z: %d \n", z_only);

            // 5 -> +x
            // 6 -> -x
            // 1 -> +y
            // 2 -> -y
            // 3 -> +z
            // 4 -> -z
            //if ((x_only > THRESH_X_Y) & ((x_only * x_only + y_only * y_only + z_only * z_only) > 2000000)){
            //    user_input = 5; // x direction
            //    printf("user_input: %d \n", user_input);
            //    // SPI write to the FPGA with the specific value
            //    break;
            //    }
            //else if ((x_only < -THRESH_X_Y) & ((x_only * x_only + y_only * y_only + z_only * z_only) > 2000000)){
            //    user_input = 6;
            //    printf("user_input: %d \n", user_input);
            //    break;
            //}
            //else 
            // which direction (if any) does THIS sample satisfy?
            int dir = 0;
            if ((y_only > THRESH_X_Y) & ((x_only * x_only + y_only * y_only + z_only * z_only) > 2000000)){
                dir = 1;
            }
            else if ((y_only < -THRESH_X_Y) & ((x_only * x_only + y_only * y_only + z_only * z_only) > 2000000)){
                dir = 2;
            }
            else if (z_only > THRESH_Z_UP){
                dir = 3;
            }
            else if ((z_only < THRESH_Z_DOWN) & ((z_only * z_only) > 500000)){
                dir = 4;
            }
            int dir_opp = 0;
            if (valid_input_first_half){
              if ((y_only < -THRESH_X_Y_OPP)){
                  dir_opp = 1;
              }
              else if ((y_only > THRESH_X_Y_OPP)){
                  dir_opp = 2;
              }
              else if (z_only < -THRESH_Z_UP_OPP){
                  dir_opp = 3;
              }
              else if ((z_only > THRESH_Z_DOWN_OPP)){
                  dir_opp = 4;
              }
            }
            // debounce: count consecutive samples showing the same direction;
            // a different direction or no direction restarts the count
            if (dir_opp != 0 && dir_opp == last_dir_opp){
                same_count_opp++;
            } else {
                same_count_opp = (dir_opp != 0) ? 1 : 0;
            }
            last_dir_opp = dir_opp;
            
            if (dir != 0 && dir == last_dir){
                same_count++;
            } else {
                same_count = (dir != 0) ? 1 : 0;
            }
            last_dir = dir;

            if (same_count > ACCEL_DEBOUNCE_READS){
                // user_input = dir;
                valid_input_first_half = 1;
                // printf("user_input: %d \n", user_input);
                // break;
            }
            if ((same_count_opp > ACCEL_DEBOUNCE_READS) & valid_input_first_half){
                user_input = dir;
                valid_input = 1;
                printf("user_input: %d \n", user_input);
                break;
            }
            user_input = 0;
        }
        
        if(valid_input){
          valid_input = 0;
            // take in the user input and check whether the input match the required spell
          if (user_input == required_spell){
            // take next spell
            required_spell = nextSpellGenerator(); // generating next move 1 to 4
            if (required_spell == 1){
              printf("target spell: right \n");
            }else if (required_spell == 2){
              printf("target spell: left \n");
            }else if (required_spell == 3){
              printf("target spell: up \n");
            }else{
              printf("target spell: down \n");
            }
            
            fpgaSendRound(required_spell, FPGA_FLAG_RIGHT);
            TIM2->CNT = 0; // restart timer
            time_up = 0;
          } else {
            // wrong spell casted but time did not run out
            // no need to generate new spell, but report that a wrong spell was casted

            fpgaSendRound(required_spell, FPGA_FLAG_WRONG);
          }
            
            
            
        }

        // wait for button to be released
        while(en){
            en = digitalRead(BUTTON_PIN);
            if (time_up){
              break;
            }
        }

        if (time_up){
            time_up = 0;
            required_spell = nextSpellGenerator(); // generating next move
            if (required_spell == 1){
              printf("target spell: right \n");
            }else if (required_spell == 2){
              printf("target spell: left \n");
            }else if (required_spell == 3){
              printf("target spell: up \n");
            }else{
              printf("target spell: down \n");
            }
            fpgaSendRound(required_spell, FPGA_FLAG_TIMEOUT);
            TIM2->CNT = 0; // restart timer
        }
    }
}


void TIM2_IRQHandler(void){
    if (TIM2->SR & TIM_SR_UIF) {      // was it the overflow?
        TIM2->SR &= ~TIM_SR_UIF;
        time_up = 1;
    }
} 
