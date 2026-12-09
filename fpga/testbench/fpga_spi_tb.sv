// Jessica Li & Ellen Yu  |  jesli@g.hmc.edu & ellyu@g.hmc.edu  |  12/09/2026
// Testbench for the fpga_spi module (SPI mode 3, MSB first, packet latched on cs rising)

`timescale 1 ns/1 ns

module fpga_spi_tb();
	logic       sck, sdi, cs;
	logic       sdo;
	logic [7:0] packet;

	fpga_spi #(.N(8)) dut(.sck, .sdi, .sdo, .cs, .packet);

	// send one byte like the MCU: sck idles high, MOSI changes on the falling edge,
	// FPGA samples on the rising edge (100 ns sck period)
	task automatic send_byte(input logic [7:0] b);
		cs = 0; #50;
		for (int i = 7; i >= 0; i--) begin
			sck = 0; sdi = b[i]; #50;
			sck = 1;             #50;
		end
		#50 cs = 1; #50;
	endtask

	initial begin
		sck = 1; sdi = 0; cs = 1; #100;

		// right spell: packet = 0000_0001
		send_byte(8'h01);
		assert (packet == 8'h01) $display("PASSED! packet = 01 at time %0t", $time);
			else $error("FAILED! packet should be 01, got %h at time %0t", packet, $time);

		// dir = 2, timeout: packet = 0001_0100
		send_byte(8'h14);
		assert (packet == 8'h14) $display("PASSED! packet = 14 at time %0t", $time);
			else $error("FAILED! packet should be 14, got %h at time %0t", packet, $time);

		// alternating bits to catch any bit-order mistake
		send_byte(8'hA5);
		assert (packet == 8'hA5) $display("PASSED! packet = A5 at time %0t", $time);
			else $error("FAILED! packet should be A5, got %h at time %0t", packet, $time);

		// packet only updates on cs rising: toggling sck with cs high changes nothing
		for (int i = 0; i < 8; i++) begin
			sck = 0; sdi = 0; #50;
			sck = 1;          #50;
		end
		assert (packet == 8'hA5) $display("PASSED! packet held while cs is high at time %0t", $time);
			else $error("FAILED! packet should hold at A5, got %h at time %0t", packet, $time);

		#100 $stop;
	end
endmodule
