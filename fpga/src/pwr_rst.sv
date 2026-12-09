// Jessica Li & Ellen Yu  |  jesli@g.hmc.edu & ellyu@g.hmc.edu  |  11/28/2026
// once power on/reset button click, hold reset for wait time to make sure everything is stabilized before moving on (SPRAM has a brief wake up delay)
// pwr_rst exists to give HSOSC and SPRAM enough wake-up time to stabilize before it starts writing to SPRAM.

module pwr_rst #(
	parameter WIDTH = 16,
	parameter MAX_COUNT = 65536 // count for 48 Mhz means a ~1.365 ms hold, 24 Mhz means double
	) (
	input   logic   clk, nrst_in,
	output  logic nrst_out
	);
	
	logic   nrst_sync;
	logic   [WIDTH-1:0] cnt;
	assign  nrst_out = (cnt == MAX_COUNT-1); // reset released once counter reaches max count
	
	// 2-FF synchronizer on Pin 34 external reset button
    sync #(.WIDTH(1)) u_sync (
        .clk,
        .d(nrst_in),
        .q(nrst_sync)
    );
	
	counter #(
        .WIDTH     (WIDTH),
        .MAX_COUNT (MAX_COUNT)
    ) u_pwr_cnt (
        .clk   (clk),
        .nrst  (nrst_in),
        .en    (~nrst_out),
        .count (cnt)
    );

endmodule