module instruction_memory #(
    parameter INIT_FILE = ""
) (
    input  wire        clk,
    input  wire        enable,
    input  wire [9:0]  addr,
    output reg  [31:0] data
);
    reg [31:0] mem [0:1023];

    initial begin
        if (INIT_FILE != "")
            $readmemh(INIT_FILE, mem);
    end

    always @(posedge clk) begin
        if (enable)
            data <= mem[addr];
    end
endmodule
