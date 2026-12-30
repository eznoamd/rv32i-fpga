module cpu #(
    parameter INIT_FILE = ""
) (
    input  wire        clk,
    input  wire        rst,
    output wire        halted,
    output wire [31:0] debug_out
);
    wire [31:0] instr;
    wire        pc_write, is_branch, is_jal, is_jalr;
    wire        ir_write, a_write, b_write, alu_write, mdr_write;
    wire        we_registers, alu_src_b;
    wire [1:0]  writeback_src, alu_src_a;
    wire [3:0]  alu_op;
    wire        imem_enable, dmem_enable, we_dmem;

    control_unit u_control (
        .clk(clk), .rst(rst), .instr(instr),
        .pc_write(pc_write), .is_branch(is_branch),
        .is_jal(is_jal), .is_jalr(is_jalr),
        .ir_write(ir_write), .a_write(a_write), .b_write(b_write),
        .alu_write(alu_write), .mdr_write(mdr_write),
        .we_registers(we_registers), .writeback_src(writeback_src),
        .alu_src_a(alu_src_a), .alu_src_b(alu_src_b), .alu_op(alu_op),
        .imem_enable(imem_enable), .dmem_enable(dmem_enable), .we_dmem(we_dmem),
        .halted(halted)
    );

    datapath #(.INIT_FILE(INIT_FILE)) u_datapath (
        .clk(clk), .rst(rst), .instr(instr),
        .pc_write(pc_write), .is_branch(is_branch),
        .is_jal(is_jal), .is_jalr(is_jalr),
        .ir_write(ir_write), .a_write(a_write), .b_write(b_write),
        .alu_write(alu_write), .mdr_write(mdr_write),
        .we_registers(we_registers), .writeback_src(writeback_src),
        .alu_src_a(alu_src_a), .alu_src_b(alu_src_b), .alu_op(alu_op),
        .imem_enable(imem_enable), .dmem_enable(dmem_enable), .we_dmem(we_dmem),
        .debug_out(debug_out)
    );
endmodule
