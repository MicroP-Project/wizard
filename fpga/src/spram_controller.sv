// Jessica Li & Ellen Yu  |  jesli@g.hmc.edu & ellyu@g.hmc.edu  |  11/29/2026
// Controls SPRAM boot-loader initialization (S0 -> S1) and per-row sprite prefetch (S2)
// S1 writes the sprite words sent by the MCU over SPI (sprite_spi_loader) and waits
// until all of them have arrived (load_done).

module spram_controller (
    input  logic        clk,             // 24 MHz system clock (int_osc)
    input  logic        nrst,            // Active-low synchronized reset (nrst_int)
    input  logic [4:0]  row_addr,        // Synchronized 0..31 row_addr
    input  logic [3:0]  score_tens,
    input  logic [3:0]  score_ones,
    input  logic [3:0]  life_ones,
    input  logic [1:0]  arrow_dir,
    input  logic        ghost_frame,     // from ghost_animator: which ghost frame (0/1) to read
    input  logic        load_we,         // from sprite_spi_loader: write one sprite word
    input  logic [8:0]  load_addr,       // 9 bits: ghost lives at 0x100..0x17F
    input  logic        load_done,       // from sprite_spi_loader: all sprite words written
    output logic        init_we,
    output logic [13:0] addr,
    output logic        fully_loaded_en,
    output logic [4:0]  pixel_ff_en,
    output logic        init_done
);
    typedef enum logic [1:0] { S0_WAIT, S1_INIT, S2_READ } state_t;
    state_t     state, next_state;
    logic [7:0] cnt;
    logic [4:0] latched_row;
    logic       first_read_done;

    // Clamped local row offsets inside the 3x5 digits, 12x12 arrow and 17x18 ghost
    logic [2:0] digit_row;
    logic [3:0] arrow_row;
	logic [5:0] ghost_row; // 0 to 17 (ghost row for row_addr 1..18)

    always_comb begin
        if (row_addr >= 5'd2 && row_addr <= 5'd6)
            digit_row = row_addr[2:0] - 3'd2;
        else if (row_addr >= 5'd8 && row_addr <= 5'd12)
            digit_row = row_addr[2:0];
        else
            digit_row = 3'd0;
        
		if (row_addr >= 5'd14 && row_addr <= 5'd25)
            arrow_row = row_addr[3:0] - 4'd14; // arrow_row keeps track of which row of the arrow its on relative to its box;
        else
            arrow_row = 4'd0;
		
		// bottom half
		if (row_addr >= 5'd1 && row_addr <= 5'd18) // (matrix rows 32...49, row_addr 1-18 bot_rgb)
            ghost_row = row_addr - 5'd1;   // full 5 bits: row_addr[3:0] wrapped for row_addr 16..18
        else
            ghost_row = 4'd0;
			
    end

    // State & counter
    always_ff @(posedge clk) begin
        if (!nrst) begin
            state           <= S0_WAIT;
            cnt             <= 8'd0;
            latched_row     <= 5'd0;
            first_read_done <= 1'b0;
        end else begin
            state <= next_state;

            if (state != next_state) begin
                cnt <= 8'd0;
            end else if (state == S0_WAIT || state == S1_INIT) begin
                cnt <= cnt + 8'd1;
            end else if (state == S2_READ) begin
                // Trigger a 11-cycle prefetch immediately upon entering S2_READ and on every row change
                if (!first_read_done || (row_addr != latched_row)) begin
                    latched_row     <= row_addr;
                    first_read_done <= 1'b1;
                    cnt             <= 8'd1;
                end else if (cnt != 8'd0 && cnt < 8'd11) begin
                    cnt <= cnt + 8'd1;
                end else begin
                    cnt <= 8'd0;
                end
            end
        end
    end

    // Next-state transitions
    always_comb begin
        next_state = state;
        case (state)
            S0_WAIT: if (cnt == 8'd15)  next_state = S1_INIT;
            S1_INIT: if (load_done)     next_state = S2_READ;
            S2_READ: next_state = S2_READ;
            default: next_state = S0_WAIT;
        endcase
    end

    // Control signals to datapath (includes address!)
    always_comb begin
        init_we         = (state == S1_INIT) && load_we;
        init_done       = (state == S2_READ) && first_read_done;
        addr            = (state == S1_INIT) ? {5'd0, load_addr} : {6'd0, cnt};
        pixel_ff_en     = 4'b0000;
        fully_loaded_en = 1'b0;

        if (state == S2_READ) begin
            case (cnt) // addr is 14 bits
                8'd1: addr            = {7'd0, score_tens, digit_row};
                8'd2: pixel_ff_en[0]  = 1'b1;
                8'd3: addr            = {7'd0, score_ones, digit_row};
                8'd4: pixel_ff_en[1]  = 1'b1;
                8'd5: addr            = {7'd0, life_ones,  digit_row};
                8'd6: pixel_ff_en[2]  = 1'b1;
                8'd7: addr            = {7'b1, 1'b0, arrow_dir, arrow_row}; // 1_0_dd_rrrr: arrow
                8'd8: pixel_ff_en[3]  = 1'b1;
				8'd9: addr            = {5'd0, 1'b1, 1'b0, ghost_frame, ghost_row[4:0], 1'b1};  // 1_0_s_rrrrr_h: ghost frame s, h=1 (pixels 15..0)
                8'd10: pixel_ff_en[4]  = 1'b1;
                8'd11: fully_loaded_en = 1'b1;
                default: ;
            endcase
        end
    end
endmodule