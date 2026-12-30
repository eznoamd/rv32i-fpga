module datapath #(
    parameter INIT_FILE = ""
) (
    input  wire        clk,
    input  wire        rst,
    input  wire        pc_write,
    input  wire        is_branch,
    input  wire        is_jal,
    input  wire        is_jalr,
    input  wire        ir_write,
    input  wire        a_write,
    input  wire        b_write,
    input  wire        alu_write,
    input  wire        mdr_write,
    input  wire        we_registers,
    input  wire [1:0]  writeback_src,
    input  wire [1:0]  alu_src_a,
    input  wire        alu_src_b,
    input  wire [3:0]  alu_op,
    input  wire        imem_enable,
    input  wire        dmem_enable,
    input  wire        we_dmem,
    output wire [31:0] instr,
    output reg  [5:0]  led_out
);
    reg [31:0] ir, a, b, alu_out, mdr;

    wire [31:0] imem_data, dmem_data;
    wire [31:0] rs1_data, rs2_data;
    wire [31:0] alu_result;

    always @(posedge clk) begin
        if (rst) begin
            ir      <= 32'b0;
            a       <= 32'b0;
            b       <= 32'b0;
            alu_out <= 32'b0;
            mdr     <= 32'b0;
        end else begin
            if (ir_write)  ir      <= imem_data;
            if (a_write)   a       <= rs1_data;
            if (b_write)   b       <= rs2_data;
            if (alu_write) alu_out <= alu_result;
            if (mdr_write) mdr     <= dmem_data;
        end
    end

    assign instr = ir;
    wire [2:0] funct3 = ir[14:12];

    wire [31:0] pc, imm;
    wire        branch_condition;
    wire        branch_taken = is_branch & branch_condition;

    wire is_io = alu_out[31];

    pc_circ u_pc (
        .clk(clk), .rst(rst),
        .pc_write(pc_write),
        .branch_taken(branch_taken), .is_jal(is_jal), .is_jalr(is_jalr),
        .imm(imm), .rs1(a),
        .pc(pc)
    );

    branch_cmp u_branch_cmp (
        .a(a), .b(b), .funct3(funct3),
        .branch_condition(branch_condition)
    );

    instruction_memory #(.INIT_FILE(INIT_FILE)) u_imem (
        .clk(clk), .enable(imem_enable),
        .addr(pc[11:2]), .data(imem_data)
    );

    immediate_generator u_imm_gen (.instr(ir), .imm(imm));

    wire [31:0] load_data;
    wire [31:0] pc_plus4 = pc + 32'd4;
    reg  [31:0] rd_data;

    always @(*) begin
        case (writeback_src)
            2'd0:    rd_data = alu_out;
            2'd1:    rd_data = load_data;
            2'd2:    rd_data = pc_plus4;
            default: rd_data = 32'b0;
        endcase
    end

    register_file u_registers (
        .clk(clk), .rst(rst),
        .write_enable(we_registers),
        .rd_addr(ir[11:7]), .rd_data(rd_data),
        .rs1_addr(ir[19:15]), .rs2_addr(ir[24:20]),
        .rs1_data(rs1_data), .rs2_data(rs2_data)
    );

    reg  [31:0] alu_a;
    wire [31:0] alu_b = alu_src_b ? imm : b;

    always @(*) begin
        case (alu_src_a)
            2'd0:    alu_a = a;
            2'd1:    alu_a = pc;
            default: alu_a = 32'b0;
        endcase
    end

    alu u_alu (.a(alu_a), .b(alu_b), .alu_op(alu_op), .result(alu_result));

    wire [31:0] write_data;
    wire [3:0]  byte_en;

    store_align u_store_align (
        .b(b), .addr(alu_out[1:0]), .funct3(funct3),
        .write_data(write_data), .byte_en(byte_en)
    );

    data_memory u_dmem (
        .clk(clk), .enable(dmem_enable & ~is_io), .write_enable(we_dmem),
        .byte_en(byte_en), .addr(alu_out[11:2]),
        .write_data(write_data), .read_data(dmem_data)
    );

    always @(posedge clk) begin
        if (rst)
            led_out <= 6'b0;
        else if (we_dmem & is_io & byte_en[0])
            led_out <= write_data[5:0];
    end

    load_align u_load_align (
        .mdr(mdr), .addr(alu_out[1:0]), .funct3(funct3),
        .load_data(load_data)
    );
endmodule
