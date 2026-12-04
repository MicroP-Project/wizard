// fpga_spi.c
// Ellen Yu & Jessica Li
// ellyu@g.hmc.edu & jesli@hmc.edu
// Nov 14, 2026
// Driver for sending game state to the FPGA over SPI3.
// See fpga_spi.h for wiring and packet format.

#include "fpga_spi.h"

///////////////////////////////////////////////////////////////////////////////
// Chip select helpers
///////////////////////////////////////////////////////////////////////////////

// Start a packet: pull CS low so the FPGA starts shifting in bits.
void fpgaSelect(void) {
    digitalWrite(FPGA_CS_PIN, PIO_LOW);
}

// End a packet: wait for the last bit to finish, then pull CS high.
// The FPGA saves the packet on this rising edge of CS.
void fpgaDeselect(void) {
    // BSY = 1 while SPI3 is still sending. If CS went high before the last
    // bit finished, the FPGA would save the packet one bit short.
    while ((SPI3->SR & SPI_SR_BSY) != 0) {
        // do nothing, just wait
    }
    digitalWrite(FPGA_CS_PIN, PIO_HIGH);
}

///////////////////////////////////////////////////////////////////////////////
// Setup
///////////////////////////////////////////////////////////////////////////////

void initFPGA(void) {
    // initSPI3() enables GPIOA/GPIOB, sets PB3/4/5 to AF6, and leaves CS high.
    initSPI3(FPGA_SPI_BR, FPGA_SPI_CPOL, FPGA_SPI_CPHA);
    digitalWrite(FPGA_CS_PIN, PIO_HIGH);
}

///////////////////////////////////////////////////////////////////////////////
// Sending
///////////////////////////////////////////////////////////////////////////////

void fpgaSendPacket(uint8_t packet) {
    fpgaSelect();
    spi3SendReceive(packet);   // received byte (FPGA's garbage sdo) is ignored
    fpgaDeselect();
}

void fpgaLoadSprites(void) {
    // wait for the FPGA to finish booting (TIM15 ticks at 10 kHz after initTIM)
    RCC->APB2ENR |= RCC_APB2ENR_TIM15EN;
    initTIM(FPGA_DELAY_TIM);
    delay_millis(FPGA_DELAY_TIM, FPGA_BOOT_WAIT_MS * 10);   // arg is in 0.1 ms ticks

    fpgaSelect();
    spi3SendReceive(FPGA_SPRITE_LOAD_CMD);
    for (uint16_t addr = 0; addr < SPRITE_WORDS; addr++) {
        uint16_t word = spriteWord(addr);              // full 10-bit address (ghost 0x100+, face 0x200+)
        spi3SendReceive((char)(word >> 8));     // high byte first
        spi3SendReceive((char)(word & 0xFF));
    }
    spi3SendReceive(0x00);                       // pad: leaves fpga_spi's packet = 0 (no flags)
    fpgaDeselect();
}

void fpgaSendRound(uint8_t next_spell, uint8_t result) {
    // convert main.c spell number (1-4) to the display's arrow_dir encoding
    uint8_t dir;
    switch (next_spell) {
        case 1:  dir = FPGA_DIR_RIGHT; break;
        case 2:  dir = FPGA_DIR_LEFT;  break;
        case 3:  dir = FPGA_DIR_UP;    break;
        case 4:  dir = FPGA_DIR_DOWN;  break;
        default: dir = 0b00;           break;   // default case: 00
    }

    uint8_t spell_bits = (dir & 0b11) << 3;            // bits 4-3 (bit 5 = 0)
    uint8_t flag_bits  = (result     & 0b100111);        // bits 5, 2-0
    fpgaSendPacket(spell_bits | flag_bits);
}
