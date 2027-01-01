module rf_bank import gpu_pkg::*; #(
	parameter int AW = BANK_AW,
	parameter int W = XLEN
)(
	input logic clk,
	input logic we,
	input logic [AW-1:0] waddr,
	input logic [W-1:0] wdata,
	input logic re,
	input logic [AW-1:0] raddr,
	output logic [W-1:0] rdata
	);

	(* ram_style = "block" *) logic [W-1:0] mem [0:2**AW-1];

	always_ff @(posedge clk) begin
		if (we) mem[waddr] <= wdata;
		if (re) rdata <= mem[raddr];
	end 
endmodule


module regfile import gpu_pkg::*; (
	input logic clk, rst,
	input logic rd_valid,
	input logic [$clog2(WARPS)-1:0] rd_warp,
	input logic [$clog2(REGS)-1:0] rs1, rs2,
	input logic uses_rs2,
	output logic stall,
	
	output logic op_valid, //both ops are ready to be used
	output logic [LANES-1:0][XLEN-1:0] op_a, op_b,

	input logic wr_en,
	input logic [$clog2(WARPS)-1:0] wr_warp,
	input logic [$clog2(REGS)-1:0] wr_reg,
	input logic [LANES-1:0] wr_mask,
	input logic [LANES-1:0][XLEN-1:0] wr_data
	);

	//this was weird. the idea is that at any given time, a scheduler will
	//never try and read twice or write once from different addresses
	//across lanes. each lane wants to write to exactly the same address.
	//so we have a re and we to determine which bank to read/write from
	//and it goes to completely unique memory locations because each lane
	//has its own unique set of the same addresses
	logic [BANKS-1:0] bank_re, bank_we;
	logic [BANKS-1:0][BANK_AW-1:0] bank_raddr;
	logic [BANK_AW-1:0] bank_waddr;

	logic [LANES-1:0][BANKS-1:0][XLEN-1:0] bank_q;

	
	
	//clash check!
	logic second, was_second, rs1_bank, rs2_bank;
	assign stall = ~second & rd_valid & uses_rs2 & (rs1[0]==rs2[0]);
	always_ff @(posedge clk) begin
		if (rst) begin
			second <= 1'b0;
			op_valid <= 1'b0;
		end
		else begin 
			second <=stall;
			op_valid <= rd_valid & ~stall;
		end
		was_second <= second;
		rs1_bank <= rs1[0];
		rs2_bank <= rs2[0];
	end
	localparam int REG_AW = $clog2(REGS);
	localparam int BANK_SW = $clog2(BANKS);
	logic [BANK_AW-1:0] rs1_row, rs2_row, wr_row;

	assign rs1_row = {rd_warp, rs1[REG_AW-1:BANK_SW]};
	assign rs2_row = {rd_warp, rs2[REG_AW-1:BANK_SW]};
	assign wr_row = {wr_warp, wr_reg[REG_AW-1:BANK_SW]};

	always_comb begin
		bank_re[0] = rd_valid & (rs1[0]==1'b0|(uses_rs2 & rs2[0]==1'b0));
		bank_re[1] = rd_valid & (rs1[0]==1'b1|(uses_rs2 & rs2[0]==1'b1));
		bank_raddr[0] = (rs1[0] == 1'b0 & ~second) ? rs1_row : rs2_row;
		bank_raddr[1] = (rs1[0] == 1'b1 & ~second) ? rs1_row : rs2_row;

		bank_we[0] = wr_en & (wr_reg[0]==1'b0);
		bank_we[1] = wr_en & (wr_reg[0]==1'b1);
		bank_waddr = wr_row;
	end
	
	//TODO drive bank_we bank_waddr
	//
	//
	

	//generator loop that just ties wires from bank related wires of the
	//main regfile to the banks and creates a bank, then makes a bank for
	//each lane. i know this doesnt really say much, but theres not really
	//a way to explain this in a way that doesnt blow up the line count
	for (genvar lanes = 0; lanes < LANES; lanes++) begin : gen_lane
		for (genvar banks = 0; banks < BANKS; banks++) begin : gen_banks
			rf_bank u_bank (
				.clk(clk), .we(bank_we[banks] & wr_mask [lanes]), 
				.waddr (bank_waddr), .wdata (wr_data[lanes]), 
				.re (bank_re[banks]), .raddr(bank_raddr[banks]),
				.rdata(bank_q[lanes][banks])
			);
		end
		logic [XLEN-1:0] held;
		always_ff @(posedge clk) begin
			held <= bank_q[lanes][rs1[0]];
		end

		assign op_a[lanes] = was_second ? held : bank_q[lanes][rs1_bank];
		assign op_b[lanes] = bank_q[lanes][rs2_bank];
		
	end
endmodule
			
