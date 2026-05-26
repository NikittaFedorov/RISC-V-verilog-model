`timescale 1ns/1ps
`include "riscv_defs.svh"

module riscv_imm_gen (
    input  logic [31:0] instr,
    output logic [31:0] imm
);

    logic [6:0] opcode;

    assign opcode = instr[6:0];

    always @* begin
        case (opcode)
            OPCODE_LUI: begin
                imm = {instr[31:12], 12'b0};
            end
            OPCODE_OP_IMM,
            OPCODE_LOAD: begin
                imm = {{20{instr[31]}}, instr[31:20]};
            end
            OPCODE_STORE: begin
                imm = {{20{instr[31]}}, instr[31:25], instr[11:7]};
            end
            OPCODE_BRANCH: begin
                imm = {{19{instr[31]}}, instr[31], instr[7],
                       instr[30:25], instr[11:8], 1'b0};
            end
            default: begin
                imm = 32'b0;
            end
        endcase
    end

endmodule
