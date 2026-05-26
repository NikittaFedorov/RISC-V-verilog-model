`timescale 1ns/1ps
`include "riscv_defs.svh"

module tb_imm_control;
    logic [31:0] instr;
    logic [31:0] imm;
    riscv_control_t cu;

    riscv_imm_gen imm_gen (
        .instr (instr),
        .imm   (imm)
    );

    riscv_control_unit control_unit (
        .instr (instr),
        .cu    (cu)
    );

    task automatic expect_imm(input [31:0] expected);
        begin
            #1;
            if (imm !== expected) begin
                $display("FAIL tb_imm_control: instr=%h imm=%h expected=%h",
                         instr, imm, expected);
                $finish;
            end
        end
    endtask

    task automatic expect_reg_alu(input [3:0] expected_alu_op,
                                  input       expected_imm_src);
        begin
            #1;
            if (!cu.reg_write || cu.alu_op !== expected_alu_op ||
                cu.alu_src_imm !== expected_imm_src) begin
                $display("FAIL tb_imm_control: bad control for instr=%h", instr);
                $finish;
            end
        end
    endtask

    initial begin
        instr = 32'h1234_50b7; expect_imm(32'h1234_5000); expect_reg_alu(ALU_PASS_B, 1'b1);
        instr = 32'hfff0_8093; expect_imm(32'hffff_ffff); expect_reg_alu(ALU_ADD, 1'b1);
        instr = 32'h4031_0133; expect_reg_alu(ALU_SUB, 1'b0);

        $display("PASS tb_imm_control");
        $finish;
    end
endmodule
