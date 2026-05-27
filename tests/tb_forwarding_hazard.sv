`timescale 1ns/1ps
`include "riscv_defs.svh"

module tb_forwarding_hazard;
    logic [4:0] deex_rs1;
    logic [4:0] deex_rs2;
    logic       exmem_v;
    logic [4:0] exmem_rd;
    logic       exmem_reg_write;
    logic       exmem_mem_read;
    logic       memwb_v;
    logic [4:0] memwb_rd;
    logic       memwb_reg_write;
    logic [1:0] fwd_a_sel;
    logic [1:0] fwd_b_sel;

    logic       ifde_v;
    logic [4:0] ifde_rs1;
    logic [4:0] ifde_rs2;
    logic       ifde_uses_rs1;
    logic       ifde_uses_rs2;
    logic       deex_v;
    logic [4:0] deex_rd;
    logic       deex_mem_read;
    logic       branch_taken;
    logic       pc_we;
    logic       ifde_we;
    logic       ifde_flush;
    logic       deex_flush;
    logic       load_use_hazard;

    riscv_forwarding_unit forwarding_unit (
        .deex_rs1        (deex_rs1),
        .deex_rs2        (deex_rs2),
        .exmem_v         (exmem_v),
        .exmem_rd        (exmem_rd),
        .exmem_reg_write (exmem_reg_write),
        .exmem_mem_read  (exmem_mem_read),
        .memwb_v         (memwb_v),
        .memwb_rd        (memwb_rd),
        .memwb_reg_write (memwb_reg_write),
        .fwd_a_sel       (fwd_a_sel),
        .fwd_b_sel       (fwd_b_sel)
    );

    riscv_hazard_unit hazard_unit (
        .ifde_v          (ifde_v),
        .ifde_rs1        (ifde_rs1),
        .ifde_rs2        (ifde_rs2),
        .ifde_uses_rs1   (ifde_uses_rs1),
        .ifde_uses_rs2   (ifde_uses_rs2),
        .deex_v          (deex_v),
        .deex_rd         (deex_rd),
        .deex_mem_read   (deex_mem_read),
        .branch_taken    (branch_taken),
        .pc_we           (pc_we),
        .ifde_we         (ifde_we),
        .ifde_flush      (ifde_flush),
        .deex_flush      (deex_flush),
        .load_use_hazard (load_use_hazard)
    );

    task automatic check_fwd(input [1:0] expected_a, input [1:0] expected_b);
        begin
            #1;
            if (fwd_a_sel !== expected_a || fwd_b_sel !== expected_b) begin
                $display("FAIL tb_forwarding_hazard: fwd a=%0d b=%0d expected a=%0d b=%0d",
                         fwd_a_sel, fwd_b_sel, expected_a, expected_b);
                $finish;
            end
        end
    endtask

    task automatic check_hazard(input expected_pc_we,
                                input expected_ifde_we,
                                input expected_ifde_flush,
                                input expected_deex_flush,
                                input expected_load_use);
        begin
            #1;
            if (pc_we !== expected_pc_we ||
                ifde_we !== expected_ifde_we ||
                ifde_flush !== expected_ifde_flush ||
                deex_flush !== expected_deex_flush ||
                load_use_hazard !== expected_load_use) begin
                $display("FAIL tb_forwarding_hazard: bad hazard outputs");
                $finish;
            end
        end
    endtask

    initial begin
        deex_rs1 = 5'd1;
        deex_rs2 = 5'd2;
        exmem_v = 1'b1;
        exmem_rd = 5'd1;
        exmem_reg_write = 1'b1;
        exmem_mem_read = 1'b0;
        memwb_v = 1'b1;
        memwb_rd = 5'd2;
        memwb_reg_write = 1'b1;
        check_fwd(FWD_MEM, FWD_WB);

        exmem_mem_read = 1'b1;
        memwb_rd = 5'd1;
        check_fwd(FWD_WB, FWD_RF);

        exmem_mem_read = 1'b0;
        exmem_rd = 5'd0;
        memwb_rd = 5'd0;
        check_fwd(FWD_RF, FWD_RF);

        ifde_v = 1'b1;
        ifde_rs1 = 5'd5;
        ifde_rs2 = 5'd6;
        ifde_uses_rs1 = 1'b1;
        ifde_uses_rs2 = 1'b0;
        deex_v = 1'b1;
        deex_rd = 5'd5;
        deex_mem_read = 1'b1;
        branch_taken = 1'b0;
        check_hazard(1'b0, 1'b0, 1'b0, 1'b1, 1'b1);

        branch_taken = 1'b1;
        check_hazard(1'b1, 1'b1, 1'b1, 1'b1, 1'b1);

        $display("PASS tb_forwarding_hazard");
        $finish;
    end
endmodule
