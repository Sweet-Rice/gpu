`timescale 1ns / 1ps
// NOTE: THIS IS NOT FINALIZED. Predication needs to be done to avoid simple
// divergence cases. see reference 1

module alu #(parameter W =32)(
input logic [W-1:0]a, b, 
input logic [3:0]op,
output logic [W-1:0]result
    );
    
    
    logic [W-1:0] sh_in, sh_out, rev_a, rev_out;
    logic [W-1:0] sum; logic ltu, lt; //adder wires
    

    genvar i;
    generate                                // should be cheap. just 64 wires.
        for (i = 0; i < W; i++) begin : rev_gen
        assign rev_a[i]   = a[W-1-i];       //reverses a to be fed into sll
        assign rev_out[i] = sh_out[W-1-i];  //reverses sh_out (of sll) to feed back into result
        end 
    endgenerate
    
    assign sh_in = (op == 4'b0001) ? rev_a : a; // sll ? sra + srld
                                    // v looks funny but thank you risc architects
    
    right_shifter #(W) sh (sh_in, b[4:0], (op[3] & a[W-1]), sh_out);
    add_logic_compare #(W) alc (a, b, op, sum, lt, ltu);


    
    always_comb begin
        case (op[2:0])
            //3'b000: result = sum;                          // add and sub, sub has op[3]
            //3'b000: result = sum;                          // sub
            3'b001: result = rev_out;                      // sll
            3'b010: result = {{W-1{1'b0}}, lt};            // slt
            3'b011: result = {{W-1{1'b0}}, ltu};           // sltu
            //3'b100: result = a ^ b;                        // xor
            3'b101: result = sh_out;                       // srl and sra, sra has op[3]
            //3'b101: result = sh_out;                       // sra
            //3'b110: result = a | b;                        // or
            //3'b111: result = a & b;                        // and
            default: result = sum;			//because of the sick optimizations done in the alc, we can condense the mux to this much smaller result.
        endcase 
    end
    
    
endmodule




`timescale 1ns / 1ps

module add_logic_compare #(parameter W = 32) (
    input  logic [W-1:0] a, b,
    input  logic [3:0] op,       
    output logic [W-1:0] sum,
    output logic lt, ltu       
);

    logic is_logic, sub, cout, v;
    logic [W-1:0] x, y;

    assign is_logic = op[2];
    assign sub = ~is_logic & (op[3] | op[1]);


    always_comb begin
    	case (op[2:0])
		3'b100: x = a ^ b; 
		3'b110: x = a | b;
		3'b111: x = a & b;
		default: x = a;
	endcase
	y = is_logic ? '0 : (b ^ {W{sub}}); //fun little optimization. turns second input to 0 for logic or keeps  (or flips) the bits in b for add/sub.
    end
    
    assign {cout, sum} = x + y + sub; //obvious adder

    assign ltu = ~cout;
    assign v   = (a[W-1] ^ sum[W-1]) & ~(a[W-1] ^ b[W-1] ^ sub); //HATE. if both are different signs, then too much adding or subbing
    assign lt  = sum[W-1] ^ v;


endmodule



`timescale 1ns / 1ps



module right_shifter #(parameter W = 32) (
    input  logic [W-1:0] a,
    input  logic [((W > 1) ? $clog2(W) : 1)-1:0] b,
    input  logic sel,     
    output logic [W-1:0] result
);
    logic [2*W-1:0] fill;

    assign fill  = {{W{sel}}, a};   //truncation is your best friend
    assign result = fill >> b;      //truncation is your best frie  

endmodule
