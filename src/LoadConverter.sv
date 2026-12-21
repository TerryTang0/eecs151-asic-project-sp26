`default_nettype none

import opcode_pkg::*;
import const_pkg::*;

module LoadConverter #(
    parameter int DATA_WIDTH = CPU_DATA_BITS,
    parameter int INST_WIDTH = CPU_INST_BITS,
    parameter int ADDR_WIDTH = CPU_ADDR_BITS
) (
    input logic [DATA_WIDTH-1:0]    din,
    input logic [ADDR_WIDTH-1:0]    addr,
    input logic [INST_WIDTH-1:0]    instruction,
    output logic [DATA_WIDTH-1:0]   dout
);
    always_comb begin
        logic [2:0]     opcode;
        logic [1:0]     offset;
        logic [7:0]     bytedata;
        logic [15:0]    halfword;

        opcode = instruction[14:12];
        offset = addr[1:0];

        case(offset)
            2'b00: bytedata = din[7:0];
            2'b01: bytedata = din[15:8];
            2'b10: bytedata = din[23:16];
            2'b11: bytedata = din[31:24];
            default: bytedata = '0;
        endcase

        halfword = offset[1] ? din[31:16] : din[15:0];

        case(opcode)
            FNC_LB: dout = {{24{bytedata[7]}}, bytedata[7:0]};
            FNC_LH: dout = {{16{halfword[15]}}, halfword[15:0]};
            FNC_LW: dout = din;
            FNC_LBU: dout = {24'b0, bytedata[7:0]};
            FNC_LHU: dout = {16'b0, halfword[15:0]};
            default: dout = '0;
        endcase
    end
endmodule