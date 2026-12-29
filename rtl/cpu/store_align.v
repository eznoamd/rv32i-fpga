module store_align (
    input  wire [31:0] b,
    input  wire [1:0]  addr,
    input  wire [2:0]  funct3,
    output reg  [31:0] write_data,
    output reg  [3:0]  byte_en
);
    always @(*) begin
        case (funct3[1:0])
            2'd0: begin
                write_data = {4{b[7:0]}};
                byte_en    = 4'b0001 << addr;
            end
            2'd1: begin
                write_data = {2{b[15:0]}};
                byte_en    = addr[1] ? 4'b1100 : 4'b0011;
            end
            2'd2: begin
                write_data = b;
                byte_en    = 4'b1111;
            end
            default: begin
                write_data = 32'b0;
                byte_en    = 4'b0000;
            end
        endcase
    end
endmodule
