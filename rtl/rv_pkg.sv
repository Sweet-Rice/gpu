package rv_pkg;

	localparam logic [6:0] OP_REG = 7'b0110011;
	localparam logic [6:0] OP_IMM = 7'b0010011;
	localparam logic [6:0] OP_LOAD = 7'b0000011;
	localparam logic [6:0] OP_STORE = 7'b0100011;
	localparam logic [6:0] OP_BRANCH = 7'b1100011;
	localparam logic [6:0] OP_LUI = 7'b0110111;
	localparam logic [6:0] OP_SYSTEM = 7'b1110011;
	localparam logic [6:0] OP_JAL = 7'b1101111;
	localparam logic [6:0] OP_JALR = 7'b1100111;
	localparam logic [6:0] OP_AUIPC = 7'b0010111;
	localparam logic [6:0] OP_FENCE = 7'b0001111;

	typedef struct packed {
		logic imm_20;
		logic [9:0] imm_10_1;
		logic imm_11;
		logic [7:0] imm_19_12;
		logic [4:0] rd;
		logic [6:0] opcode;
	} type_j_t; //jal

	typedef struct packed {
                logic [6:0] funct7;
                logic [4:0] rs2, rs1;
                logic [2:0] funct3;
                logic [4:0] rd;
                logic [6:0] opcode;
        } type_r_t; //add sub and mul

        typedef struct packed {
                logic [11:0] imm;
                logic [4:0] rs1;
                logic [2:0] funct3;
                logic [4:0] rd;
                logic [6:0] opcode;
        } type_i_t; // addi, lw, csrr

        typedef struct packed {
                logic [6:0] imm_11_5;
                logic [4:0] rs2, rs1;
                logic [2:0] funct3;
                logic [4:0] imm_4_0;
                logic [6:0] opcode;
                } type_s_t; //sw

        typedef struct packed {
                logic imm_12;
                logic [5:0] imm_10_5;
                logic [4:0] rs2, rs1;
                logic [2:0] funct3;
                logic [3:0] imm_4_1;
                logic imm_11;
                logic [6:0] opcode;
        } type_b_t; //bne

        typedef struct packed {
                logic [19:0] imm_31_12;
                logic [4:0] rd;
                logic [6:0] opcode;
        }type_u_t; //lui

        typedef union packed {
                logic [31:0] raw;
                type_r_t r;
                type_i_t i;
                type_s_t s;
                type_b_t b;
                type_u_t u;
		type_j_t j;
        } rv_t;
	
	function automatic logic [31:0] rv_imm(rv_t x);
		case (x.raw[6:0])
			OP_STORE: return {{20{x.s.imm_11_5[6]}},x.s.imm_11_5, x.s.imm_4_0};
			OP_BRANCH: return {{20{x.b.imm_12}}, x.b.imm_11, x.b.imm_10_5, x.b.imm_4_1,1'b0};
			OP_LUI, OP_AUIPC: return {x.u.imm_31_12, 12'b0};
			OP_JAL: return {{12{x.j.imm_20}}, x.j.imm_19_12, x.j.imm_11, x.j.imm_10_1, 1'b0};
			default: return {{20{x.i.imm[11]}}, x.i.imm}; 
		endcase
	endfunction
endpackage
