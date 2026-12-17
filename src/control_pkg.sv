`default_nettype none

/* All signals from control logic */

package control_pkg;

    // Signals pack for stage 0
    typedef struct packed (
        logic       PCSel;
        logic       PCWEn;
    ) s0_ctrl_t;

    // Signals pack for stage 1
    typedef struct packed (
        logic       RegWEn;
        logic       BrEq;
        logic       BrLt;
        logic [1:0] ASel;
        logic       BSel;
    ) s1_ctrl_t;

    // Signals pack for stage 2
    typedef struct packed (
        logic       Flush;
        logic       CSRSel;
        logic [3:0] MemWEn;
        logic       MenRead;
        logic [1:0] WBSel;
    ) s1_s2_ctrl_t;

endpackage