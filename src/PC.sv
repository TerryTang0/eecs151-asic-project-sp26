`default_nettype none

import const_pkg::*;

module PC #(
    parameter int DATA_WIDTH = CPU_ADDR_BITS
) (
    input logic                     clk,
    input logic                     reset,
    input logic                     PCWEn,
    input logic [DATA_WIDTH-1:0]    NextPC,
    output logic [DATA_WIDTH-1:0]   CurrentPC
);

    always_ff @(posedge clk) begin
        if (reset) begin
            CurrentPC <= PC_RESET;
        end else if (PCWEn) begin
            CurrentPC <= NextPC;
        end
    end


    // PC_RESET Assertion
    `ifndef SYNTHESIS

        property PC_reset;
            @(posedge clk)
            reset |=> (CurrentPC == PC_RESET);
        endproperty
    
        assert property(PC_reset)
            else $error ("PC reset FAILED!");
    
    `endif

endmodule
            


