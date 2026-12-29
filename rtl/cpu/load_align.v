module load_align (
    input  wire [31:0] mdr,
    input  wire [1:0]  addr,
    input  wire [2:0]  funct3,
    output reg  [31:0] load_data
);
    reg  [7:0]  byte_data;
    wire [15:0] half_data = addr[1] ? mdr[31:16] : mdr[15:0];

    always @(*) begin
        case (addr)
            2'd0:    byte_data = mdr[7:0];
            2'd1:    byte_data = mdr[15:8];
            2'd2:    byte_data = mdr[23:16];
            default: byte_data = mdr[31:24];
        endcase
    end

    always @(*) begin
        case (funct3)
            3'b000:  load_data = {{24{byte_data[7]}}, byte_data};
            3'b001:  load_data = {{16{half_data[15]}}, half_data};
            3'b010:  load_data = mdr;
            3'b100:  load_data = {24'b0, byte_data};
            3'b101:  load_data = {16'b0, half_data};
            default: load_data = 32'b0;
        endcase
    end
endmodule
