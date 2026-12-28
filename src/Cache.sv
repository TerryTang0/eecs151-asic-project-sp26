`default_nettype none

import const_pkg::*;

module cache #(
  parameter int unsigned LINES          = 64,
  parameter int unsigned CPU_WIDTH      = CPU_INST_BITS,
  parameter int unsigned WORD_ADDR_BITS = CPU_ADDR_BITS - $clog2(CPU_INST_BITS/8)
) (
  input  logic                         clk,
  input  logic                         reset,

  input  logic                         cpu_req_valid,
  output logic                         cpu_req_ready,
  input  logic [WORD_ADDR_BITS-1:0]    cpu_req_addr,
  input  logic [CPU_WIDTH-1:0]         cpu_req_data,
  input  logic [3:0]                   cpu_req_write,

  output logic                         cpu_resp_valid,
  output logic [CPU_WIDTH-1:0]         cpu_resp_data,

  output logic                         mem_req_valid,
  input  logic                         mem_req_ready,
  output logic [WORD_ADDR_BITS-1:$clog2(MEM_DATA_BITS/CPU_WIDTH)] mem_req_addr,
  output logic                         mem_req_rw,
  output logic                         mem_req_data_valid,
  input  logic                         mem_req_data_ready,
  output logic [MEM_DATA_BITS-1:0]     mem_req_data_bits,
  output logic [(MEM_DATA_BITS/8)-1:0] mem_req_data_mask,

  input  logic                         mem_resp_valid,
  input  logic [MEM_DATA_BITS-1:0]     mem_resp_data
);
    typedef enum logic [2:0] {
    INIT    = 3'd0,
    IDLE    = 3'd1,
    COMPARE = 3'd2,
    HIT     = 3'd3,
    WB      = 3'd4,
    REFILL  = 3'd5
  } state_t;

  state_t state, next_state;

  always_comb begin

    // Handshake
    logic [19:0]  tag;
    logic [5:0]   index;
    logic [3:0]   offset;
    logic         cpu_req_fire, mem_req_fire;

    tag       = cpu_req_addr[WORD_ADDR_BITS-1:10] ;
    index     = cpu_req_addr[9:4];
    offset    = cpu_req_addr[3:0];

    cpu_req_fire = cpu_req_valid && cpu_req_ready;
    mem_req_fire = mem_req_valid && mem_req_ready;

    // Signal declaration
    logic [1:0]   data_sel;
    logic [5:0]   meta_count;

    data_sel  = offset[1:0];

    // SRAM interface
    // Data SRAM declaration
    logic         data_ce, data_rstb, data0_we, data1_we, data2_we, data3_we;
    logic [3:0]   data_wmask;
    logic [8:0]   data_addr;    // 8 address bits for 256 words location
    logic [31:0]  data0_din, data1_din, data2_din, data3_din;
    logic [31:0]  data0_dout, data1_dout, data2_dout, data3_dout;

    // Metadata SRAM declaration
    logic         metadata_we, metadata_ce, metadata_rstb;
    logic [3:0]   metadata_wmask;
    logic [4:0]   metadata_addr;
    logic [31:0]  metadata_din, metadata_dout;

    // Instantiate SRAMs
    sram22_256x32m4w8 sram_data0 (
      .clk(clk),
      .rstb(data_rstb),
      .ce(data_ce),
      .we(data_we),
      .wmask(data_wmask),
      .addr(data_addr),
      .din(data0_din),
      .dout(data0_dout)
    );

    sram22_256x32m4w8 sram_data1 (
      .clk(clk),
      .rstb(data_rstb),
      .ce(data_ce),
      .we(data1_we),
      .wmask(data_wmask),
      .addr(data_addr),
      .din(data1_din),
      .dout(data1_dout)
    );

    sram22_256x32m4w8 sram_data2 (
      .clk(clk),
      .rstb(data_rstb),
      .ce(data_ce),
      .we(data2_we),
      .wmask(data_wmask),
      .addr(data_addr),
      .din(data2_din),
      .dout(data2_dout)
    );

    sram22_256x32m4w8 sram_data3 (
      .clk(clk),
      .rstb(data_rstb),
      .ce(data_ce),
      .we(data3_we),
      .wmask(data_wmask),
      .addr(data_addr),
      .din(data3_din),
      .dout(data3_dout)
    );

    sram22_64x32m4w8 sram_metadata (
      .clk(clk),
      .rstb(metadata_rstb),
      .ce(metadata_ce),
      .we(metadata_we),
      .wmask(metadata_wmask),
      .addr(metadata_addr),
      .din(metadata_din),
      .dout(metadata_dout)
    );
   
  end


  always_ff @(posedge clk) begin
    if (reset) begin
      state <= INIT;
      meta_count <= '0;
    end else begin
      state <= next_state;
      meta_count <= meta_count + 1'b1;

      case(state)
        INIT: begin
          metadata_ce <= 1'b1;

          metadata_din <= 
        end;

    end



  end

  

endmodule
