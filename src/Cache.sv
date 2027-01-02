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
    INIT        = 3'd0,
    IDLE        = 3'd1,
    COMPARE     = 3'd2,
    HIT         = 3'd3,
    PRE_WB      = 3'd4,
    WB          = 3'd5,
    PRE_REFILL  = 3'd6,
    REFILL      = 3'd7
  } state_t;

  state_t state, next_state;

  // Handshake
  logic cpu_req_fire, mem_req_fire, mem_req_data_fire;

  assign cpu_req_fire      = cpu_req_valid && cpu_req_ready;
  assign mem_req_fire      = mem_req_valid && mem_req_ready;
  assign mem_req_data_fire = mem_req_data_valid && mem_req_data_ready;

  // Signal declaration
  logic [MEM_DATA_BITS-1:0]   mem_din, mem_dout;
  logic [WORD_ADDR_BITS-1:0]  saved_cpu_addr;
  logic [CPU_WIDTH-1:0]       stored_meta_dout, saved_cpu_data;
  logic [19:0]                tag, stored_tag;    // 20-bits offset. t=m-s-k=32-6-6=20
  logic [5:0]                 index;      // 6-bit index. log2((cache size/blocksize)/associativity) = log2((4096/64)/1) = 6
  logic [3:0]                 offset;     // 4-bit offset. Original offset width is log2(block size) = 6. The 2 least significant bits is discarded in cpu_req_addr
  logic [3:0]                 saved_write;    // Address in Data SRAM
  logic [1:0]                 data_sel, WB_count, refill_count;
  logic [5:0]                 init_count;
  logic                       stored_dirty, stored_valid;

  assign tag       = cpu_req_addr[29:10];
  assign index     = cpu_req_addr[9:4];
  assign offset    = cpu_req_addr[3:0];
  assign data_sel  = cpu_req_addr[1:0];

  // SRAM interface
  // Data SRAM declaration
  logic         data_ce;
  logic [3:0]   data_wmask, data_we;    // wmask is for byte in each word
  logic [7:0]   data_addr;    // 8 address bits for 256 words location
  logic [31:0]  data0_din, data1_din, data2_din, data3_din;
  logic [31:0]  data0_dout, data1_dout, data2_dout, data3_dout;
  
  // Metadata SRAM declaration
  logic         metadata_we, metadata_ce;
  logic [3:0]   metadata_wmask;
  logic [5:0]   metadata_addr;
  logic [31:0]  metadata_din, metadata_dout;

  // Instantiate SRAMs
  sram22_256x32m4w8 sram_data0 (
    .clk(clk),
    .rstb(~reset),
    .ce(data_ce),
    .we(data_we[0]),
    .wmask(data_wmask),
    .addr(data_addr),
    .din(data0_din),
    .dout(data0_dout)
  );

  sram22_256x32m4w8 sram_data1 (
    .clk(clk),
    .rstb(~reset),
    .ce(data_ce),
    .we(data_we[1]),
    .wmask(data_wmask),
    .addr(data_addr),
    .din(data1_din),
    .dout(data1_dout)
  );

  sram22_256x32m4w8 sram_data2 (
    .clk(clk),
    .rstb(~reset),
    .ce(data_ce),
    .we(data_we[2]),
    .wmask(data_wmask),
    .addr(data_addr),
    .din(data2_din),
    .dout(data2_dout)
  );

  sram22_256x32m4w8 sram_data3 (
    .clk(clk),
    .rstb(~reset),
    .ce(data_ce),
    .we(data_we[3]),
    .wmask(data_wmask),
    .addr(data_addr),
    .din(data3_din),
    .dout(data3_dout)
  );

  sram22_64x32m4w8 sram_metadata (
    .clk(clk),
    .rstb(~reset),
    .ce(metadata_ce),
    .we(metadata_we),
    .wmask(metadata_wmask),
    .addr(metadata_addr),
    .din(metadata_din),
    .dout(metadata_dout)
  );

  // FSM's sequential
  always_ff @(posedge clk) begin
    if (reset) begin
      state         <= INIT;
      init_count    <= '0;
      WB_count      <= '0;
      refill_count  <= '0;
    end else begin
      state <= next_state;
    end

    case(state)
      INIT: begin
        init_count <= init_count + 1'b1;
      end

      IDLE: begin
        WB_count      <= '0;
        refill_count  <= '0;

        if (cpu_req_fire) begin
          saved_cpu_addr <= cpu_req_addr;
          stored_tag <= metadata_dout[19:0];
          stored_dirty <= metadata_dout[20];
          stored_valid <= metadata_dout[21];
          stored_meta_dout <= metadata_dout;
          saved_write <= cpu_req_write;
          saved_cpu_data <= cpu_req_data;
        end
      end

      COMPARE: begin
      end

      HIT: begin
      end

      PRE_WB: begin
      end

      WB: begin
        if (mem_req_data_fire) begin
          WB_count <= WB_count +2'b01;
        end
      end

      PRE_REFILL: begin
      end

      REFILL: begin
        if (mem_resp_valid) begin
          refill_count <= refill_count + 2'b01;
        end
        // Update stored value for COMPARE state
        if (mem_resp_valid && (refill_count == 2'b11)) begin
          stored_tag <= metadata_din[19:0];
          stored_dirty <= metadata_din[20];
          stored_valid <= metadata_din[21];
          stored_meta_dout <= metadata_din;
        end
      end

    endcase

  end


  // FSM's Combinational
  always_comb begin
    
    next_state          = state;
    data_addr           = '0;
    metadata_addr       = '0;
    data0_din           = '0;
    data1_din           = '0;
    data2_din           = '0;
    data3_din           = '0;
    metadata_din        = '0;
    cpu_req_ready       = '0;

    mem_din             = '0;
    mem_req_valid       = '0;
    mem_req_rw          = '0;
    mem_req_addr        = '0;
    mem_req_data_valid  = '0;
    mem_req_data_mask   = 16'hFFFF;
    mem_req_data_bits   = '0;

    data_ce             = '0;
    data_we             = '0;
    data_wmask          = '0;

    metadata_ce         = '0;
    metadata_we         = '0;
    metadata_wmask      = 4'b1111;

    cpu_resp_valid      = '0;
    cpu_resp_data       = '0;

    case(state)
      INIT: begin
        // reset metadata SRAM
        metadata_ce   = 1'b1;
        metadata_we   = 1'b1;
        metadata_din  = '0;
        metadata_addr = init_count;

        if (init_count < 6'd63) begin
          next_state = INIT;
        end else begin
          next_state = IDLE;
        end
      end

      IDLE: begin
        metadata_we   = 1'b0;
        cpu_req_ready = 1'b1;

        if (cpu_req_fire) begin
          metadata_addr = index;
          next_state = COMPARE;
          metadata_addr = cpu_req_addr[9:4];
          metadata_ce = 1'b1;
        end else begin
          next_state = IDLE;
        end
      end

      COMPARE: begin
        if ((stored_tag == saved_cpu_addr[29:10]) && stored_valid) begin
          next_state = HIT;
        end else if (stored_dirty) begin
          next_state = PRE_WB;
        end else begin
          next_state = PRE_REFILL;
        end

        // read data SRAM
        data_ce = 1'b1;
        data_addr = {index, offset[3:2]};
      end

      HIT: begin
        // Read hit
        if (!saved_write) begin
          cpu_resp_valid = 1'b1;
          case(data_sel)
            2'b00: cpu_resp_data = data0_dout;
            2'b01: cpu_resp_data = data1_dout;
            2'b10: cpu_resp_data = data2_dout;
            2'b11: cpu_resp_data = data3_dout;
            default: ;
          endcase
        end else begin
          // Write hit
          data_we = 4'b0001 << data_sel;
          data_wmask = saved_write;
          data0_din = saved_cpu_data;
          data1_din = saved_cpu_data;
          data2_din = saved_cpu_data;
          data3_din = saved_cpu_data;

          metadata_ce = 1'b1;
          metadata_we = 1'b1;
          metadata_addr = index;
          metadata_din = {10'b0, 1'b1, 1'b1, tag};  // Update dirty bit
        end
        next_state = IDLE;
      end

      PRE_WB: begin
        // Read SRAM. SRAM has synchronous read. Update dout in sequential logic. dout will be ready in the next cycle
        data_ce     = 1'b1;
        data_addr   = {index, WB_count};
        mem_req_valid = 1'b1;
        
        if (mem_req_fire) begin
          next_state = WB;
        end

      end

      WB: begin
        mem_req_rw          = 1'b1;
        mem_req_data_mask   = 16'hFFFF;
        mem_req_addr        = {stored_meta_dout[19:0], index, WB_count};
        mem_din             = {data3_dout, data2_dout, data1_dout, data0_dout};

        if (mem_req_data_fire && (WB_count < 2'b11)) begin
          mem_req_data_bits = mem_din;
          next_state        = PRE_WB;
        end

        if (mem_req_data_fire && (WB_count == 2'b11)) begin
          mem_req_data_bits = mem_din;
          next_state        = PRE_REFILL;
        end
      end

      PRE_REFILL: begin
        mem_req_addr  = {saved_cpu_addr[29:4], 2'b00};
        mem_req_rw    = 1'b0;
        mem_req_valid = 1'b1;

        if (mem_req_fire) begin
         next_state = REFILL;
        end
      end

      REFILL: begin
        if (mem_resp_valid) begin
          data_ce         = 1'b1;
          data_we         = 4'b1111;
          data_wmask      = 4'b1111;
          data_addr       = {index, refill_count};

          data0_din = mem_resp_data[31:0];
          data1_din = mem_resp_data[63:32];
          data2_din = mem_resp_data[95:64];
          data3_din = mem_resp_data[127:96];

          if (refill_count == 2'b11) begin
            metadata_ce   = 1'b1;
            metadata_we   = 1'b1;
            metadata_addr = index;
            metadata_din  = {10'b0, 1'b1, 1'b0, saved_cpu_addr[29:10]};

            next_state = COMPARE;
          end
        end
      end

      default: next_state = INIT;

    endcase
  
  end

  `ifndef CACHE_DEBUG
  always_ff @(posedge clk) begin
      if (!reset) begin
          $display(
              "%m time=%0t state=%0d next=%0d cpu_valid=%b cpu_ready=%b mem_valid=%b mem_ready=%b resp_valid=%b",
              $time, state, next_state, cpu_req_valid, cpu_req_ready, mem_req_valid, mem_req_ready,mem_resp_valid
          );
      end
  end
  `endif

endmodule
