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
    logic        pc_we;

    logic        ifde_v;
    logic [31:0] ifde_pc;
    logic [31:0] ifde_instr;
    logic        ifde_we;
    logic        ifde_flush;

    logic [4:0]  de_rs1;
    logic [4:0]  de_rs2;
    logic [4:0]  de_rd;
    logic [6:0]  de_opcode;
    logic [31:0] de_rs1v;
    logic [31:0] de_rs2v;
    logic [31:0] de_imm;
    logic        de_uses_rs1;
    logic        de_uses_rs2;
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
    logic        deex_flush;
    riscv_control_t deex_cu;

    logic [1:0]  fwd_a_sel;
    logic [1:0]  fwd_b_sel;
    logic [31:0] ex_src_a;
    logic [31:0] ex_rs2_forwarded;
    logic [31:0] ex_alu_b;
    logic [31:0] ex_alu;
    logic [31:0] ex_branch_target;
    logic        ex_branch_condition;
    logic        branch_taken;
    logic        load_use_hazard;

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
    assign pc_next = branch_taken ? ex_branch_target : (pc + 32'd4);

    assign de_rs1 = ifde_instr[19:15];
    assign de_rs2 = ifde_instr[24:20];
    assign de_rd  = ifde_instr[11:7];
    assign de_opcode = ifde_instr[6:0];

    always @* begin
        de_uses_rs1 = 1'b0;
        de_uses_rs2 = 1'b0;

        case (de_opcode)
            OPCODE_OP: begin
                de_uses_rs1 = 1'b1;
                de_uses_rs2 = 1'b1;
            end
            OPCODE_OP_IMM,
            OPCODE_LOAD: begin
                de_uses_rs1 = 1'b1;
            end
            OPCODE_STORE,
            OPCODE_BRANCH: begin
                de_uses_rs1 = 1'b1;
                de_uses_rs2 = 1'b1;
            end
            default: begin
                de_uses_rs1 = 1'b0;
                de_uses_rs2 = 1'b0;
            end
        endcase
    end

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

    riscv_forwarding_unit forwarding_unit (
        .deex_rs1        (deex_rs1),
        .deex_rs2        (deex_rs2),
        .exmem_v         (exmem_v),
        .exmem_rd        (exmem_rd),
        .exmem_reg_write (exmem_cu.reg_write),
        .exmem_mem_read  (exmem_cu.mem_read),
        .memwb_v         (memwb_v),
        .memwb_rd        (memwb_rd),
        .memwb_reg_write (memwb_cu.reg_write),
        .fwd_a_sel       (fwd_a_sel),
        .fwd_b_sel       (fwd_b_sel)
    );

    always @* begin
        case (fwd_a_sel)
            FWD_MEM: ex_src_a = exmem_alu;
            FWD_WB:  ex_src_a = wb_data;
            default: ex_src_a = deex_rs1v;
        endcase

        case (fwd_b_sel)
            FWD_MEM: ex_rs2_forwarded = exmem_alu;
            FWD_WB:  ex_rs2_forwarded = wb_data;
            default: ex_rs2_forwarded = deex_rs2v;
        endcase
    end

    assign ex_alu_b = deex_cu.alu_src_imm ? deex_imm : ex_rs2_forwarded;

    riscv_alu alu (
        .a  (ex_src_a),
        .b  (ex_alu_b),
        .op (deex_cu.alu_op),
        .y  (ex_alu)
    );

    always @* begin
        case (deex_cu.branch_op)
            BR_NE:   ex_branch_condition = (ex_src_a != ex_rs2_forwarded);
            default: ex_branch_condition = (ex_src_a == ex_rs2_forwarded);
        endcase
    end

    assign ex_branch_target = deex_pc + deex_imm;
    assign branch_taken = deex_v && deex_cu.is_branch && ex_branch_condition;

    riscv_hazard_unit hazard_unit (
        .ifde_v          (ifde_v),
        .ifde_rs1        (de_rs1),
        .ifde_rs2        (de_rs2),
        .ifde_uses_rs1   (de_uses_rs1),
        .ifde_uses_rs2   (de_uses_rs2),
        .deex_v          (deex_v),
        .deex_rd         (deex_rd),
        .deex_mem_read   (deex_cu.mem_read),
        .branch_taken    (branch_taken),
        .pc_we           (pc_we),
        .ifde_we         (ifde_we),
        .ifde_flush      (ifde_flush),
        .deex_flush      (deex_flush),
        .load_use_hazard (load_use_hazard)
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
            if (pc_we) begin
                pc <= pc_next;
            end

            if (ifde_flush) begin
                ifde_v     <= 1'b0;
                ifde_pc    <= 32'b0;
                ifde_instr <= `RISCV_NOP;
            end else if (ifde_we) begin
                ifde_v     <= 1'b1;
                ifde_pc    <= pc;
                ifde_instr <= imem_rdata;
            end

            if (deex_flush) begin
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
            end else begin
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
            end

            exmem_v     <= deex_v;
            exmem_pc    <= deex_pc;
            exmem_instr <= deex_instr;
            exmem_rd    <= deex_rd;
            exmem_alu   <= ex_alu;
            exmem_wd    <= ex_rs2_forwarded;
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
