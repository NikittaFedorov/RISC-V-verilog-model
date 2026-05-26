`timescale 1ns/1ps
`include "riscv_defs.svh"

module riscv_alu (
    input  logic [31:0] a,
    input  logic [31:0] b,
    input  logic [3:0]  op,
    output logic [31:0] y
);

    always_comb begin
        case (op)
            ALU_ADD:    y = a + b;
            ALU_SUB:    y = a - b;
            ALU_PASS_B: y = b;
            default:    y = 32'b0;
        endcase
    end

endmodule
