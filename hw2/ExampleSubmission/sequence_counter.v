`timescale 1ns / 1ps

module SC(
	input wire Clock,
	input wire Reset, 
	output reg[11:0] T
);
	reg T_Reset;
	reg temp;
	
	always @(negedge Reset) begin
		T_Reset = 0;
	end
	
	always @(posedge Clock) begin
		if (!T_Reset) begin
			temp = 1'b0;
			T[11:1] = 11'b0;
			T[0] = 1'b1;
			T_Reset = 1;
		end
		else // Shift Left 
		begin
			{temp, T[11:1]} = T;
			T[0] = temp; // T[0] = T[11]
		end
	end
endmodule
