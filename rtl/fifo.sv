	
module fifo import gpu_pkg::*; #(parameter int W = 4, parameter type T = mem_req_t)(

	input logic clk,
	input logic rst,
	input logic write_en,
	input logic read_en,
	input T d_in,
	output logic full, empty,
	output T d_out
);


	(* ram_style = "distributed" *) T mem [0:W-1];
	localparam int fifo_w = $clog2(W)-1;

	logic [fifo_w:0] w_ptr, r_ptr;
	logic [$clog2(W):0] count;
	assign full = (count == W);
	assign empty = (count == 0);
	assign d_out = mem[r_ptr);

	logic do_read, do_write;
	assign do_read = read_en & ~empty;
	assign do_write = write_en & (~full | do_read);
	
	always_ff @(posedge clk) begin
		if (rst) begin
			w_ptr <= 0; r_ptr<=0; count<=0;
		end else begin
			if (do_write ) begin
				mem[w_ptr]<=d_in;
				w_ptr <= (w_ptr < W-1) ? w_ptr+1'b1 : '0;
			end 

			if (do_read) begin
				r_ptr <= (r_ptr < W-1) ? r_ptr+1 : '0;
			end

			if (~(do_read&do_write)) begin
				if (do_read) count <= count - 1;
				if (do_write) count <= count + 1;
			end
		end
	end
endmodule


