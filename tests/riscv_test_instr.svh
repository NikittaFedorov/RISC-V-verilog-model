`ifndef RISCV_TEST_INSTR_SVH
`define RISCV_TEST_INSTR_SVH

`include "riscv_defs.svh"

function automatic [31:0] rv_lui(input [4:0] rd, input [19:0] imm20);
    begin
        rv_lui = {imm20, rd, OPCODE_LUI};
    end
endfunction

function automatic [31:0] rv_addi(input [4:0] rd,
                                  input [4:0] rs1,
                                  input signed [11:0] imm);
    begin
        rv_addi = {imm[11:0], rs1, 3'b000, rd, OPCODE_OP_IMM};
    end
endfunction

function automatic [31:0] rv_add(input [4:0] rd,
                                 input [4:0] rs1,
                                 input [4:0] rs2);
    begin
        rv_add = {7'b0000000, rs2, rs1, 3'b000, rd, OPCODE_OP};
    end
endfunction

function automatic [31:0] rv_sub(input [4:0] rd,
                                 input [4:0] rs1,
                                 input [4:0] rs2);
    begin
        rv_sub = {7'b0100000, rs2, rs1, 3'b000, rd, OPCODE_OP};
    end
endfunction

function automatic [31:0] rv_lw(input [4:0] rd,
                                input [4:0] rs1,
                                input signed [11:0] imm);
    begin
        rv_lw = {imm[11:0], rs1, 3'b010, rd, OPCODE_LOAD};
    end
endfunction

function automatic [31:0] rv_sw(input [4:0] rs2,
                                input [4:0] rs1,
                                input signed [11:0] imm);
    begin
        rv_sw = {imm[11:5], rs2, rs1, 3'b010, imm[4:0], OPCODE_STORE};
    end
endfunction

function automatic [31:0] rv_beq(input [4:0] rs1,
                                 input [4:0] rs2,
                                 input signed [12:0] imm);
    begin
        rv_beq = {imm[12], imm[10:5], rs2, rs1, 3'b000,
                  imm[4:1], imm[11], OPCODE_BRANCH};
    end
endfunction

function automatic [31:0] rv_bne(input [4:0] rs1,
                                 input [4:0] rs2,
                                 input signed [12:0] imm);
    begin
        rv_bne = {imm[12], imm[10:5], rs2, rs1, 3'b001,
                  imm[4:1], imm[11], OPCODE_BRANCH};
    end
endfunction

`endif
