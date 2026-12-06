`default_nettype none

import const_pkg::*;

module PCAdder #(
    parameter int DATA_WIDTH = CPU_DATA_BITS
) (
    input logic [CPU_ADDR_BITS-1:0]         CurrentPC,
    output logic [CPU_ADDR_BITS-1:0]        NextPC
);
    always_comb begin
        NextPC = CurrentPC + 32'd4;
    end
endmodule