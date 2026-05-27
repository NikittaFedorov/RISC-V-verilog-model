`timescale 1ns/1ps
`include "riscv_defs.svh"

module riscv_hazard_unit (
    input  logic       ifde_v,
    input  logic [4:0] ifde_rs1,
    input  logic [4:0] ifde_rs2,
    input  logic       ifde_uses_rs1,
    input  logic       ifde_uses_rs2,

    input  logic       deex_v,
    input  logic [4:0] deex_rd,
    input  logic       deex_mem_read,

    input  logic       branch_taken,

    output logic       pc_we,
    output logic       ifde_we,
    output logic       ifde_flush,
    output logic       deex_flush
);

    logic load_use_hazard;

    assign load_use_hazard = deex_v && deex_mem_read && (deex_rd != 5'd0) &&
                             ifde_v &&
                             ((ifde_uses_rs1 && (ifde_rs1 == deex_rd)) ||
                              (ifde_uses_rs2 && (ifde_rs2 == deex_rd)));

    always @* begin
        pc_we      = 1'b1;
        ifde_we    = 1'b1;
        ifde_flush = 1'b0;
        deex_flush = 1'b0;

        if (branch_taken) begin
            ifde_flush = 1'b1;
            deex_flush = 1'b1;
        end else if (load_use_hazard) begin
            pc_we      = 1'b0;
            ifde_we    = 1'b0;
            deex_flush = 1'b1;
        end
    end

endmodule
