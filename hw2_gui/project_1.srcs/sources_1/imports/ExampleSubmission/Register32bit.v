`timescale 1ns / 1ps

module Register32bit (
	input wire[31:0] I,
	input wire E,
	input wire[2:0] FunSel,
	input wire Clock,
	output reg[31:0] Q,

	input wire Reset
);

	// Async Reset
	always @(negedge Reset) begin
		Q <= {32'b0};
	end

	always @(posedge Clock) begin
		if (E) begin
			case (FunSel)
				3'd0: Q <= Q-1;
				3'd1: Q <= Q+1;
				3'd2: Q <= I;
				3'd3: Q <= 32'd0;
				3'd4: Q <= {24'd0, I[7:0]};
				3'd5: Q <= {16'd0, I[15:0]};
				3'd6: Q <= {Q[23:0], I[7:0]}; // 8-bit Left Shift
				3'd7: Q <= {{16{I[15]}}, I[15:0]}; // 16-bit Sign Extend
			endcase
		end
	end
endmodule
