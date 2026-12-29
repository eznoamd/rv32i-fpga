module branch_cmp (
    input  wire [31:0] a,
    input  wire [31:0] b,
    input  wire [2:0]  funct3,
    output wire        branch_condition
);
    reg base;

    always @(*) begin
        case (funct3[2:1])
            2'd0:    base = (a == b);
            2'd2:    base = ($signed(a) < $signed(b));
            2'd3:    base = (a < b);
            default: base = 1'b0;
        endcase
    end

    assign branch_condition = base ^ funct3[0];
endmodule
