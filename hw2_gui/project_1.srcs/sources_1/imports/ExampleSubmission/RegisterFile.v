`timescale 1ns / 1ps

module RegisterFile(
	input wire[31:0] I,
	input wire[2:0] OutASel, OutBSel, FunSel,
	input wire[3:0] RegSel, ScrSel,
	input wire Clock,
	output reg[31:0] OutA, OutB, 

	input wire Reset
);
	wire [31:0] OutR1, OutR2, OutR3, OutR4, OutS1, OutS2, OutS3, OutS4;
	
	
	// RegSel
	Register32bit R1(.I(I), .E(RegSel[3]), .FunSel(FunSel), .Clock(Clock), .Q(OutR1), .Reset(Reset));
	Register32bit R2(.I(I), .E(RegSel[2]), .FunSel(FunSel), .Clock(Clock), .Q(OutR2), .Reset(Reset));
	Register32bit R3(.I(I), .E(RegSel[1]), .FunSel(FunSel), .Clock(Clock), .Q(OutR3), .Reset(Reset));
	Register32bit R4(.I(I), .E(RegSel[0]), .FunSel(FunSel), .Clock(Clock), .Q(OutR4), .Reset(Reset));
	
	
	// ScrSel
	Register32bit S1(.I(I), .E(ScrSel[3]), .FunSel(FunSel), .Clock(Clock), .Q(OutS1), .Reset(Reset));
	Register32bit S2(.I(I), .E(ScrSel[2]), .FunSel(FunSel), .Clock(Clock), .Q(OutS2), .Reset(Reset));
	Register32bit S3(.I(I), .E(ScrSel[1]), .FunSel(FunSel), .Clock(Clock), .Q(OutS3), .Reset(Reset));
	Register32bit S4(.I(I), .E(ScrSel[0]), .FunSel(FunSel), .Clock(Clock), .Q(OutS4), .Reset(Reset));
	
	always @(*) begin
		// OutA
		case (OutASel)
			3'd0: OutA = OutR1;
			3'd1: OutA = OutR2;
			3'd2: OutA = OutR3;
			3'd3: OutA = OutR4;
			3'd4: OutA = OutS1;
			3'd5: OutA = OutS2;
			3'd6: OutA = OutS3;
			3'd7: OutA = OutS4;
		endcase
		
		// OutB
		case (OutBSel)
			3'd0: OutB = OutR1;
			3'd1: OutB = OutR2;
			3'd2: OutB = OutR3;
			3'd3: OutB = OutR4;
			3'd4: OutB = OutS1;
			3'd5: OutB = OutS2;
			3'd6: OutB = OutS3;
			3'd7: OutB = OutS4;
		endcase
	end
endmodule
