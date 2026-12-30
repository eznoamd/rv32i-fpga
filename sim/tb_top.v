`timescale 1ns/1ps
module tb_top;
    reg clk  = 0;
    reg btn1 = 0;
    always #18.5 clk = ~clk;

    wire [5:0] led;
    top #(.INIT_FILE("sim/programs/led.hex")) dut (.clk(clk), .btn1(btn1), .led(led));

    integer errors = 0;

    task check(input [8*24-1:0] name, input [5:0] expected);
        if (led !== expected) begin
            errors = errors + 1;
            $display("ERRO %0s: obtido %b, esperado %b", name, led, expected);
        end
    endtask

    initial begin
        repeat (30) @(negedge clk);
        check("apagado antes do HALT", 6'b111111);
        repeat (40) @(negedge clk);
        check("30 nos LEDs", ~6'd30);
        btn1 = 1;
        repeat (10) @(negedge clk);
        check("apagado no reset", 6'b111111);
        btn1 = 0;
        repeat (70) @(negedge clk);
        check("30 depois do reset", ~6'd30);

        if (errors != 0) begin
            $display("tb_top: %0d erro(s)", errors);
            $fatal(1);
        end
        $display("tb_top: OK");
        $finish;
    end
endmodule
