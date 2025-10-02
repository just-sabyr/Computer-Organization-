`timescale 1ns / 1ps

module DataRegister(
	input wire[7:0] I,
	input wire E,
	input wire[1:0] FunSel,
	input wire Clock,
	output reg[31:0] DROut,

	input wire Reset
);

	always @(negedge Reset) begin
		DROut <= {32'b0};
	end

	always @(posedge Clock) begin
		if (E) begin
			case (FunSel)
				2'd0: DROut <= {{24{I[7]}}, I[7:0]};
 				2'd1: DROut <= {24'd0, I[7:0]};
				2'd2: DROut <= {DROut[23:0], I[7:0]};
				2'd3: DROut <= {I[7:0], DROut[31:8]}; 	
			endcase
		end
	end

endmodule
