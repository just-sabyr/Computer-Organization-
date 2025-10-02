`timescale 1ns / 1ps

module AddressRegisterFile(
	input wire[31:0] I,
	input wire[1:0] OutCSel, OutDSel, FunSel,
	input wire[2:0] RegSel,
	input wire Clock,
	output reg[15:0] OutC, OutD,

	input wire Reset
);
	
	wire[15:0] PCOut, SPOut, AROut;
	
	// Register Definitions
	Register16bit PC(.I(I[15:0]), .E(RegSel[2]), .FunSel(FunSel), .Clock(Clock), .Q(PCOut), .Reset(Reset)); // TODO: This should use either L or H 16 bits DONE: Prof: L.
	Register16bit SP(.I(I[15:0]), .E(RegSel[1]), .FunSel(FunSel), .Clock(Clock), .Q(SPOut), .Reset(Reset));
	Register16bit AR(.I(I[15:0]), .E(RegSel[0]), .FunSel(FunSel), .Clock(Clock), .Q(AROut), .Reset(Reset));
	
	
	// Output Logic
	always @(*) begin
		case (OutCSel) 
			2'd0: OutC = PCOut;
			2'd1: OutC = SPOut;
			2'd2: OutC = AROut;
			2'd3: OutC = AROut;
		endcase
		
		case (OutDSel)
			2'd0: OutD = PCOut;
			2'd1: OutD = SPOut;
			2'd2: OutD = AROut;
			2'd3: OutD = AROut;	 
		endcase
	end
	

endmodule
