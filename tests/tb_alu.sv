`timescale 1ns/1ps
`include "riscv_defs.svh"

module tb_alu;
    logic [31:0] a;
    logic [31:0] b;
    logic [3:0]  op;
    logic [31:0] y;

    riscv_alu dut (
        .a  (a),
        .b  (b),
        .op (op),
        .y  (y)
    );

    task automatic check_y(input [31:0] expected);
        begin
            #1;
            if (y !== expected) begin
                $display("FAIL tb_alu: op=%0d a=%h b=%h y=%h expected=%h",
                         op, a, b, y, expected);
                $finish;
            end
        end
    endtask

    initial begin
        a = 32'd7; b = 32'd5; op = ALU_ADD;    check_y(32'd12);
        a = 32'd7; b = 32'd5; op = ALU_SUB;    check_y(32'd2);
        a = 32'd7; b = 32'd5; op = ALU_PASS_B; check_y(32'd5);

        $display("PASS tb_alu");
        $finish;
    end
endmodule
