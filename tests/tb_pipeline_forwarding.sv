`timescale 1ns/1ps
`include "riscv_test_instr.svh"

module tb_pipeline_forwarding;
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
                $display("FAIL tb_pipeline_forwarding: x%0d=%h expected=%h",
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

        imem[0] = rv_addi(5'd1, 5'd0, 12'd5);  // x1 = 5
        imem[1] = rv_add (5'd2, 5'd1, 5'd1);  // x2 = 10, EX/MEM forwarding
        imem[2] = rv_add (5'd3, 5'd2, 5'd1);  // x3 = 15, MEM + WB forwarding
        imem[3] = rv_sub (5'd4, 5'd3, 5'd2);  // x4 = 5
        imem[4] = rv_add (5'd5, 5'd4, 5'd1);  // x5 = 10

        clk = 1'b0;
        rst = 1'b1;
        dbg_reg_addr = 5'd0;

        repeat (2) @(posedge clk);
        rst = 1'b0;

        repeat (18) @(posedge clk);

        check_reg(5'd1, 32'd5);
        check_reg(5'd2, 32'd10);
        check_reg(5'd3, 32'd15);
        check_reg(5'd4, 32'd5);
        check_reg(5'd5, 32'd10);

        $display("PASS tb_pipeline_forwarding");
        $finish;
    end
endmodule
