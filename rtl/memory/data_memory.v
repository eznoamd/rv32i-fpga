module data_memory (
    input  wire        clk,
    input  wire        enable,
    input  wire        write_enable,
    input  wire [3:0]  byte_en,
    input  wire [9:0]  addr,
    input  wire [31:0] write_data,
    output wire [31:0] read_data
);
    genvar k;
    generate
        for (k = 0; k < 4; k = k + 1) begin : bank
            reg [7:0] mem [0:1023];
            reg [7:0] q;
            integer i;

            initial begin
                for (i = 0; i < 1024; i = i + 1)
                    mem[i] = 8'b0;
            end

            always @(posedge clk) begin
                if (enable) begin
                    if (write_enable & byte_en[k])
                        mem[addr] <= write_data[8*k +: 8];
                    else
                        q <= mem[addr];
                end
            end

            assign read_data[8*k +: 8] = q;
        end
    endgenerate
endmodule
