`default_nettype none

import const_pkg::*;

module Register #(
    parameter int DATA_WIDTH = CPU_DATA_BITS
) (
    input logic                     clk,
    input logic                     reset,
    input logic                     WEn,
    input logic [DATA_WIDTH-1:0]    din,
    output logic [DATA_WIDTH-1:0]   dout
);
    always_ff @(posedge clk) begin
        if (reset) begin
            dout <= '0;
        end else if (WEn) begin
            dout <= din;
        end
    end

    // Assertion
    property pipeline_reg;
        @(posedge clk) disable iff (reset)
        WEn |=> (dout == $past(din));
    endproperty

    a_reg_check: assert property (pipeline_reg)
        else $error("Pipeline mismatch: dout (%0h) != previous din (%0h)", dout, $past(din));

endmodule
    