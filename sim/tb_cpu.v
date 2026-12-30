`timescale 1ns/1ps
module tb_cpu;
    reg clk = 0;
    reg rst = 1;
    always #5 clk = ~clk;

    integer errors = 0;
    integer edges  = 0;

    wire [5:0] led4, led5, led6, led7;

    cpu #(.INIT_FILE("sim/programs/load_store.hex")) c4 (.clk(clk), .rst(rst), .halted(), .led_out(led4));
    cpu #(.INIT_FILE("sim/programs/loop_call.hex"))  c5 (.clk(clk), .rst(rst), .halted(), .led_out(led5));
    cpu #(.INIT_FILE("sim/programs/byte_half.hex"))  c6 (.clk(clk), .rst(rst), .halted(), .led_out(led6));
    cpu #(.INIT_FILE("sim/programs/led.hex"))        c7 (.clk(clk), .rst(rst), .halted(), .led_out(led7));

    localparam [3:0] HALT = 4'd13;

    task check(input [8*24-1:0] name, input [31:0] got, input [31:0] expected);
        if (got !== expected) begin
            errors = errors + 1;
            $display("ERRO %0s: obtido %h, esperado %h", name, got, expected);
        end
    endtask

    integer halt4 = 0, halt5 = 0, halt6 = 0, halt7 = 0;

    always @(negedge clk) if (!rst) begin
        edges = edges + 1;
        if (halt4 == 0 && c4.u_control.state == HALT) halt4 = edges;
        if (halt5 == 0 && c5.u_control.state == HALT) halt5 = edges;
        if (halt6 == 0 && c6.u_control.state == HALT) halt6 = edges;
        if (halt7 == 0 && c7.u_control.state == HALT) halt7 = edges;
        if (edges == 26) check("f4 pc na borda 26", c4.u_datapath.pc, 32'h10);
        if (edges == 27) check("f4 pc na borda 27", c4.u_datapath.pc, 32'h14);
    end

    `define REG(c, n) c.u_datapath.u_registers.x[n]
    `define MEM(c, n) {c.u_datapath.u_dmem.bank[3].mem[n], c.u_datapath.u_dmem.bank[2].mem[n], \
                       c.u_datapath.u_dmem.bank[1].mem[n], c.u_datapath.u_dmem.bank[0].mem[n]}

    initial begin
        repeat (2) @(posedge clk);
        @(negedge clk);
        #1 rst = 0;
        repeat (200) @(negedge clk);
        #1;

        check("f4 borda do HALT", halt4, 30);
        check("f4 x1", `REG(c4, 1), 32'd10);
        check("f4 x2", `REG(c4, 2), 32'd20);
        check("f4 x3", `REG(c4, 3), 32'd30);
        check("f4 x4", `REG(c4, 4), 32'd30);
        check("f4 mem[0]", `MEM(c4, 0), 32'd30);

        check("f5 borda do HALT", halt5, 105);
        check("f5 x10", `REG(c5, 10), 32'h0f);
        check("f5 mem[0]", `MEM(c5, 0), 32'h0f);
        check("f5 pc", c5.u_datapath.pc, 32'h10);

        check("f6 borda do HALT", halt6, 82);
        check("f6 x1", `REG(c6, 1), 32'h80ff7f01);
        check("f6 x2", `REG(c6, 2), 32'hffffff80);
        check("f6 x3", `REG(c6, 3), 32'h00000080);
        check("f6 x4", `REG(c6, 4), 32'h0000007f);
        check("f6 x5", `REG(c6, 5), 32'hffff80ff);
        check("f6 x6", `REG(c6, 6), 32'h000080ff);
        check("f6 x7", `REG(c6, 7), 32'h00007f01);
        check("f6 x8", `REG(c6, 8), 32'h00000055);
        check("f6 x9", `REG(c6, 9), 32'h00555501);
        check("f6 mem[0]", `MEM(c6, 0), 32'h00555501);

        // Escrita na RAM não mexe nos LEDs
        check("f4 led", {26'b0, led4}, 32'd0);
        check("f5 led", {26'b0, led5}, 32'd0);
        check("f6 led", {26'b0, led6}, 32'd0);

        // sw em 0x80000000 vai para os LEDs e não para a RAM; sb em 0x80000001 é ignorado
        check("f7 borda do HALT", halt7, 38);
        check("f7 led", {26'b0, led7}, 32'd30);
        check("f7 mem[0]", `MEM(c7, 0), 32'd21);
        check("f7 mem[1]", `MEM(c7, 1), 32'd21);

        if (errors != 0) begin
            $display("tb_cpu: %0d erro(s)", errors);
            $fatal(1);
        end
        $display("tb_cpu: OK (HALT nas bordas %0d, %0d, %0d e %0d)", halt4, halt5, halt6, halt7);
        $finish;
    end
endmodule
