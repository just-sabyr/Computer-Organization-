`timescale 1ns / 1ps

module RPA_nbit #(parameter n = 4) (
	a, b, select, s, cout	
);
		input wire [n-1:0] a;
		input wire [n-1:0] b;
		// Addition Subtraction
		input wire select;
		
		output wire [n-1:0] s;
		output wire cout;
		
		// Will connect carry ports of FAs
		wire [n:0] miniCout;
		wire [n-1:0] c;
		
		// select == 1: Subtraction
		assign c = (select) ? ~b : b;
		assign miniCout[0] = select;
		assign cout = miniCout[n];
		
		generate 
			genvar x;
			for (x=0; x<n; x=x+1) begin
				FA RPA(
					.a(a[x]), 
					.b(c[x]),
					.s(s[x]),
					.cin(miniCout[x]),
					.cout(miniCout[x+1]));
			end
		endgenerate
endmodule
