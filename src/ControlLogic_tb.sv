`default_nettype none

import const_pkg::*;
import control_pkg::*;
import opcode_pkg::*;

module ControlLogic_tb;

    localparam int INST_WIDTH = CPU_INST_BITS;

    logic [INST_WIDTH-1:0]  s1_Instruction, s2_Instruction;
    logic                   reset;
    logic                   BrEq, BrLt;
    s1_s2_ctrl_t            s2_ctrl;
    s0_ctrl_t               s0_ctrl;
    s1_ctrl_t               s1_ctrl;
    s1_s2_ctrl_t            s1_s2_ctrl;

    // Expected control logic
    s0_ctrl_t               exp_s0_ctrl;
    s1_ctrl_t               exp_s1_ctrl;
    s1_s2_ctrl_t            exp_s1_s2_ctrl;   

    int error = 0;

    ControlLogic #(
        .INST_WIDTH(INST_WIDTH)
    ) DUT (
        .s1_Instruction(s1_Instruction),
        .s2_Instruction(s2_Instruction),
        .reset(reset),
        .BrEq(BrEq),
        .BrLt(BrLt),
        .s2_ctrl(s2_ctrl),
        .s0_ctrl(s0_ctrl),
        .s1_ctrl(s1_ctrl),
        .s1_s2_ctrl(s1_s2_ctrl)
    );
        
    task automatic ControlLogic_Check(
        input string        test_name,
        input s0_ctrl_t     expected_s0_ctrl,
        input s1_ctrl_t     expected_s1_ctrl,
        input s1_s2_ctrl_t  expected_s1_s2_ctrl
    );

        #5;

        if ((s0_ctrl == expected_s0_ctrl) && (s1_ctrl == expected_s1_ctrl) && (s1_s2_ctrl == expected_s1_s2_ctrl)) begin
            $display("PASS");
        end else begin
            $display("Fail: %s", test_name);
            $display("s0_ctrl:  expected = %d,  actual = %d", expected_s0_ctrl, s0_ctrl);
            $display("s1_ctrl:  expected = %d,  actual = %d", expected_s1_ctrl, s1_ctrl);
            $display("s1_s2_ctrl:  expected = %d,  actual = %d", expected_s1_s2_ctrl, s1_s2_ctrl);
            error++;
        end
    endtask

    task automatic ClearExp();
        exp_s0_ctrl    = '0;
        exp_s1_ctrl    = '0;
        exp_s1_s2_ctrl = '0;

        exp_s0_ctrl.PCWEn = 1'b1;
    endtask

    initial begin
        $dumpfile("ControlLogic.vcd");
        $dumpvars(0, ControlLogic_tb);

        // Test 1. reset
        reset          = 1'b1;
        s1_Instruction = '0;
        s2_Instruction = '0;
        s2_ctrl        = '0;
        BrEq           = 1'b0;
        BrLt           = 1'b0;

        ControlLogic_Check("Test 1: Reset", '0, '0, '0);
        reset = 1'b0;

        // Test 2. OPC_LUI
        ClearExp();

        s1_Instruction = 32'h123452B7;

        exp_s1_ctrl.BSel      = 2'b01;
        exp_s1_s2_ctrl.RegWEn = 1'b1;
        exp_s1_s2_ctrl.WBSel  = 2'b01;

        ControlLogic_Check("Test 2: LUI", exp_s0_ctrl, exp_s1_ctrl, exp_s1_s2_ctrl);

        // Test 3. AUIPC
        ClearExp();

        s1_Instruction = 32'h12121097;  // auipc x1, 0x12121

        exp_s1_ctrl.ASel = 2'b01;
        exp_s1_ctrl.BSel = 2'b01;
        exp_s1_s2_ctrl.RegWEn = 1'b1;
        exp_s1_s2_ctrl.WBSel = 2'b01;

        ControlLogic_Check("Test 3: AUIPC", exp_s0_ctrl, exp_s1_ctrl, exp_s1_s2_ctrl);

        // Test 4. JAL
        ClearExp();

        s1_Instruction = 32'h100000ef;  // jal x1, 0x100

        exp_s0_ctrl.PCSel = 2'b01;
        exp_s1_ctrl.ASel = 2'b01;
        exp_s1_ctrl.BSel = 2'b01;
        exp_s1_s2_ctrl.Flush = 1'b1;
        exp_s1_s2_ctrl.WBSel = 2'b10;
        exp_s1_s2_ctrl.RegWEn = 1'b1;

        ControlLogic_Check("Test 4: JAL", exp_s0_ctrl, exp_s1_ctrl, exp_s1_s2_ctrl);

        // Test 5. JALR
        ClearExp();

        s1_Instruction = 32'h010280e7;  // jalr x1, 16(x5)

        exp_s0_ctrl.PCSel = 2'b01;
        exp_s1_ctrl.ASel = 2'b00;
        exp_s1_ctrl.BSel = 2'b01;
        exp_s1_s2_ctrl.Flush = 1'b1;
        exp_s1_s2_ctrl.WBSel = 2'b10;
        exp_s1_s2_ctrl.RegWEn = 1'b1;

        ControlLogic_Check("Test 5: JALR", exp_s0_ctrl, exp_s1_ctrl, exp_s1_s2_ctrl);      

        // Test 6. Branch test 1
        ClearExp();

        s1_Instruction = 32'h00208863;  // beq x1, x2, 16
        BrEq           = 1'b1;
        BrLt           = 1'b0;

        exp_s0_ctrl.PCWEn    = 1'b1;
        exp_s0_ctrl.PCSel    = 2'b01;
        exp_s1_ctrl.ASel     = 2'b01;
        exp_s1_ctrl.BSel     = 2'b01;
        exp_s1_ctrl.BrUn     = 1'b0;
        exp_s1_s2_ctrl.Flush = 1'b1;

        ControlLogic_Check("Test 6: BEQ Taken", exp_s0_ctrl, exp_s1_ctrl, exp_s1_s2_ctrl);      

        // Test 7. Branch test 2
        ClearExp();
        s1_Instruction = 32'h00208863;  // beq x1, x2, 16
        BrEq           = 1'b0;
        BrLt           = 1'b0;

        exp_s0_ctrl.PCWEn    = 1'b1;
        exp_s0_ctrl.PCSel    = 2'b00;
        exp_s1_ctrl.ASel     = 2'b01;
        exp_s1_ctrl.BSel     = 2'b01;
        exp_s1_ctrl.BrUn     = 1'b0;
        exp_s1_s2_ctrl.Flush = 1'b0;

        ControlLogic_Check("Test 7: BEQ Not Taken", exp_s0_ctrl, exp_s1_ctrl, exp_s1_s2_ctrl);    

        // Test 8. Store
        ClearExp();
        s1_Instruction = 32'hfe540e23;  // sb x5, -4(x8)

        exp_s1_ctrl.BSel = 2'b01;
        exp_s1_ctrl.MemWEn = 1'b1;

        ControlLogic_Check("Test 8: Store", exp_s0_ctrl, exp_s1_ctrl, exp_s1_s2_ctrl);    

        // Test 9. Load
        ClearExp();
        s1_Instruction = 32'h01012503;  // lw x10, 16(x2)

        exp_s1_ctrl.BSel = 2'b01;
        exp_s1_ctrl.MemRead = 1'b1;
        exp_s1_s2_ctrl.RegWEn = 1'b1;

        ControlLogic_Check("Test 9: Load", exp_s0_ctrl, exp_s1_ctrl, exp_s1_s2_ctrl);    

        // Test 10. R-type
        ClearExp();
        s1_Instruction = 32'h002081b3;  // add x3, x1, x2

        exp_s1_s2_ctrl.WBSel = 2'b01;
        exp_s1_s2_ctrl.RegWEn = 1'b1;

        ControlLogic_Check("Test 10: R-type", exp_s0_ctrl, exp_s1_ctrl, exp_s1_s2_ctrl);    

        // Test 11. I-type
        ClearExp();
        s1_Instruction = 32'h01408193;  // addi x3, x1, 20
        
        exp_s1_ctrl.BSel = 2'b01;
        exp_s1_s2_ctrl.WBSel = 2'b01;
        exp_s1_s2_ctrl.RegWEn = 1'b1;

        ControlLogic_Check("Test 11: I-type", exp_s0_ctrl, exp_s1_ctrl, exp_s1_s2_ctrl);    

        // Test 12. CSRRW
        ClearExp();

        s1_Instruction = 32'h51e29073;

        exp_s1_ctrl.CSRSel = 1'b0;
        exp_s1_s2_ctrl.CSRWEn = 1'b1;

        ControlLogic_Check("Test 12: CSRRW", exp_s0_ctrl, exp_s1_ctrl, exp_s1_s2_ctrl);

        // Test 13. CSRRWI
        ClearExp();

        s1_Instruction = 32'h51e2D073;

        exp_s1_ctrl.CSRSel = 1'b1;
        exp_s1_s2_ctrl.CSRWEn = 1'b1;

        ControlLogic_Check("Test 13: CSRRWI", exp_s0_ctrl, exp_s1_ctrl, exp_s1_s2_ctrl);

        // Test 14. Data forwarding to ASel
        ClearExp();

        s1_Instruction = 32'h00328333;  // add x6, x5, x3
        s2_Instruction = 32'h00a00293;  // addi x5, x0, 10

        s2_ctrl.RegWEn = 1'b1;
        s2_ctrl.WBSel  = 2'b01;

        exp_s1_ctrl.ASel      = 2'b10;
        exp_s1_s2_ctrl.WBSel  = 2'b01;
        exp_s1_s2_ctrl.RegWEn = 1'b1;

        ControlLogic_Check("Test 14: forward_A", exp_s0_ctrl, exp_s1_ctrl, exp_s1_s2_ctrl);

        // Test 15. Data forwarding to BSel
        ClearExp();

        s1_Instruction = 32'h40518333;  // sub x6, x3, x5
        s2_Instruction = 32'h00a00293;  // addi x5, x0, 10

        s2_ctrl.RegWEn = 1'b1;
        s2_ctrl.WBSel  = 2'b01;

        exp_s1_ctrl.ASel      = 2'b00;
        exp_s1_ctrl.BSel      = 2'b10;
        exp_s1_s2_ctrl.WBSel  = 2'b01;
        exp_s1_s2_ctrl.RegWEn = 1'b1;

        ControlLogic_Check("Test 15: forward_B", exp_s0_ctrl, exp_s1_ctrl, exp_s1_s2_ctrl);

        // Test 16. Data forwarding to BranchA
        ClearExp();

        s1_Instruction = 32'h00208663;  // beq	x1,x2,2044 (from beq.dump test_3)
        s2_Instruction = 32'h00100093;  // li x1, 1
        BrEq           = 1'b1;
        BrLt           = 1'b0;

        exp_s0_ctrl.PCWEn    = 1'b1;
        exp_s0_ctrl.PCSel    = 2'b01;
        exp_s1_ctrl.BranchA = 1'b1;
        exp_s1_ctrl.BranchB = 1'b0;
        exp_s1_ctrl.ASel     = 2'b01;
        exp_s1_ctrl.BSel     = 2'b01;
        exp_s1_ctrl.BrUn     = 1'b0;
        exp_s1_s2_ctrl.Flush = 1'b1;

        ControlLogic_Check("Test 16: BranchA", exp_s0_ctrl, exp_s1_ctrl, exp_s1_s2_ctrl);

        // Test 17. Data forwarding to BranchB
        ClearExp();

        s1_Instruction = 32'h00208663;  // beq	x1,x2,2044 (from beq.dump test_3)
        s2_Instruction = 32'h00100113;  // li x2, 1
        BrEq           = 1'b1;
        BrLt           = 1'b0;

        exp_s0_ctrl.PCWEn    = 1'b1;
        exp_s0_ctrl.PCSel    = 2'b01;
        exp_s1_ctrl.BranchA = 1'b0;
        exp_s1_ctrl.BranchB = 1'b1;
        exp_s1_ctrl.ASel     = 2'b01;
        exp_s1_ctrl.BSel     = 2'b01;
        exp_s1_ctrl.BrUn     = 1'b0;
        exp_s1_s2_ctrl.Flush = 1'b1;

        ControlLogic_Check("Test 17: BranchB", exp_s0_ctrl, exp_s1_ctrl, exp_s1_s2_ctrl);

        // Test 18. Data forwarding to StoreSel
        ClearExp();
        s1_Instruction = 32'hfe540e23;  // sb x5, -4(x8)
        s2_Instruction = 32'h00500293;  // li x5, 5

        exp_s1_ctrl.BSel = 2'b01;
        exp_s1_ctrl.MemWEn = 1'b1;
        exp_s1_ctrl.StoreSel = 1'b1;

        ControlLogic_Check("Test 18: Store Forwarding", exp_s0_ctrl, exp_s1_ctrl, exp_s1_s2_ctrl);    


        if (error == 0) begin
            $display("All tests PASSED!");
        end else begin
            $display("There are %d tests FAILED in total", error);
        end

        $finish;
    end

endmodule
