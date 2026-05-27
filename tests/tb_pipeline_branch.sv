`timescale 1ns/1ps
`include "riscv_test_instr.svh"

module tb_pipeline_branch;
    logic        clk;
    logic        rst;
    logic [31:0] imem_addr;
    logic [31:0] imem_rdata;
    logic [31:0] dmem_addr;
    logic [31:0] dmem_wdata;
    logic [31:0] dmem_rdata;
    logic        dmem_we;
    logic [4:0]  dbg_reg_addr;
    logic [31:0] dbg_reg_data;
    logic [31:0] imem [0:63];

    riscv_pipeline_cpu dut (
        .clk          (clk),
        .rst          (rst),
        .imem_addr    (imem_addr),
        .imem_rdata   (imem_rdata),
        .dmem_addr    (dmem_addr),
        .dmem_wdata   (dmem_wdata),
        .dmem_rdata   (dmem_rdata),
        .dmem_we      (dmem_we),
        .dbg_reg_addr (dbg_reg_addr),
        .dbg_reg_data (dbg_reg_data)
    );

    assign imem_rdata = imem[imem_addr[31:2]];
    assign dmem_rdata = 32'b0;

    always #5 clk = ~clk;

    task automatic check_reg(input [4:0] reg_addr, input [31:0] expected);
        begin
            dbg_reg_addr = reg_addr;
            #1;
            if (dbg_reg_data !== expected) begin
                $display("FAIL tb_pipeline_branch: x%0d=%h expected=%h",
                         reg_addr, dbg_reg_data, expected);
                $finish;
            end
        end
    endtask

    integer i;

    initial begin
        for (i = 0; i < 64; i = i + 1) begin
            imem[i] = `RISCV_NOP;
        end

        imem[0] = rv_addi(5'd1, 5'd0, 12'd1);   // x1 = 1
        imem[1] = rv_addi(5'd2, 5'd0, 12'd1);   // x2 = 1
        imem[2] = rv_beq (5'd1, 5'd2, 13'sd12); // taken to imem[5]
        imem[3] = rv_addi(5'd3, 5'd0, 12'd111); // flushed
        imem[4] = rv_addi(5'd3, 5'd0, 12'd123); // flushed
        imem[5] = rv_addi(5'd3, 5'd0, 12'd222); // branch target
        imem[6] = rv_addi(5'd4, 5'd0, 12'd9);   // continues after target
        imem[7] = rv_bne (5'd1, 5'd2, 13'sd8);  // not taken
        imem[8] = rv_addi(5'd5, 5'd0, 12'd7);   // must execute

        clk = 1'b0;
        rst = 1'b1;
        dbg_reg_addr = 5'd0;

        repeat (2) @(posedge clk);
        rst = 1'b0;

        repeat (26) @(posedge clk);

        check_reg(5'd1, 32'd1);
        check_reg(5'd2, 32'd1);
        check_reg(5'd3, 32'd222);
        check_reg(5'd4, 32'd9);
        check_reg(5'd5, 32'd7);

        $display("PASS tb_pipeline_branch");
        $finish;
    end
endmodule
