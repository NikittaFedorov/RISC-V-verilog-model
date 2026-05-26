`timescale 1ns/1ps

module tb_pipeline_smoke;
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
                $display("FAIL tb_pipeline_smoke: x%0d=%h expected=%h",
                         reg_addr, dbg_reg_data, expected);
                $finish;
            end
        end
    endtask

    integer i;

    initial begin
        $dumpfile("dump.vcd");
        $dumpvars(0, tb_pipeline_smoke);

        for (i = 0; i < 64; i = i + 1) begin
            imem[i] = 32'h0000_0013;
        end

        // Dependencies are separated with nops in the first-stage CPU.
        imem[0]  = 32'h0000_00b7; // lui  x1, 0
        imem[1]  = 32'h0050_0113; // addi x2, x0, 5
        imem[2]  = 32'h0070_0193; // addi x3, x0, 7
        imem[3]  = 32'h0000_0013; // nop
        imem[4]  = 32'h0000_0013; // nop
        imem[5]  = 32'h0000_0013; // nop
        imem[6]  = 32'h0031_0233; // add  x4, x2, x3
        imem[7]  = 32'h4021_82b3; // sub  x5, x3, x2

        clk = 1'b0;
        rst = 1'b1;
        dbg_reg_addr = 5'd0;

        repeat (2) @(posedge clk);
        rst = 1'b0;

        repeat (18) @(posedge clk);

        check_reg(5'd0, 32'd0);
        check_reg(5'd1, 32'd0);
        check_reg(5'd2, 32'd5);
        check_reg(5'd3, 32'd7);
        check_reg(5'd4, 32'd12);
        check_reg(5'd5, 32'd2);

        if (dmem_we !== 1'b0) begin
            $display("FAIL tb_pipeline_smoke: unexpected dmem_we");
            $finish;
        end

        $display("PASS tb_pipeline_smoke");
        $finish;
    end
endmodule
