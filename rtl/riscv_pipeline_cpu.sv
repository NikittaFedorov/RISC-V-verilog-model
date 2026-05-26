`timescale 1ns/1ps
`include "riscv_defs.svh"

module riscv_pipeline_cpu (
    input  logic        clk,
    input  logic        rst,

    output logic [31:0] imem_addr,
    input  logic [31:0] imem_rdata,

    output logic [31:0] dmem_addr,
    output logic [31:0] dmem_wdata,
    input  logic [31:0] dmem_rdata,
    output logic        dmem_we,

    input  logic [4:0]  dbg_reg_addr,
    output logic [31:0] dbg_reg_data
);

    logic [31:0] pc;
    logic [31:0] pc_next;

    logic        ifde_v;
    logic [31:0] ifde_pc;
    logic [31:0] ifde_instr;

    logic [4:0]  de_rs1;
    logic [4:0]  de_rs2;
    logic [4:0]  de_rd;
    logic [31:0] de_rs1v;
    logic [31:0] de_rs2v;
    logic [31:0] de_imm;
    riscv_control_t de_cu;

    logic        deex_v;
    logic [31:0] deex_pc;
    logic [31:0] deex_instr;
    logic [4:0]  deex_rs1;
    logic [4:0]  deex_rs2;
    logic [4:0]  deex_rd;
    logic [31:0] deex_rs1v;
    logic [31:0] deex_rs2v;
    logic [31:0] deex_imm;
    riscv_control_t deex_cu;

    logic [31:0] ex_alu_b;
    logic [31:0] ex_alu;

    logic        exmem_v;
    logic [31:0] exmem_pc;
    logic [31:0] exmem_instr;
    logic [4:0]  exmem_rd;
    logic [31:0] exmem_alu;
    logic [31:0] exmem_wd;
    riscv_control_t exmem_cu;

    logic [31:0] mem_wb_data;

    logic        memwb_v;
    logic [31:0] memwb_pc;
    logic [31:0] memwb_instr;
    logic [4:0]  memwb_rd;
    logic [31:0] memwb_d;
    riscv_control_t memwb_cu;

    logic        wb_we;
    logic [4:0]  wb_addr;
    logic [31:0] wb_data;

    assign imem_addr = pc;
    assign pc_next = pc + 32'd4;

    assign de_rs1 = ifde_instr[19:15];
    assign de_rs2 = ifde_instr[24:20];
    assign de_rd  = ifde_instr[11:7];

    riscv_regfile regfile (
        .clk      (clk),
        .we       (wb_we),
        .wa       (wb_addr),
        .wd       (wb_data),
        .ra1      (de_rs1),
        .ra2      (de_rs2),
        .rd1      (de_rs1v),
        .rd2      (de_rs2v),
        .dbg_addr (dbg_reg_addr),
        .dbg_data (dbg_reg_data)
    );

    riscv_imm_gen imm_gen (
        .instr (ifde_instr),
        .imm   (de_imm)
    );

    riscv_control_unit control_unit (
        .instr (ifde_instr),
        .cu    (de_cu)
    );

    assign ex_alu_b = deex_cu.alu_src_imm ? deex_imm : deex_rs2v;

    riscv_alu alu (
        .a  (deex_rs1v),
        .b  (ex_alu_b),
        .op (deex_cu.alu_op),
        .y  (ex_alu)
    );

    assign dmem_addr  = exmem_alu;
    assign dmem_wdata = exmem_wd;
    assign dmem_we    = exmem_v && exmem_cu.mem_we;

    always @* begin
        case (exmem_cu.wb_src)
            WB_SRC_MEM: mem_wb_data = dmem_rdata;
            default:    mem_wb_data = exmem_alu;
        endcase
    end

    assign wb_addr = memwb_rd;
    assign wb_data = memwb_d;
    assign wb_we   = memwb_v && memwb_cu.reg_write && (memwb_rd != 5'd0);

    always_ff @(posedge clk) begin
        if (rst) begin
            pc <= 32'b0;

            ifde_v     <= 1'b0;
            ifde_pc    <= 32'b0;
            ifde_instr <= `RISCV_NOP;

            deex_v     <= 1'b0;
            deex_pc    <= 32'b0;
            deex_instr <= `RISCV_NOP;
            deex_rs1   <= 5'b0;
            deex_rs2   <= 5'b0;
            deex_rd    <= 5'b0;
            deex_rs1v  <= 32'b0;
            deex_rs2v  <= 32'b0;
            deex_imm   <= 32'b0;
            deex_cu    <= riscv_control_zero();

            exmem_v     <= 1'b0;
            exmem_pc    <= 32'b0;
            exmem_instr <= `RISCV_NOP;
            exmem_rd    <= 5'b0;
            exmem_alu   <= 32'b0;
            exmem_wd    <= 32'b0;
            exmem_cu    <= riscv_control_zero();

            memwb_v     <= 1'b0;
            memwb_pc    <= 32'b0;
            memwb_instr <= `RISCV_NOP;
            memwb_rd    <= 5'b0;
            memwb_d     <= 32'b0;
            memwb_cu    <= riscv_control_zero();
        end else begin
            pc <= pc_next;

            ifde_v     <= 1'b1;
            ifde_pc    <= pc;
            ifde_instr <= imem_rdata;

            deex_v     <= ifde_v;
            deex_pc    <= ifde_pc;
            deex_instr <= ifde_instr;
            deex_rs1   <= de_rs1;
            deex_rs2   <= de_rs2;
            deex_rd    <= de_rd;
            deex_rs1v  <= de_rs1v;
            deex_rs2v  <= de_rs2v;
            deex_imm   <= de_imm;
            deex_cu    <= ifde_v ? de_cu : riscv_control_zero();

            exmem_v     <= deex_v;
            exmem_pc    <= deex_pc;
            exmem_instr <= deex_instr;
            exmem_rd    <= deex_rd;
            exmem_alu   <= ex_alu;
            exmem_wd    <= deex_rs2v;
            exmem_cu    <= deex_v ? deex_cu : riscv_control_zero();

            memwb_v     <= exmem_v;
            memwb_pc    <= exmem_pc;
            memwb_instr <= exmem_instr;
            memwb_rd    <= exmem_rd;
            memwb_d     <= mem_wb_data;
            memwb_cu    <= exmem_v ? exmem_cu : riscv_control_zero();
        end
    end

endmodule
