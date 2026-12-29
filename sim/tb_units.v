`timescale 1ns/1ps
module tb_units;
    reg clk = 0;
    always #5 clk = ~clk;

    integer errors = 0;
    integer i;

    task check(input [8*24-1:0] name, input [31:0] got, input [31:0] expected);
        if (got !== expected) begin
            errors = errors + 1;
            $display("ERRO %0s: obtido %h, esperado %h", name, got, expected);
        end
    endtask

    task tick;
        begin
            @(posedge clk);
            @(negedge clk);
        end
    endtask

    reg  [31:0] a = 0, b = 0;
    reg  [3:0]  op = 0;
    wire [31:0] result;
    alu u_alu (.a(a), .b(b), .alu_op(op), .result(result));

    reg  [2:0] bf3 = 0;
    wire       cond;
    branch_cmp u_cmp (.a(a), .b(b), .funct3(bf3), .branch_condition(cond));

    task check_alu(input [8*24-1:0] name, input [3:0] o, input [31:0] expected);
        begin
            op = o; #1;
            check(name, result, expected);
        end
    endtask

    task check_branch(input [8*24-1:0] name, input [2:0] f, input expected);
        begin
            bf3 = f; #1;
            check(name, {31'b0, cond}, {31'b0, expected});
        end
    endtask

    reg  [31:0] instr = 0;
    wire [31:0] imm;
    immediate_generator u_imm (.instr(instr), .imm(imm));

    task check_imm(input [8*24-1:0] name, input [31:0] ins, input [31:0] expected);
        begin
            instr = ins; #1;
            check(name, imm, expected);
        end
    endtask

    reg         rst = 0, rwe = 0;
    reg  [4:0]  rd = 0, rs1 = 0, rs2 = 0;
    reg  [31:0] rdata = 0;
    wire [31:0] r1, r2;
    register_file u_rf (.clk(clk), .rst(rst), .write_enable(rwe), .rd_addr(rd), .rd_data(rdata),
                        .rs1_addr(rs1), .rs2_addr(rs2), .rs1_data(r1), .rs2_data(r2));

    reg         pcw = 0, bt = 0, jal = 0, jalr = 0;
    reg  [31:0] pimm = 0, prs1 = 0;
    wire [31:0] pc;
    pc_circ u_pc (.clk(clk), .rst(rst), .pc_write(pcw), .branch_taken(bt), .is_jal(jal),
                  .is_jalr(jalr), .imm(pimm), .rs1(prs1), .pc(pc));

    reg         ien = 0, den = 0, dwe = 0;
    reg  [9:0]  iaddr = 0;
    reg  [11:0] daddr = 0;
    reg  [2:0]  f3 = 0;
    reg  [31:0] sdata = 0;
    wire [31:0] idata, wdata, ddata, ldata;
    wire [3:0]  be;
    instruction_memory #(.INIT_FILE("sim/programs/load_store.hex"))
        u_imem (.clk(clk), .enable(ien), .addr(iaddr), .data(idata));
    store_align u_sa (.b(sdata), .addr(daddr[1:0]), .funct3(f3), .write_data(wdata), .byte_en(be));
    data_memory u_dmem (.clk(clk), .enable(den), .write_enable(dwe), .byte_en(be),
                        .addr(daddr[11:2]), .write_data(wdata), .read_data(ddata));
    load_align u_la (.mdr(ddata), .addr(daddr[1:0]), .funct3(f3), .load_data(ldata));

    task store(input [2:0] f, input [11:0] ad, input [31:0] d);
        begin
            f3 = f; daddr = ad; sdata = d; den = 1; dwe = 1;
            tick;
            den = 0; dwe = 0;
        end
    endtask

    task check_load(input [8*24-1:0] name, input [2:0] f, input [11:0] ad, input [31:0] expected);
        begin
            f3 = f; daddr = ad; den = 1;
            tick;
            den = 0;
            check(name, ldata, expected);
        end
    endtask

    initial begin
        a = 32'hffff_fff0; b = 32'd4;
        check_alu("add",  4'b0000, 32'hffff_fff4);
        check_alu("sub",  4'b1000, 32'hffff_ffec);
        check_alu("sll",  4'b0001, 32'hffff_ff00);
        check_alu("slt",  4'b0010, 32'd1);
        check_alu("sltu", 4'b0011, 32'd0);
        check_alu("xor",  4'b0100, 32'hffff_fff4);
        check_alu("srl",  4'b0101, 32'h0fff_ffff);
        check_alu("sra",  4'b1101, 32'hffff_ffff);
        check_alu("or",   4'b0110, 32'hffff_fff4);
        check_alu("and",  4'b0111, 32'd0);
        b = 32'h0000_0024;
        check_alu("sll mascarado", 4'b0001, 32'hffff_ff00);
        check_alu("srl mascarado", 4'b0101, 32'h0fff_ffff);
        check_alu("sra mascarado", 4'b1101, 32'hffff_ffff);

        check_branch("beq",  3'b000, 0);
        check_branch("bne",  3'b001, 1);
        check_branch("blt",  3'b100, 1);
        check_branch("bge",  3'b101, 0);
        check_branch("bltu", 3'b110, 0);
        check_branch("bgeu", 3'b111, 1);
        b = a;
        check_branch("beq igual",  3'b000, 1);
        check_branch("bne igual",  3'b001, 0);
        check_branch("blt igual",  3'b100, 0);
        check_branch("bge igual",  3'b101, 1);
        check_branch("bltu igual", 3'b110, 0);
        check_branch("bgeu igual", 3'b111, 1);

        check_imm("I addi -1",      32'hfff50513, 32'hffff_ffff);
        check_imm("I load 3",       32'h00300103, 32'd3);
        check_imm("I jalr -4",      32'hffc08067, 32'hffff_fffc);
        check_imm("S sw -4",        32'hfe102e23, 32'hffff_fffc);
        check_imm("S sb 1",         32'h008000a3, 32'd1);
        check_imm("B bne -8",       32'hfe051ce3, 32'hffff_fff8);
        check_imm("U lui",          32'h80ff80b7, 32'h80ff_8000);
        check_imm("U auipc",        32'h80ff8097, 32'h80ff_8000);
        check_imm("J jal 16",       32'h010000ef, 32'd16);
        check_imm("J jal -4",       32'hffdff06f, 32'hffff_fffc);

        @(negedge clk);
        rst = 1; tick; rst = 0;
        check("pc no reset", pc, 32'd0);

        rwe = 1;
        for (i = 0; i < 32; i = i + 1) begin
            rd = i[4:0]; rdata = 32'hcafe_0000 + i;
            tick;
        end
        rwe = 0; rd = 5'd5; rdata = 32'hdead_beef;
        tick;
        for (i = 0; i < 32; i = i + 1) begin
            rs1 = i[4:0]; rs2 = 5'd31 - i[4:0]; #1;
            check("banco rs1", r1, (i == 0)  ? 32'd0 : 32'hcafe_0000 + i);
            check("banco rs2", r2, (i == 31) ? 32'd0 : 32'hcafe_0000 + 31 - i);
        end
        @(negedge clk);

        pimm = 32'h40; prs1 = 32'h101;
        tick;                          check("pc parado",  pc, 32'h0);
        pcw = 1;            tick;      check("pc + 4",     pc, 32'h4);
        bt = 1;             tick;      check("pc branch",  pc, 32'h44);
        bt = 0; jal = 1; pimm = -32'd8;
        tick;                          check("pc jal",     pc, 32'h3c);
        jal = 0; jalr = 1; pimm = 32'h10;
        tick;                          check("pc jalr",    pc, 32'h110);
        rst = 1;            tick;      check("rst vence",  pc, 32'h0);
        rst = 0; pcw = 0; jalr = 0;

        ien = 1; iaddr = 0; tick;      check("imem 0",       idata, 32'h00a00093);
        iaddr = 1; #1;                 check("imem latencia", idata, 32'h00a00093);
        tick;                          check("imem 1",       idata, 32'h01400113);
        ien = 0; iaddr = 2; tick;      check("imem enable",  idata, 32'h01400113);

        store(3'b010, 12'h010, 32'h80ff_7f01);
        store(3'b010, 12'h014, 32'h1234_5678);
        check_load("lw 0x10", 3'b010, 12'h010, 32'h80ff_7f01);
        daddr = 12'h014; den = 1; #1;  check("dmem latencia", ddata, 32'h80ff_7f01);
        tick; den = 0;                 check("dmem lw 0x14",  ddata, 32'h1234_5678);

        check_load("lb 0",  3'b000, 12'h010, 32'h0000_0001);
        check_load("lb 1",  3'b000, 12'h011, 32'h0000_007f);
        check_load("lb 2",  3'b000, 12'h012, 32'hffff_ffff);
        check_load("lb 3",  3'b000, 12'h013, 32'hffff_ff80);
        check_load("lbu 0", 3'b100, 12'h010, 32'h0000_0001);
        check_load("lbu 1", 3'b100, 12'h011, 32'h0000_007f);
        check_load("lbu 2", 3'b100, 12'h012, 32'h0000_00ff);
        check_load("lbu 3", 3'b100, 12'h013, 32'h0000_0080);
        check_load("lh 0",  3'b001, 12'h010, 32'h0000_7f01);
        check_load("lh 2",  3'b001, 12'h012, 32'hffff_80ff);
        check_load("lhu 0", 3'b101, 12'h010, 32'h0000_7f01);
        check_load("lhu 2", 3'b101, 12'h012, 32'h0000_80ff);

        store(3'b000, 12'h010, 32'hffff_ffaa); check_load("sb 0", 3'b010, 12'h010, 32'h80ff_7faa);
        store(3'b000, 12'h011, 32'hffff_ffbb); check_load("sb 1", 3'b010, 12'h010, 32'h80ff_bbaa);
        store(3'b000, 12'h012, 32'hffff_ffcc); check_load("sb 2", 3'b010, 12'h010, 32'h80cc_bbaa);
        store(3'b000, 12'h013, 32'hffff_ffdd); check_load("sb 3", 3'b010, 12'h010, 32'hddcc_bbaa);
        store(3'b001, 12'h010, 32'hffff_1122); check_load("sh 0", 3'b010, 12'h010, 32'hddcc_1122);
        store(3'b001, 12'h012, 32'hffff_3344); check_load("sh 2", 3'b010, 12'h010, 32'h3344_1122);
        check_load("vizinha intacta", 3'b010, 12'h014, 32'h1234_5678);

        if (errors != 0) begin
            $display("tb_units: %0d erro(s)", errors);
            $fatal(1);
        end
        $display("tb_units: OK");
        $finish;
    end
endmodule
