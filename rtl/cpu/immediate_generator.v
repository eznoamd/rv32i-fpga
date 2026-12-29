module immediate_generator (
    input  wire [31:0] instr,
    output reg  [31:0] imm
);
    wire is_s = ~instr[6] &  instr[5] & ~instr[4];
    wire is_b =  instr[6] & ~instr[4] & ~instr[2];
    wire is_u =  instr[4] &  instr[2];
    wire is_j =  instr[6] &  instr[3];

    always @(*) begin
        if (is_s)
            imm = {{20{instr[31]}}, instr[31:25], instr[11:7]};
        else if (is_b)
            imm = {{19{instr[31]}}, instr[31], instr[7], instr[30:25], instr[11:8], 1'b0};
        else if (is_u)
            imm = {instr[31:12], 12'b0};
        else if (is_j)
            imm = {{11{instr[31]}}, instr[31], instr[19:12], instr[20], instr[30:21], 1'b0};
        else
            imm = {{20{instr[31]}}, instr[31:20]};
    end
endmodule
