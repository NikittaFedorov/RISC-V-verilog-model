`ifndef RISCV_DEFS_SVH
`define RISCV_DEFS_SVH

`define RISCV_NOP 32'h0000_0013

typedef struct packed {
    logic        reg_write;
    logic        mem_we;
    logic        mem_read;
    logic        alu_src_imm;
    logic        is_branch;
    logic        is_jump;
    logic [2:0]  branch_op;
    logic [3:0]  alu_op;
    logic [1:0]  wb_src;
} riscv_control_t;

localparam logic [3:0] ALU_ADD = 4'd0;
localparam logic [3:0] ALU_SUB = 4'd1;
localparam logic [3:0] ALU_PASS_B = 4'd2;

localparam logic [2:0] BR_EQ = 3'd0;
localparam logic [2:0] BR_NE = 3'd1;

localparam logic [1:0] WB_SRC_ALU = 2'd0;
localparam logic [1:0] WB_SRC_MEM = 2'd1;
localparam logic [1:0] WB_SRC_IMM = 2'd2;
localparam logic [1:0] WB_SRC_PC4 = 2'd3;

localparam logic [1:0] FWD_RF  = 2'd0;
localparam logic [1:0] FWD_MEM = 2'd1;
localparam logic [1:0] FWD_WB  = 2'd2;

localparam logic [6:0] OPCODE_LUI    = 7'b0110111;
localparam logic [6:0] OPCODE_OP_IMM = 7'b0010011;
localparam logic [6:0] OPCODE_OP     = 7'b0110011;
localparam logic [6:0] OPCODE_LOAD   = 7'b0000011;
localparam logic [6:0] OPCODE_STORE  = 7'b0100011;
localparam logic [6:0] OPCODE_BRANCH = 7'b1100011;

function automatic riscv_control_t riscv_control_zero();
    riscv_control_t cu;
    begin
        cu = '0;
        riscv_control_zero = cu;
    end
endfunction

`endif
