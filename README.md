## Wizard Academy

This repository contains MCU and FPGA code for the Wizard Academy game. In the FPGA folder, the code for the FPGA can be found in the "src" folder, and its test benches in the folder named "testbench". The MCU code is contained in its folder under the "lib" and "src" folders.


Wizard Academy (inspired by Halloween 2016 Google Doodle game) is an interactive game in which the player uses a motion-sensing wand to protect a wizard cat from an approaching ghost. A 64 × 64 RGB LED matrix displays the ghost, the cat, and an arrow that tells the player which way to move the wand. The player has five seconds to cast a spell by pressing down the button on the wand and waving the wand in the indicated direction. Each successful spell earns one point, and each ghost that reaches the cat costs one life. The player wins by reaching 42 points and loses when no lives remain.

This game was created for the final project of HMC ENGR155 - Microprocessor Systems: Design and Application course for fall '26. More information can be found on the [project website](https://microp-project.github.io/wizard-website/).