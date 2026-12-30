module control_unit (
    input  wire        clk,
    input  wire        rst,
    input  wire [31:0] instr,
    output reg         pc_write,
    output reg         is_branch,
    output reg         is_jal,
    output reg         is_jalr,
    output reg         ir_write,
    output reg         a_write,
    output reg         b_write,
    output reg         alu_write,
    output reg         mdr_write,
    output reg         we_registers,
    output reg  [1:0]  writeback_src,
    output reg  [1:0]  alu_src_a,
    output reg         alu_src_b,
    output reg  [3:0]  alu_op,
    output reg         imem_enable,
    output reg         dmem_enable,
    output reg         we_dmem,
    output wire        halted
);
    localparam [3:0]
        FETCH_REQUEST  = 4'd0,
        FETCH_CAPTURE  = 4'd1,
        DECODE         = 4'd2,
        EXECUTE_R      = 4'd3,
        EXECUTE_I      = 4'd4,
        EXECUTE_U      = 4'd5,
        EXECUTE_ADDR   = 4'd6,
        MEM_REQUEST    = 4'd7,
        MEM_CAPTURE    = 4'd8,
        MEM_WRITE      = 4'd9,
        WRITE_BACK     = 4'd10,
        EXECUTE_BRANCH = 4'd11,
        EXECUTE_JUMP   = 4'd12,
        HALT           = 4'd13;

    localparam [6:0]
        OP_LOAD   = 7'b0000011,
        OP_FENCE  = 7'b0001111,
        OP_IMM    = 7'b0010011,
        OP_AUIPC  = 7'b0010111,
        OP_STORE  = 7'b0100011,
        OP_REG    = 7'b0110011,
        OP_LUI    = 7'b0110111,
        OP_BRANCH = 7'b1100011,
        OP_JALR   = 7'b1100111,
        OP_JAL    = 7'b1101111;

    wire [6:0] opcode = instr[6:0];
    wire [2:0] funct3 = instr[14:12];

    reg [3:0] state;
    reg [3:0] next_state;

    assign halted = (state == HALT);

    always @(posedge clk) begin
        if (rst)
            state <= FETCH_REQUEST;
        else
            state <= next_state;
    end

    always @(*) begin
        case (state)
            FETCH_REQUEST: next_state = FETCH_CAPTURE;
            FETCH_CAPTURE: next_state = DECODE;
            DECODE:
                case (opcode)
                    OP_REG:            next_state = EXECUTE_R;
                    OP_IMM:            next_state = EXECUTE_I;
                    OP_LUI, OP_AUIPC:  next_state = EXECUTE_U;
                    OP_LOAD, OP_STORE: next_state = EXECUTE_ADDR;
                    OP_BRANCH:         next_state = EXECUTE_BRANCH;
                    OP_JAL, OP_JALR:   next_state = EXECUTE_JUMP;
                    OP_FENCE:          next_state = WRITE_BACK;
                    default:           next_state = HALT;
                endcase
            EXECUTE_R,
            EXECUTE_I,
            EXECUTE_U:     next_state = WRITE_BACK;
            EXECUTE_ADDR:  next_state = (opcode == OP_STORE) ? MEM_WRITE : MEM_REQUEST;
            MEM_REQUEST:   next_state = MEM_CAPTURE;
            MEM_CAPTURE:   next_state = WRITE_BACK;
            MEM_WRITE,
            WRITE_BACK,
            EXECUTE_BRANCH,
            EXECUTE_JUMP:  next_state = FETCH_REQUEST;
            default:       next_state = HALT;
        endcase
    end

    always @(*) begin
        pc_write      = 1'b0;
        is_branch     = 1'b0;
        is_jal        = 1'b0;
        is_jalr       = 1'b0;
        ir_write      = 1'b0;
        a_write       = 1'b0;
        b_write       = 1'b0;
        alu_write     = 1'b0;
        mdr_write     = 1'b0;
        we_registers  = 1'b0;
        writeback_src = 2'd0;
        alu_src_a     = 2'd0;
        alu_src_b     = 1'b1;
        alu_op        = 4'b0000;
        imem_enable       = 1'b0;
        dmem_enable   = 1'b0;
        we_dmem       = 1'b0;

        case (state)
            FETCH_REQUEST: imem_enable  = 1'b1;
            FETCH_CAPTURE: ir_write = 1'b1;
            DECODE: begin
                a_write = 1'b1;
                b_write = 1'b1;
            end
            EXECUTE_R: begin
                alu_write = 1'b1;
                alu_src_b = 1'b0;
                alu_op    = {instr[30], funct3};
            end
            EXECUTE_I: begin
                alu_write = 1'b1;
                alu_op    = {instr[30] & (funct3 == 3'b101), funct3};
            end
            EXECUTE_U: begin
                alu_write = 1'b1;
                alu_src_a = (opcode == OP_LUI) ? 2'd2 : 2'd1;
            end
            EXECUTE_ADDR: alu_write   = 1'b1;
            MEM_REQUEST:  dmem_enable = 1'b1;
            MEM_CAPTURE:  mdr_write   = 1'b1;
            MEM_WRITE: begin
                dmem_enable = 1'b1;
                we_dmem     = 1'b1;
                pc_write    = 1'b1;
            end
            WRITE_BACK: begin
                we_registers  = (opcode != OP_FENCE);
                writeback_src = (opcode == OP_LOAD) ? 2'd1 : 2'd0;
                pc_write      = 1'b1;
            end
            EXECUTE_BRANCH: begin
                is_branch = 1'b1;
                pc_write  = 1'b1;
            end
            EXECUTE_JUMP: begin
                we_registers  = 1'b1;
                writeback_src = 2'd2;
                is_jal        = (opcode == OP_JAL);
                is_jalr       = (opcode == OP_JALR);
                pc_write      = 1'b1;
            end
            default: ;
        endcase
    end
endmodule
