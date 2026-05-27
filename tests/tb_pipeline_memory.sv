`timescale 1ns/1ps
`include "riscv_test_instr.svh"

module tb_pipeline_memory;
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
    logic [31:0] dmem [0:63];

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
    assign dmem_rdata = dmem[dmem_addr[31:2]];

    always #5 clk = ~clk;

    always_ff @(posedge clk) begin
        if (dmem_we) begin
            dmem[dmem_addr[31:2]] <= dmem_wdata;
        end
    end

    task automatic check_reg(input [4:0] reg_addr, input [31:0] expected);
        begin
            dbg_reg_addr = reg_addr;
            #1;
            if (dbg_reg_data !== expected) begin
                $display("FAIL tb_pipeline_memory: x%0d=%h expected=%h",
                         reg_addr, dbg_reg_data, expected);
                $finish;
            end
        end
    endtask

    task automatic check_mem(input [31:0] word_addr, input [31:0] expected);
        begin
            #1;
            if (dmem[word_addr] !== expected) begin
                $display("FAIL tb_pipeline_memory: mem[%0d]=%h expected=%h",
                         word_addr, dmem[word_addr], expected);
                $finish;
            end
        end
    endtask

    integer i;

    initial begin
        for (i = 0; i < 64; i = i + 1) begin
            imem[i] = `RISCV_NOP;
            dmem[i] = 32'b0;
        end

        imem[0] = rv_addi(5'd1, 5'd0, 12'd42); // x1 = 42
        imem[1] = rv_sw  (5'd1, 5'd0, 12'd0);  // mem[0] = x1, store data forwarding
        imem[2] = rv_lw  (5'd2, 5'd0, 12'd0);  // x2 = mem[0]
        imem[3] = rv_add (5'd3, 5'd2, 5'd2);  // load-use stall, x3 = 84
        imem[4] = rv_sw  (5'd3, 5'd0, 12'd4);  // mem[1] = x3
        imem[5] = rv_lw  (5'd4, 5'd0, 12'd4);  // x4 = mem[1]
        imem[6] = rv_add (5'd5, 5'd4, 5'd1);  // load-use stall, x5 = 126

        clk = 1'b0;
        rst = 1'b1;
        dbg_reg_addr = 5'd0;

        repeat (2) @(posedge clk);
        rst = 1'b0;

        repeat (28) @(posedge clk);

        check_mem(32'd0, 32'd42);
        check_mem(32'd1, 32'd84);
        check_reg(5'd1, 32'd42);
        check_reg(5'd2, 32'd42);
        check_reg(5'd3, 32'd84);
        check_reg(5'd4, 32'd84);
        check_reg(5'd5, 32'd126);

        $display("PASS tb_pipeline_memory");
        $finish;
    end
endmodule
