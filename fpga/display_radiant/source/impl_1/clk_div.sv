// Jessica Li & Ellen Yu  |  jesli@g.hmc.edu & ellyu@g.hmc.edu  |  11/15/2026
// A simple clock divider that takes the HSOSC input
// Submodule for a 50% duty-cycle clock divider
module clk_div #(
    parameter DIVISOR = 16
) (
    input  logic clk,
    input  logic nrst,
    output logic tick
);
    logic [$clog2(DIVISOR)-1:0] cnt;

    always_ff @(posedge clk) begin
        if (!nrst) begin
            cnt  <= '0;
            tick <= 1'b0;
        end else if (cnt == DIVISOR - 1) begin
            cnt  <= '0;
            tick <= 1'b1;
        end else begin
            cnt  <= cnt + 1'b1;
            tick <= 1'b0;
        end
    end
endmodule
