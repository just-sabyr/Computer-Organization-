`timescale 1ns / 1ps

module binary_counter_with_parallel_load(
	input wire[7:0] I,
	input wire E_I, E_C,
	input wire Clock,
	output reg[7:0] Counter
);
	always @(posedge Clock) begin
		if (E_I) begin
			Counter <= I;
		end 
		else if (E_C) begin
			Counter <= Counter+1;
		end
	end
endmodule


