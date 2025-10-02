`timescale 1ns / 1ps

module InstructionRegister (
	input wire[7:0] I,
	input wire Write, LH, Clock,
	output reg[15:0] IROut
);

	always @(posedge Clock) begin
		if (Write) begin
			case (LH) 
				1'd0: IROut[7:0] <= I;
				1'd1: IROut[15:8] <= I;
			endcase
		end
	end
endmodule

