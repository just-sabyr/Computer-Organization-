`timescale 1ns / 1ps

///////////
// WARNING: the flags must be preset to the correct values, otherwise might behave inconsistently
//////////


module ArithmeticLogicUnitSystem(
	input wire[2:0] RF_OutASel, RF_OutBSel, RF_FunSel, 
	input wire[3:0] RF_RegSel, RF_ScrSel,
	input wire[4:0] ALU_FunSel,
	input wire ALU_WF, 
	input wire[1:0] ARF_OutCSel, ARF_OutDSel, ARF_FunSel,
	input wire[2:0] ARF_RegSel, 
	input wire IR_LH, IR_Write, Mem_WR, Mem_CS,
	input wire[1:0] MuxASel, MuxBSel, MuxCSel, 
	input wire Clock,
	input wire[1:0] DR_FunSel,
	input wire DR_E, MuxDSel,

	// Updated for CPUSystem
	output wire[15:0] IROut,
	output wire[31:0] ALUOut,
	output wire[3:0] FlagsOut,

	input wire Reset
);
	reg [7:0] MuxCOut;
	wire[7:0] MemOut;
	wire[15:0] Address;
	wire[15:0] OutC, OutD;
	reg[31:0] MuxAOut, MuxBOut, MuxDOut;
	wire[31:0] OutA, OutB, DROut;

	// wire[15:0] IROut; 
	// wire[31:0] ALUOut;
	// wire[3:0] ALU_FlagsOut;
	
	assign Address = OutD; // TODO: Not necessary but clarify how it works, how can the sim file set Address wire?
	
	// Component Connections
	RegisterFile RF(.I(MuxAOut), .OutASel(RF_OutASel), .OutBSel(RF_OutBSel), .FunSel(RF_FunSel), .RegSel(RF_RegSel), .ScrSel(RF_ScrSel), .Clock(Clock), .OutA(OutA), .OutB(OutB), .Reset(Reset));
	AddressRegisterFile ARF(.I(MuxBOut), .OutCSel(ARF_OutCSel), .OutDSel(ARF_OutDSel), .FunSel(ARF_FunSel), .RegSel(ARF_RegSel), .Clock(Clock), .OutC(OutC), .OutD(OutD), .Reset(Reset));
	Memory MEM(.Address(Address), .Data(MuxCOut), .WR(Mem_WR), .CS(Mem_CS), .Clock(Clock), .MemOut(MemOut));
	InstructionRegister IR(.I(MemOut), .Write(IR_Write), .LH(IR_LH), .Clock(Clock), .IROut(IROut));
	DataRegister DR(.I(MemOut), .E(DR_E), .FunSel(DR_FunSel), .Clock(Clock), .DROut(DROut), .Reset(Reset));
	
	// This has blocking assignment parts
	ArithmeticLogicUnit ALU(.A(MuxDOut), .B(OutB), .FunSel(ALU_FunSel), .WF(ALU_WF), .Clock(Clock), .ALUOut(ALUOut), .FlagsOut(FlagsOut), .Reset(Reset));
	
	// Mux Connections
	always @(*) begin
		case (MuxASel)
			2'd0: MuxAOut = ALUOut;
			2'd1: MuxAOut = {16'd0, OutC}; // TODO: Prefix with zeros, verify with Prof // DONE: No need
			2'd2: MuxAOut = DROut;
			2'd3: MuxAOut = {24'd0, IROut[7:0]}; // TODO: Prefix with zeros, verify with Prof // DONE
		endcase
		
		case (MuxBSel) 
			2'd0: MuxBOut = ALUOut;
			2'd1: MuxBOut = {16'd0, OutC}; // TODO: Check Mux A for details // DONE
			2'd2: MuxBOut = DROut;
			2'd3: MuxBOut = {24'd0, IROut[7:0]}; // TODO: Same as Mux A		// DONE
		endcase
		
		case (MuxCSel)
			2'd0: MuxCOut = ALUOut[7:0];
			2'd1: MuxCOut = ALUOut[15:8];
			2'd2: MuxCOut = ALUOut[23:16];
			2'd3: MuxCOut = ALUOut[31:24];
		endcase
		
		case (MuxDSel)
			1'd0: MuxDOut = OutA;
			1'd1: MuxDOut = {16'd0, OutC};
		endcase
	end
	
	
endmodule
