`timescale 1ns/1ps
`include "riscv_defs.svh"

module riscv_control_unit (
    input  logic [31:0] instr,
    output riscv_control_t cu
);

    logic [6:0] opcode;
    logic [2:0] funct3;
    logic [6:0] funct7;

    assign opcode = instr[6:0];
    assign funct3 = instr[14:12];
    assign funct7 = instr[31:25];

    always_comb begin
        cu = riscv_control_zero();

        case (opcode)
            OPCODE_LUI: begin
                cu.reg_write   = 1'b1;
                cu.alu_src_imm = 1'b1;
                cu.alu_op      = ALU_PASS_B;
                cu.wb_src      = WB_SRC_ALU;
            end
            OPCODE_OP_IMM: begin
                if (funct3 == 3'b000) begin
                    cu.reg_write   = 1'b1;
                    cu.alu_src_imm = 1'b1;
                    cu.alu_op      = ALU_ADD;
                    cu.wb_src      = WB_SRC_ALU;
                end
            end
            OPCODE_OP: begin
                if (funct3 == 3'b000) begin
                    cu.reg_write = 1'b1;
                    cu.wb_src    = WB_SRC_ALU;
                    if (funct7 == 7'b0100000) begin
                        cu.alu_op = ALU_SUB;
                    end else begin
                        cu.alu_op = ALU_ADD;
                    end
                end
            end
            OPCODE_LOAD: begin
                if (funct3 == 3'b010) begin
                    cu.reg_write   = 1'b1;
                    cu.mem_read    = 1'b1;
                    cu.alu_src_imm = 1'b1;
                    cu.alu_op      = ALU_ADD;
                    cu.wb_src      = WB_SRC_MEM;
                end
            end
            OPCODE_STORE: begin
                if (funct3 == 3'b010) begin
                    cu.mem_we      = 1'b1;
                    cu.alu_src_imm = 1'b1;
                    cu.alu_op      = ALU_ADD;
                    cu.wb_src      = WB_SRC_ALU;
                end
            end
            OPCODE_BRANCH: begin
                if (funct3 == 3'b000 || funct3 == 3'b001) begin
                    cu.is_branch = 1'b1;
                    cu.alu_op    = ALU_SUB;
                    cu.branch_op = (funct3 == 3'b001) ? BR_NE : BR_EQ;
                end
            end
            // default: begin
            //     cu = riscv_control_zero();
            // end
        endcase
    end

endmodule
