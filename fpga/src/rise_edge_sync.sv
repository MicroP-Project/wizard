// Jessica Li & Ellen Yu  |  jesli@g.hmc.edu & ellyu@g.hmc.edu  |  12/8/2026

// Submodule to bring cs into the clock domain, output a 1-cycle pulse on the rising edge of cs 
// for use in other modules.

module rise_edge_sync (
		input logic clk,
		input logic d,
		output logic sync_out,        // leave unconnected if unused
	    output logic rise
	);
    logic d_prev;

    sync #(.WIDTH(1)) u_sync (
        .clk (clk),
        .d   (d),
        .q   (sync_out)
    );
	
	// save previous synchronized value to detect transitions
    always_ff @(posedge clk)
        d_prev <= sync_out;

	// High for 1 clk cycle when sync_out transitions from 0 to 1
    assign rise = sync_out & ~d_prev;
	
endmodule
          
