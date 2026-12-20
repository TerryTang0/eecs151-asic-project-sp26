`default_nettype none

/* All signals from control logic */

package control_pkg;

    // Signals pack for stage 0
    typedef struct packed {
        logic [1:0] PCSel;
        logic       PCWEn;  // Currently set as always 1 besides reset
    } s0_ctrl_t;

    // Signals pack for stage 1
    typedef struct packed {
        logic       BranchA;
        logic       BranchB;
        logic       BrEq;
        logic       BrLt;
        logic [1:0] ASel;
        logic [1:0] BSel;
        logic       BrUn;
        logic       CSRSel;
     } s1_ctrl_t;

    // Signals pack for stage 2 (one cycle delay)
    typedef struct packed {
        logic       Flush;
        logic       RegWEn;
        logic       MemWEn;
        logic       MemRead;
        logic       CSRWEn;
        logic [1:0] WBSel;
     } s1_s2_ctrl_t;

endpackage