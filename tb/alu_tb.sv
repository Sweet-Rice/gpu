`timescale 1ns / 1ps

module alu_tb;
	localparam int W = 32;
	localparam int RANDOM_PER_OP = 10000;

	logic [W-1:0] a, b, result, expected;
	logic [3:0] op;
	int checks = 0, errors = 0;

	alu #(.W(W)) dut (.a(a), .b(b), .op(op), .result(result));
	localparam logic [3:0] ADD = 4'b0000, SUB = 4'b1000, SLL= 4'b0001, SLT = 4'b0010, SLTU =4'b0011, XOR = 4'b0100, SRL=4'b0101, SRA=4'b1101, OR = 4'b0110, AND = 4'b0111;

	function automatic logic [3:0] get_op(int i);
		case(i)
			0: return ADD;
			1: return SUB;
			2: return SLL;
			3:return SLT;
			4: return SLTU;
			5: return XOR;
			6: return SRL;
			7: return SRA;
			8: return OR;
			default: return AND;
		endcase 
	endfunction
	function automatic logic [W-1:0] corner(int i);
		case (i)
			0: return 32'h0000_0000;
			1: return 32'h0000_0001;
			2: return 32'hFFFF_FFFF;
			3: return 32'h8000_0000;
			default: return 32'h7FFF_FFFF;

		endcase
	endfunction

	task automatic check(input logic [3:0] o, input logic [W-1:0] x, y);
		op = o; a = x; b = y;
		case (o)
			ADD: expected = x+y;
			SUB: expected = x-y;
			SLL: expected = x << y[4:0];
			SLT: expected = W'($signed(x) < $signed(y));
			SLTU: expected = W'(x < y);
			XOR: expected = x^y;
			SRL: expected = x >> y[4:0];
			SRA: expected = $signed(x) >>> y[4:0];
			OR: expected = x | y;
			default: expected = x&y;
		endcase
		#1; checks ++;
		if (result !== expected) begin
			errors++;
			$display("Mismatch op=%b a=%h b=%h got=%h want = %h",
				o,x,y,result,expected);
		end
	endtask

	initial begin
		for (int i = 0; i < 10; i ++) begin
			for (int x = 0; x < 5; x++) 
				for (int y=0; y <5; y++)
					check(get_op(i), corner(x), corner(y));
			for (int r = 0; r < RANDOM_PER_OP; r++)
				check(get_op(i), $urandom, $urandom);
		end
		if (errors ==0) $display ("PASS alu: %0d checks", checks);
		else $fatal(1, "FAIL alu:%0d of %0d checks", errors, checks);
		$finish;
	end
	endmodule
				
