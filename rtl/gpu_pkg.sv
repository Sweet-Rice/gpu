package gpu_pkg;
	import rv_pkg::*;

	typedef enum logic [2:0] {
		U_ALU, U_MUL, U_LOAD,U_STORE, U_BRANCH, U_TID, U_EXIT
		} unit_t;



	typedef struct packed {
		int sms;
		int warps;
		int threads;
		int regs;
		int mem_mb;
	} cfg_t;

	localparam cfg_t ARTY = '{sms: 2, warps: 32, threads: 16, regs: 32, mem_mb:256};
	
	//ifdef target goes here when multi target happens
	localparam cfg_t CFG = ARTY;


	localparam int SMS = CFG.sms;
	localparam int THREADS = CFG.threads; //threads per warp
	localparam int LANES = THREADS; //alus working together at once per sm
	localparam int WARPS = CFG.warps; // warps each SM keeps loaded
	localparam int REGS = CFG.regs; // registers per thread, x0 - c31. exists as a pool of registers across entire sm tho
	localparam int XLEN = 32; //bits per register
	localparam int BYTE_AW = $clog2(XLEN/8); //bits that pick a byte in a word
	localparam int MEM_W = $clog2(CFG.mem_mb) + $clog2(1024*1024) - BYTE_AW; //word address of global memory. 1024 = b/kb 1024 =kb/mb

	localparam int RF_AW = $clog2(WARPS) + $clog2(REGS);
	localparam int BANKS = 2; //banked memory. even and odd registers live on different planes to get good throughput without having to copy memory
	localparam int BANK_AW = RF_AW - $clog2(BANKS); 

	typedef struct packed {
		logic [4:0] rd, rs1, rs2;
		logic uses_rs1, uses_rs2;
		logic rd_we;
		logic [3:0] alu_op;
		logic use_imm;
		logic [XLEN-1:0] imm;
		unit_t unit;
	} ctrl_t;

	typedef struct packed {
		logic [63:0] reserved;
	} hints_t; // scheduler hints for when they are implemented. 

	typedef struct packed {
	logic [26:0] reserved;
	logic guard_en;
	logic guard_neg;
	logic [2:0] guard_pred;
	} ext_t;

	typedef struct packed {
		hints_t hints;
		ext_t ext;
		rv_t rv;
	} instr_t; 

	typedef struct packed {
		logic is_store;
		logic [$clog2(WARPS)-1:0] warp; //warp address/id
		logic [LANES-1:0] mask; //one hot list of active lanes
		logic [LANES-1:0] [MEM_W-1:0] addr; //addresses per lane
		logic [LANES-1:0] [XLEN-1:0] wdata; //words to be stored/saved
	}mem_req_t;


endpackage
