module top #(
    parameter INIT_FILE = "sim/programs/load_store.hex"
) (
    input  wire       clk,
    input  wire       btn1,
    output wire [5:0] led
);
    reg [1:0] btn_sync;
    reg [3:0] reset_count;
    wire      rst = ~&reset_count;

    initial begin
        btn_sync    = 2'b00;
        reset_count = 4'd0;
    end

    always @(posedge clk) begin
        btn_sync <= {btn_sync[0], btn1};
        if (btn_sync[1])
            reset_count <= 4'd0;
        else if (rst)
            reset_count <= reset_count + 4'd1;
    end

    wire        halted;
    wire [31:0] debug_out;

    cpu #(.INIT_FILE(INIT_FILE)) u_cpu (
        .clk(clk), .rst(rst),
        .halted(halted), .debug_out(debug_out)
    );

    assign led = halted ? ~debug_out[5:0] : 6'b111111;
endmodule
