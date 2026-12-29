module register_file (
    input  wire        clk,
    input  wire        rst,
    input  wire        write_enable,
    input  wire [4:0]  rd_addr,
    input  wire [31:0] rd_data,
    input  wire [4:0]  rs1_addr,
    input  wire [4:0]  rs2_addr,
    output wire [31:0] rs1_data,
    output wire [31:0] rs2_data
);
    reg [31:0] x [1:31];
    integer i;

    always @(posedge clk) begin
        if (rst) begin
            for (i = 1; i < 32; i = i + 1)
                x[i] <= 32'b0;
        end else if (write_enable && rd_addr != 5'd0) begin
            x[rd_addr] <= rd_data;
        end
    end

    assign rs1_data = (rs1_addr == 5'd0) ? 32'b0 : x[rs1_addr];
    assign rs2_data = (rs2_addr == 5'd0) ? 32'b0 : x[rs2_addr];
endmodule
