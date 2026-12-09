// Jessica Li & Ellen Yu  |  jesli@g.hmc.edu & ellyu@g.hmc.edu  |  12/8/2026

// Submodule to bring cs into the clock domain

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
          
// This module wraps what used to be in top:
/*
    // bring cs into the clk domain (2 flops for metastability + 1 for edge detect)
    always_ff @(posedge int_osc)
        cs_sync <= {cs_sync[1:0], cs};

    // end of a packet; packet was latched on the real cs edge a few clks ago, so it is stable now
    assign cs_rise = cs_sync[1] & ~cs_sync[2];
	*/