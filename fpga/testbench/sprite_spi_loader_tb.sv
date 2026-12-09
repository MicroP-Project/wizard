// Jessica Li & Ellen Yu  |  jesli@g.hmc.edu & ellyu@g.hmc.edu  |  12/09/2026
// Testbench for the sprite_spi_loader module (WORDS = 2 so the load frame is short)
// Load frame: 0xA5, word 0 hi/lo, word 1 hi/lo, 0x00 pad. SPI mode 3, 2.5 MHz sck.

`timescale 1 ns/1 ns

module sprite_spi_loader_tb();
	logic        clk, nrst;
	logic        sck, sdi, cs;
	logic        load_we;
	logic [9:0]  load_addr;
	logic [15:0] load_data;
	logic        load_done;

	// record every SPRAM write the loader makes
	int          n_writes;
	logic [9:0]  wr_addr [0:7];
	logic [15:0] wr_data [0:7];

	sprite_spi_loader #(.WORDS(2)) dut(.clk, .nrst, .sck, .sdi, .cs, .load_we, .load_addr, .load_data, .load_done);

	// generate clock (10 ns period)
	always begin
		clk = 0; #5;
		clk = 1; #5;
	end

	always @(posedge clk)
		if (load_we) begin
			wr_addr[n_writes] = load_addr;
			wr_data[n_writes] = load_data;
			n_writes++;
		end

	// one SPI byte, MSB first: MOSI changes on the falling edge, sampled on the rising edge
	task automatic spi_byte(input logic [7:0] b);
		for (int i = 7; i >= 0; i--) begin
			sck = 0; sdi = b[i]; #200;
			sck = 1;             #200;
		end
	endtask

	initial begin
		sck = 1; sdi = 0; cs = 1; n_writes = 0;
		nrst = 0; #22 nrst = 1;
		#200;

		// check outputs: nothing loaded yet
		assert (load_done == 1'b0) $display("PASSED! load_done low after reset at time %0t", $time);
			else $error("FAILED! load_done should be low after reset at time %0t", $time);

		// a 1-byte game packet is not a load frame
		cs = 0; #200;
		spi_byte(8'h05);
		#200 cs = 1; #500;
		assert (n_writes == 0 && load_done == 1'b0) $display("PASSED! game packet ignored at time %0t", $time);
			else $error("FAILED! game packet caused %0d writes at time %0t", n_writes, $time);

		// load frame: 0xA5, 0x1234, 0xABCD, pad
		cs = 0; #200;
		spi_byte(8'hA5);
		spi_byte(8'h12); spi_byte(8'h34);
		spi_byte(8'hAB); spi_byte(8'hCD);
		spi_byte(8'h00);
		#200 cs = 1; #500;

		assert (n_writes == 2) $display("PASSED! 2 words written at time %0t", $time);
			else $error("FAILED! expected 2 writes, got %0d at time %0t", n_writes, $time);
		assert (wr_addr[0] == 10'd0 && wr_data[0] == 16'h1234) $display("PASSED! word 0 = 1234 at addr 0");
			else $error("FAILED! word 0: addr %0d data %h", wr_addr[0], wr_data[0]);
		assert (wr_addr[1] == 10'd1 && wr_data[1] == 16'hABCD) $display("PASSED! word 1 = ABCD at addr 1");
			else $error("FAILED! word 1: addr %0d data %h", wr_addr[1], wr_data[1]);
		assert (load_done == 1'b1) $display("PASSED! load_done high after the last word at time %0t", $time);
			else $error("FAILED! load_done should be high at time %0t", $time);

		// a second load frame is ignored once loaded (load_done is sticky)
		cs = 0; #200;
		spi_byte(8'hA5);
		spi_byte(8'h11); spi_byte(8'h11);
		spi_byte(8'h22); spi_byte(8'h22);
		#200 cs = 1; #500;
		assert (n_writes == 2 && load_done == 1'b1) $display("PASSED! second load frame ignored at time %0t", $time);
			else $error("FAILED! second load frame caused writes (n_writes = %0d) at time %0t", n_writes, $time);

		#100 $stop;
	end
endmodule
