`default_nettype none

import const_pkg::*;

module BranchComp #(
    parameter int unsigned DATA_WIDTH = CPU_DATA_BITS
) (
    input  logic [DATA_WIDTH-1:0]   rs1,
    input  logic [DATA_WIDTH-1:0]   rs2,
    input  logic                    BrUn,
    output logic                    BrEq,
    output logic                    BrLt
);
    always_comb begin
        if (BrUn) begin
            BrEq = (rs1 == rs2);
            BrLt = (rs1 < rs2);
        end else begin
            BrEq = ($signed(rs1) == $signed(rs2));
            BrLt = ($signed(rs1) < $signed(rs2));
        end
    end
endmodule