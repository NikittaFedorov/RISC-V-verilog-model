`timescale 1ns/1ps
`include "riscv_defs.svh"

module riscv_forwarding_unit (
    input  logic [4:0] deex_rs1,
    input  logic [4:0] deex_rs2,

    input  logic       exmem_v,
    input  logic [4:0] exmem_rd,
    input  logic       exmem_reg_write,
    input  logic       exmem_mem_read,

    input  logic       memwb_v,
    input  logic [4:0] memwb_rd,
    input  logic       memwb_reg_write,

    output logic [1:0] fwd_a_sel,
    output logic [1:0] fwd_b_sel
);

    always @* begin
        fwd_a_sel = FWD_RF;
        fwd_b_sel = FWD_RF;

        if (exmem_v && exmem_reg_write && !exmem_mem_read &&
            (exmem_rd != 5'd0) && (exmem_rd == deex_rs1)) begin
            fwd_a_sel = FWD_MEM;
        end else if (memwb_v && memwb_reg_write &&
                     (memwb_rd != 5'd0) && (memwb_rd == deex_rs1)) begin
            fwd_a_sel = FWD_WB;
        end

        if (exmem_v && exmem_reg_write && !exmem_mem_read &&
            (exmem_rd != 5'd0) && (exmem_rd == deex_rs2)) begin
            fwd_b_sel = FWD_MEM;
        end else if (memwb_v && memwb_reg_write &&
                     (memwb_rd != 5'd0) && (memwb_rd == deex_rs2)) begin
            fwd_b_sel = FWD_WB;
        end
    end

endmodule
