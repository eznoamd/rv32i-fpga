module pc_circ (
    input  wire        clk,
    input  wire        rst,
    input  wire        pc_write,
    input  wire        branch_taken,
    input  wire        is_jal,
    input  wire        is_jalr,
    input  wire [31:0] imm,
    input  wire [31:0] rs1,
    output reg  [31:0] pc
);
    wire [31:0] offset      = (branch_taken | is_jal) ? imm : 32'd4;
    wire [31:0] pc_relative = pc + offset;
    wire [31:0] jalr_target = (rs1 + imm) & 32'hffff_fffe;

    always @(posedge clk) begin
        if (rst)
            pc <= 32'b0;
        else if (pc_write)
            pc <= is_jalr ? jalr_target : pc_relative;
    end
endmodule
