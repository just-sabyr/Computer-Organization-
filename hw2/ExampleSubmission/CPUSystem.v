`timescale 1ps/1ps

/* TODO: email


*/

module CPUSystem(
	input wire Clock,
	input wire Reset,
	output reg[11:0] T
);

	reg T_Reset;
    reg temp;


    // ALUSys wires
    reg[2:0] RF_OutASel, RF_OutBSel, RF_FunSel;
    reg[3:0] RF_RegSel, RF_ScrSel;
    reg[4:0] ALU_FunSel;
    reg ALU_WF; 
    reg[1:0] ARF_OutCSel, ARF_OutDSel, ARF_FunSel;
    reg[2:0] ARF_RegSel;
    reg IR_LH, IR_Write, Mem_WR, Mem_CS;
    reg[1:0] MuxASel, MuxBSel, MuxCSel;
    reg MuxDSel;
    reg DR_E;
    reg[1:0] DR_FunSel;
    wire Z, C, N, O;

    // New Flags
	wire[15:0] IROut;
	wire[3:0] FlagsOut;
	wire[31:0] ALUOut; // TODO: ALUOut might be not necessary
    
    // Decode IR wires 
    reg[5:0] Opcode;
    reg[1:0] RegSel;
    reg[7:0] Address;
    reg[2:0] DestReg;
    reg[2:0] SrcReg1;
    reg[2:0] SrcReg2;
    reg I;
    

    task automatic DisableAll; 
        begin
            RF_RegSel = 4'b0000;
            RF_ScrSel = 4'b0000;
            ARF_RegSel = 3'b000;
            IR_Write = 0;
            ALU_WF = 0;
            Mem_CS = 1;
            Mem_WR = 0;
            DR_E = 0;
            T_Reset = 0; // T_Reset is used to reset T of CPUSys -> 0: NextT = T[0]; 1: NextT = T + 1;
        end
    endtask

    task automatic ResetT;
        begin
            T_Reset = 1;
        end
    endtask

    task automatic SetRF;
        input reg[1:0] RegSel;
        case (RegSel) 
            2'b00: RF_RegSel = 4'b1000;
            2'b01: RF_RegSel = 4'b0100;
            2'b10: RF_RegSel = 4'b0010;
            2'b11: RF_RegSel = 4'b0001;
        endcase
    endtask

    task automatic SetARF;
        input reg[1:0] RegSel;
        case (RegSel) 
            2'b00: ARF_RegSel = 3'b100;
            2'b01: ARF_RegSel = 3'b010; 
            2'b10: ARF_RegSel = 3'b001; // AR
            2'b11: ARF_RegSel = 3'b001; // AR
        endcase
    endtask

    task automatic LoadSrcReg1ToS1;
        input reg[2:0] SrcReg1;
        begin
            if (SrcReg1[2]) begin // Operation on a RF.reg
                RF_OutASel = {1'd0, SrcReg1[1:0]};
                MuxDSel = 1'd0;
                ALU_FunSel = 5'b10000;
                MuxASel = 2'd0;
            end else begin // Operation on ARF.reg
                ARF_OutCSel = SrcReg1[1:0];
                MuxASel = 2'd1;
            end
            RF_FunSel = 3'd2;
            RF_ScrSel = 4'b1000;
        end
    endtask

    task automatic LoadSrcReg2ToS2;
        input reg[2:0] SrcReg2;
        begin
            if (SrcReg2[2]) begin // Operation on a RF.reg
                RF_OutASel = {1'd0, SrcReg2[1:0]};
                MuxDSel = 1'd0;
                ALU_FunSel = 5'b10000;
                MuxASel = 2'd0;
            end else begin // Operation on ARF.reg
                ARF_OutCSel = SrcReg2[1:0];
                MuxASel = 2'd1;
            end
            RF_FunSel = 3'd2;
            RF_ScrSel = 4'b0100;
        end
    endtask

    task automatic LoadSrcRegToS3;
        input reg[2:0] SrcReg2;
        begin
            if (SrcReg2[2]) begin // Operation on a RF.reg
                RF_OutASel = {1'd0, SrcReg2[1:0]};
                MuxDSel = 1'd0;
                ALU_FunSel = 5'b10000;
                MuxASel = 2'd0;
            end else begin // Operation on ARF.reg
                ARF_OutCSel = SrcReg2[1:0];
                MuxASel = 2'd1;
            end
            RF_FunSel = 3'd2;
            RF_ScrSel = 4'b0010;
        end
    endtask

    task automatic SaveALUToDestReg; // Save Outputs of ALU to DestReg
        input reg[2:0] DestReg;
        if (DestReg[2]) begin // Save to RF.reg
            MuxASel = 2'd0;
            RF_FunSel = 3'd2;
            SetRF(DestReg[1:0]);
        end else begin // Save to ARF.reg
            MuxBSel = 2'd0;
            ARF_FunSel = 2'd2;
            SetARF(DestReg[1:0]);
        end 
    endtask

    task automatic SaveDRToDestReg; // Save DR to DestReg
        input reg[2:0] DestReg;
        if (DestReg[2]) begin // Save to RF.reg
            MuxASel = 2'd2;
            RF_FunSel = 3'd2;
            SetRF(DestReg[1:0]);
        end else begin // Save to ARF.reg
            MuxBSel = 2'd2;
            ARF_FunSel = 2'd2;
            SetARF(DestReg[1:0]);
        end 
    endtask

    task automatic SaveIRToDestReg; 
        input reg[2:0] DestReg; // WARNING: RegSel decoded from IR is 2 bits, this expects 3-bit input 
        if (DestReg[2]) begin // Save to RF
            MuxASel = 2'd3;
            RF_FunSel = 3'd2;
            SetRF(DestReg[1:0]);
        end else begin // Save to ARF
            MuxBSel = 2'd3;
            ARF_FunSel = 2'd2;
            SetARF(DestReg[1:0]);
        end
    endtask
/*
    100: R1
    101: R2
    110: R3
    111: R4
    000: PC
    001: SP
    010: AR
*/


    task automatic SetS4_with_1; // S4 is 0 before this is called and 
        begin // Increment S4
            RF_ScrSel = 4'b0001;
            RF_FunSel = 3'd1;
        end
    endtask

    task automatic ClearRF;
        begin
            RF_FunSel = 3'd3;
            RF_RegSel = 4'b1111;
        end
    endtask
    
    task automatic ClearARF;
        begin
            ARF_FunSel = 2'd3;
            ARF_RegSel = 3'b111;
        end
    endtask

    task automatic DriveALUWithReg; // ALuOut = DestReg
        input reg[2:0] DestReg;
        begin 
            RF_OutASel = {1'b0, DestReg[1:0]};
            ARF_OutCSel = DestReg[1:0];
            if (DestReg[2]) begin // Load from RF
                MuxDSel = 1'b0;
            end else begin // Load From ARF
                MuxDSel = 1'b1;
            end
            ALU_FunSel = 5'b10000;
        end
    endtask

    task automatic INC_AR;
        begin
            ARF_FunSel = 2'd1;
            ARF_RegSel = 3'b001;
        end
    endtask
    
    task automatic DEC_AR;
        begin
            ARF_FunSel = 2'd0;
            ARF_RegSel = 3'b001;
        end
    endtask

    task automatic INC_PC;
        begin
            ARF_FunSel = 2'd1;
            ARF_RegSel = 3'b100;
        end
    endtask

    task automatic DEC_PC;
        begin 
            ARF_FunSel = 2'd0;
            ARF_RegSel = 3'b100;
        end
    endtask

    task automatic INC_SP;
        begin
            ARF_FunSel = 2'd1;
            ARF_RegSel = 3'b010;
        end
    endtask

    task automatic DEC_SP;
        begin
            ARF_FunSel = 2'd0;
            ARF_RegSel = 3'b010;
        end
    endtask

    task automatic LOAD_AR;
        begin
            ARF_FunSel = 2'd2;
            ARF_RegSel = 3'b001;
        end
    endtask

    task automatic LOAD_PC;
        begin
            ARF_FunSel = 2'd2;
            ARF_RegSel = 3'b100;
        end
    endtask

    task automatic LOAD_SP;
        begin
            ARF_FunSel = 2'd2;
            ARF_RegSel = 3'b010;
        end
    endtask

    task automatic Mem_PCtDR_L;
        begin
            Mem_CS = 0; Mem_WR = 0;
            ARF_OutDSel = 2'd0;
            DR_E = 1; DR_FunSel = 2'd1;
        end
    endtask

    task automatic Mem_PCtDR_Shift;
        begin
            Mem_CS = 0; Mem_WR = 0;
            ARF_OutDSel = 2'd0;
            DR_E = 1; DR_FunSel = 2'd2;
        end
    endtask

    task automatic Mem_SPtDR_L;
        begin
            Mem_CS = 0; Mem_WR = 0;
            ARF_OutDSel = 2'd1;
            DR_E = 1; DR_FunSel = 2'd1;
        end
    endtask

    task automatic Mem_SPtDR_Shift;
        begin
            Mem_CS = 0; Mem_WR = 0;
            ARF_OutDSel = 2'd1;
            DR_E = 1; DR_FunSel = 2'd2;
        end
    endtask

    task automatic Mem_ARtDR_L;
        begin
            Mem_CS = 0; Mem_WR = 0;
            ARF_OutDSel = 2'd2;
            DR_E = 1; DR_FunSel = 2'd1;
        end
    endtask

    task automatic Mem_ARtDR_Shift;
        begin
            Mem_CS = 0; Mem_WR = 0;
            ARF_OutDSel = 2'd2;
            DR_E = 1; DR_FunSel = 2'd2;
        end
    endtask

    task automatic Write_MemPC;
        begin
            Mem_CS = 0; Mem_WR = 1;
            ARF_OutDSel = 2'd0;
        end
    endtask

    task automatic Write_MemSP;
        begin
            Mem_CS = 0; Mem_WR = 1;
            ARF_OutDSel = 2'd1;
        end
    endtask

    task automatic Write_MemAR;
        begin
            Mem_CS = 0; Mem_WR = 1;
            ARF_OutDSel = 2'd2;
        end
    endtask


    ArithmeticLogicUnitSystem ALUSys(
        .RF_OutASel(RF_OutASel),   .RF_OutBSel(RF_OutBSel), 
        .RF_FunSel(RF_FunSel),     .RF_RegSel(RF_RegSel),
        .RF_ScrSel(RF_ScrSel),     .ALU_FunSel(ALU_FunSel),
        .ALU_WF(ALU_WF),           .ARF_OutCSel(ARF_OutCSel), 
        .ARF_OutDSel(ARF_OutDSel), .ARF_FunSel(ARF_FunSel),
        .ARF_RegSel(ARF_RegSel),   .IR_LH(IR_LH),
        .IR_Write(IR_Write),       .Mem_WR(Mem_WR),
        .Mem_CS(Mem_CS),           .MuxASel(MuxASel),
        .MuxBSel(MuxBSel),         .MuxCSel(MuxCSel),
        .Clock(Clock),         .DR_FunSel(DR_FunSel),
        .DR_E(DR_E),               .MuxDSel(MuxDSel),


        .IROut(IROut), .ALUOut(ALUOut), .FlagsOut(FlagsOut),
        .Reset(Reset)
    ); 
    
    // TODO: These lines make my code unsynthesizeable ASK prof whether changing ALUSys is allowed // DONE: Prof's reply ALU needs to change
    assign {Z,C,N,O} = FlagsOut;
    // wire [15:0] IROut; assign IROut = ALUSys.IROut; 
    

// begin SC
	always @(negedge Reset) begin // T[0]
		T <= {11'b0, 1'b1};
        T_Reset <= 0;
        temp <= 1'b0;
	end


	
	always @(posedge Clock) begin
		if (T_Reset) begin
			temp = 1'b0;
			T[11:1] = 11'b0;
			T[0] = 1'b1;
		end
		else // Shift Left -> Next Clock Cycle (Op Cycle)
		begin
			{temp, T[11:1]} = T;
			T[0] = temp; // T[0] = T[11]
		end
	end
// end SC


// Fetch(T[0], T[1]), Decode(T[2])
    always @(*) begin 
        if (T[0]) begin // IR[7:0] <= M[PC], PC <= PC+1
            DisableAll();
            ARF_OutDSel = 2'b0;
            Mem_CS = 0; Mem_WR = 0; // Read Memory
            IR_LH = 0;
            IR_Write = 1;    

            INC_PC();
        end

        if (T[1]) begin // IR[15:8] <= M[PC], PC <= PC + 1
            DisableAll();
            ARF_OutDSel = 2'b0;
            Mem_CS = 0; Mem_WR = 0; // Read Memory
            IR_Write = 1;    

            INC_PC();

            IR_LH = 1; 
        end

        if (T[2]) begin // Decode
            DisableAll();
            Opcode = IROut[15:10];
            I = IROut[0];

            RegSel = IROut[9:8];
            Address = IROut[7:0];
            DestReg = IROut[9:7];
            SrcReg1 = IROut[6:4];
            SrcReg2 = IROut[3:1];
        end
    end


// Execute

always @(*) begin

// Golden Ones
    if (Opcode == 6'h00 || (Opcode == 6'h01 && ~Z) || (Opcode == 6'h02 && Z)) begin // PC <= IR[7:0] 
        if (T[3]) begin 
            DisableAll();
            MuxBSel = 2'd3;
            ARF_FunSel = 2'd2;
            ARF_RegSel = 3'b100;
            ResetT();
        end
    end else if (Opcode == 6'h07) begin // M[SP] <= PC, SP <= SP - 1, PC <= VALUE (16-bit), ALU_WF
        if (T[3]) begin
            DisableAll();
            DriveALUWithReg(3'b000); // PC  
            Write_MemSP();
            
            DEC_SP();

            MuxCSel = 2'd0;
        end else if (T[4]) begin
            DisableAll();
            DriveALUWithReg(3'b000); // PC  
            Write_MemSP();
            
            DEC_SP();
            MuxCSel = 2'd1;
        end else if (T[5]) begin
            DisableAll();
            SaveIRToDestReg(3'b000); // PC <= IR
        end else if (T[6]) begin
            DisableAll();
            DriveALUWithReg(3'b000);
            ALU_WF = 1;
            ResetT();
        end
    end else if (Opcode == 6'h08) begin // SP <= SP + 1, PC <= M[SP] (16-bit)
        if (T[3]) begin
            DisableAll();
            INC_SP();
        end else if (T[4]) begin
            DisableAll();
            Mem_SPtDR_L();
            INC_SP();
        end else if (T[5]) begin
            DisableAll();
            Mem_SPtDR_Shift();
        end else if (T[6]) begin
            DisableAll();
            SaveDRToDestReg(3'b000); // PC
            ResetT();
        end
    end else if (Opcode == 6'h21) begin // DR <= M[AR] (16-bit) // TODO: AR no extra INC, verify
        if (T[3]) begin
            DisableAll();
            Mem_ARtDR_L();
            INC_AR();
        end else if (T[4]) begin
            DisableAll();
            Mem_ARtDR_Shift();
            ResetT();
        end
    end else if (Opcode == 6'h22) begin // DR <= M[AR] (32-bit)
        if (T[3]) begin
            DisableAll();
            Mem_ARtDR_L();
            INC_AR();
        end else if (T[4]) begin
            DisableAll();
            Mem_ARtDR_Shift();
            INC_AR(); 
        end else if (T[5]) begin
            DisableAll();
            Mem_ARtDR_Shift();
            INC_AR();
        end else if (T[6]) begin
            DisableAll();
            Mem_ARtDR_Shift();
            ResetT();
        end 
    end



// Red Ones
    else if (Opcode == 6'h03) begin // SP <= SP + 1, Rx <= M[SP] (16-bit)
        if (T[3]) begin // SP <= SP + 1
            DisableAll();
            INC_SP();
        end else if (T[4]) begin // DR <= M[SP], SP <= SP + 1
            DisableAll();
            Mem_SPtDR_L();
            INC_SP();
        end else if (T[5]) begin // DR <= {M[SP], M[SP+1]}
            DisableAll();
            Mem_SPtDR_Shift();
        end else if (T[6]) begin
            DisableAll();
            SaveDRToDestReg({1'b1, RegSel});
            ResetT();
        end
    end else if (Opcode == 6'h05) begin // SP <= SP + 1, Rx <= M[SP] (32-bit)
        if (T[3]) begin // SP <= SP + 1
            DisableAll();
            INC_SP();
        end else if (T[4]) begin // DR <= M[SP], SP <= SP + 1
            DisableAll();
            INC_SP();
            Mem_SPtDR_L();
        end else if (T[5]) begin // DR <= {M[SP], M[SP+1]}, SP <= SP + 1
            DisableAll();
            INC_SP();
            Mem_SPtDR_Shift();
        end else if (T[6]) begin // DR <= {M[SP], M[SP+1], M[SP+2]}, SP <= SP + 1
            DisableAll();
            INC_SP();
            Mem_SPtDR_Shift();            
        end else if (T[7]) begin // DR <= {M[SP], M[SP+1], M[SP+2], M[SP+3]}
            DisableAll();
            Mem_SPtDR_Shift();
        end else if (T[8]) begin // RegSel <= DR
            DisableAll();
            SaveDRToDestReg({1'b1, RegSel});
            ResetT();
        end
    end else if (Opcode == 6'h04) begin // M[SP] <= RegSel, SP <= SP - 1 (16-bit), ALU_WF
        if (T[3]) begin // M[SP] <= RegSel[7:0], SP <= SP - 1
            DisableAll();
            DriveALUWithReg({1'b1, RegSel});
            Write_MemSP();
            DEC_SP();
    
            MuxCSel = 2'd0;
        end else if (T[4]) begin // M[SP-1] <= RegSel[15:8], SP <= SP - 1, ALU_WF
            DisableAll();
            DriveALUWithReg({1'b1, RegSel});
            Write_MemSP();
            DEC_SP();

            MuxCSel = 2'd1;
            ALU_WF = 1;
            ResetT();
        end 
    end else if (Opcode == 6'h06) begin // M[SP] <= RegSel, SP <= SP - 1 (32-bit), ALU_WF
        if (T[3]) begin // M[SP] <= RegSel[7:0], SP <= SP - 1
            DisableAll();
            DriveALUWithReg({1'b1, RegSel});
            Write_MemSP();
            DEC_SP();

            MuxCSel = 2'd0;
        end else if (T[4]) begin // M[SP-1] <= RegSel[15:8], SP <= SP - 1
            DisableAll();
            DriveALUWithReg({1'b1, RegSel});
            Write_MemSP();
            DEC_SP();

            MuxCSel = 2'd1;
        end else if (T[5]) begin // M[SP-2] <= RegSel[23:16], SP <= SP - 1
            DisableAll();
            DriveALUWithReg({1'b1, RegSel});
            Write_MemSP();
            DEC_SP();

            MuxCSel = 2'd2;
        end else if (T[6]) begin // M[SP-3] <= RegSel[31:24], SP <= SP - 1
            DisableAll();
            DriveALUWithReg({1'b1, RegSel});
            Write_MemSP();
            DEC_SP();

            MuxCSel = 2'd3;
            ALU_WF = 1;
            ResetT();
        end
    end else if (Opcode == 6'h19) begin // RegSel[7:0] <= IR[7:0], ALU_WF
        if (T[3]) begin 
            DisableAll();
            SaveIRToDestReg({1'b1, RegSel});
        end else if (T[4]) begin
            DisableAll();
            DriveALUWithReg({1'b1, RegSel});
            ALU_WF = 1;
            ResetT();
        end
    end else if (Opcode == 6'h1A) begin // RegSel <= {RegSel[23:0], IR[7:0]}, ALU_WF
        if (T[3]) begin
            DisableAll();
            SaveIRToDestReg({1'b1, RegSel});
            RF_FunSel = 3'd6; // Overrides Load(RF) to ShiftLoad(RF)
        end else if (T[4]) begin
            DisableAll();
            DriveALUWithReg({1'b1, RegSel});
            ALU_WF = 1;
            ResetT();
        end
    end else if (Opcode == 6'h1E) begin // RegSel <= M[IR[7:0]] (16-bit) // TODO: Verify 
        if (T[3]) begin // AR <= IR[7:0]
            DisableAll();
            SaveIRToDestReg(3'b010);  // AR
        end else if (T[4]) begin // DR <= M[AR], AR <= AR + 1
            DisableAll();
            Mem_ARtDR_L();
            INC_AR();
        end else if (T[5]) begin // DR <= {M[AR], M[AR+1]}
            DisableAll();
            Mem_ARtDR_Shift();
        end else if (T[6]) begin // RegSel <= DR
            DisableAll();
            SaveDRToDestReg({1'b1, RegSel});
            ResetT();
        end
    end else if (Opcode == 6'h1F) begin // RegSel <= M[IR[7:0]] (32-bit)
        if (T[3]) begin // AR <= IR[7:0]
            DisableAll();
            SaveIRToDestReg(3'b010); //  AR
        end else if (T[4]) begin // DR <= M[AR], AR <= AR + 1
            DisableAll();
            Mem_ARtDR_L();
            INC_AR();
        end else if (T[5]) begin // DR <= {M[AR], M[AR+1]}, AR <= AR + 1
            DisableAll();
            Mem_ARtDR_Shift();
            INC_AR();
        end else if (T[6]) begin // DR <= {M[AR], M[AR+1], M[AR+2]}, AR <= AR + 1
        end else if (T[7]) begin // DR <= {M[AR], M[AR+1], M[AR+2], M[AR+3]}
            DisableAll();
            Mem_ARtDR_Shift();
        end else if (T[8]) begin // RegSel <= DR
            DisableAll();
            SaveDRToDestReg({1'b1, RegSel});
            ResetT();
        end
    end else if (Opcode == 6'h20) begin // M[IR[7:0]] <= RegSel, ALU_WF
        if (T[3]) begin // AR <= IR[7:0]
            DisableAll();
            SaveIRToDestReg(3'b010); // AR
        end else if (T[4]) begin // M[AR] <= RegSel[31:24], AR <= AR + 1
            DisableAll();
            DriveALUWithReg({1'b1, RegSel});
            Write_MemAR();
            INC_AR();

            MuxCSel = 2'd3;
        end else if (T[5]) begin // M[AR] <= RegSel[23:16], AR <= AR + 1
            DisableAll();
            DriveALUWithReg({1'b1, RegSel});
            Write_MemAR();
            INC_AR();

            MuxCSel = 2'd2;
        end else if (T[6]) begin // M[AR] <= RegSel[15:8], AR <= AR + 1
            DisableAll();
            DriveALUWithReg({1'b1, RegSel});
            Write_MemAR();
            INC_AR();

            MuxCSel = 2'd1;
        end else if (T[7]) begin // M[AR] <= RegSel[7:0]
            DisableAll();
            DriveALUWithReg({1'b1, RegSel});
            Write_MemAR();
            MuxCSel = 2'd0;
            ALU_WF = 1;
            ResetT();
        end
    end else if (Opcode == 6'h24) begin // M[AR+IR[7:0]] <= RegSel // TODO: this is the only manual , ALU_WF    
        if (T[3]) begin // S3 <= IR
            DisableAll();
            MuxASel = 2'd3;
            RF_ScrSel = 4'b0010;
            RF_FunSel = 3'd2;
        end else if (T[4]) begin // AR = AR + S3, EA
            DisableAll();
            ARF_OutCSel = 2'd2; MuxDSel = 1'b1;
            RF_OutBSel = 3'd6;
            ALU_FunSel = 5'b00100; // 

            MuxBSel = 2'd0;
            ARF_FunSel = 2'd2;
            ARF_RegSel = 3'b001;
        end else if (T[5]) begin // M[EA] <= RegSel[31:24], AR <= AR + 1
            DisableAll();
            DriveALUWithReg({1'b1, RegSel});
            Write_MemAR();
            INC_AR();

            MuxCSel = 2'd3;
        end else if (T[6]) begin // M[EA+1] <= RegSel[23:16], AR <= AR + 1
            DisableAll();
            DriveALUWithReg({1'b1, RegSel});
            Write_MemAR();
            INC_AR();

            MuxCSel = 2'd2;
        end else if (T[7]) begin // M[EA+2] <= RegSel[15:8], AR <= AR + 1
            DisableAll();
            DriveALUWithReg({1'b1, RegSel});
            Write_MemAR();
            INC_AR();

            MuxCSel = 2'd1;
        end else if (T[8]) begin // M[EA+2] <= RegSel[7:0]
            DisableAll();
            DriveALUWithReg({1'b1, RegSel});
            Write_MemAR();

            MuxCSel = 2'd0;
            ALU_WF = 1'b1;
            ResetT();
        end
    end

// Green Ones
    if (Opcode >= 6'h09 && Opcode <= 6'h18) begin // ALU_WF
        if (T[3]) begin // Load SrcReg1 to S1
            DisableAll();
            LoadSrcReg1ToS1(SrcReg1);
        end else if (T[4]) begin // Load SrcReg2 to S2
            DisableAll();
            LoadSrcReg2ToS2(SrcReg2);
        end else if (T[5]) begin
            DisableAll();
            RF_ScrSel = 4'b0001;
            RF_FunSel = 3'd3;
        end else if (T[6]) begin // S4 <= 1
            DisableAll();
            RF_ScrSel = 4'b0001;
            RF_FunSel = 3'd1; // Preset S4 with 1 // Used for INC, DEC reg ref operations
        end else if (T[7]) begin // Perform Operation & Save to DestReg
            DisableAll();
            ALU_WF = 1;
            RF_OutASel = 3'd4; MuxDSel = 1'd0; // ALU.A = S1
            RF_OutBSel = 3'd5; // ALU.B = S2

            SaveALUToDestReg(DestReg);
            ResetT();
            case (Opcode) 
                
                6'h09: begin  
                    ALU_FunSel = 5'b10100; RF_OutBSel = 3'd7; // ALUOut = S1 + 1
                end 
                
                6'h0A: begin 
                    ALU_FunSel = 5'b10110; RF_OutBSel = 3'd7; // ALUOut = S1 - 1
                end

                6'h0B: ALU_FunSel = 5'b11011; // LSL A
                6'h0C: ALU_FunSel = 5'b11100; // LSR A
                6'h0D: ALU_FunSel = 5'b11101; // ASR A
                6'h0E: ALU_FunSel = 5'b11110; // CSL A                
                6'h0F: ALU_FunSel = 5'b11111; // CSR A                
                6'h10: ALU_FunSel = 5'b10010; // NOT A                
                6'h11: ALU_FunSel = 5'b10111; // A AND B
                6'h12: ALU_FunSel = 5'b11000; // A OR B
                6'h13: ALU_FunSel = 5'b11001; // A XOR B                
                6'h14: ALU_FunSel = 5'b11010; // A NAND B
                6'h15: ALU_FunSel = 5'b10100; // A + B
                6'h16: ALU_FunSel = 5'b10101; // A + B + C
                6'h17: ALU_FunSel = 5'b10110; // A - B
                6'h18: ALU_FunSel = 5'b10000; // A
            endcase
        end
    end else if (Opcode == 6'h1B) begin // DestReg <= M[AR] (16-bit)
        if (T[3]) begin // DR <= M[AR], AR <= AR + 1 
            DisableAll();
            Mem_ARtDR_L();
            INC_AR();
        end else if (T[4]) begin // DR <= {M[AR], M[AR+1]}
            DisableAll();
            Mem_ARtDR_Shift();            
        end else if (T[5]) begin // DestReg <= DR
            DisableAll();
            SaveDRToDestReg(DestReg);
            ResetT();
        end
    end else if (Opcode == 6'h1C) begin // DestReg <= M[AR] (32-bit)
        if (T[3]) begin // DR <= M[AR], AR <= AR + 1
            DisableAll();
            Mem_ARtDR_L();
            INC_AR();
        end else if (T[4]) begin // DR <= {M[AR], M[AR+1]}, AR <= AR + 1
            DisableAll();
            Mem_ARtDR_Shift();
            INC_AR();
        end else if (T[5]) begin // DR <= {M[AR], M[AR+1], M[AR+2]}, AR <= AR + 1
            DisableAll();
            Mem_ARtDR_Shift();
            INC_AR();
        end else if (T[6]) begin // DR <= {m}
            DisableAll();
            Mem_ARtDR_Shift();
        end else if (T[7]) begin // DestReg <= DR
            DisableAll();
            SaveDRToDestReg(DestReg);
            ResetT();
        end 
    end else if (Opcode == 6'h1D) begin // M[AR] <= SrcReg1 (16-bit and 32-bit), ALU_WF
        if (SrcReg1[2]) begin // RF (32-bit)
            if (T[3]) begin // M[AR] <= SrcReg1[31:24], AR <= AR + 1
                DisableAll();
                DriveALUWithReg(SrcReg1);
                Write_MemAR();
                INC_AR();

                MuxCSel = 2'd3;
            end else if (T[4]) begin
                DisableAll();
                DriveALUWithReg(SrcReg1);
                Write_MemAR();
                INC_AR();

                MuxCSel = 2'd2;
            end else if (T[5]) begin
                DisableAll();
                DriveALUWithReg(SrcReg1);
                Write_MemAR();
                INC_AR();

                MuxCSel = 2'd1;
            end else if (T[6]) begin
                DisableAll();
                DriveALUWithReg(SrcReg1);
                Write_MemAR();
                MuxCSel = 2'd0;
                ALU_WF = 1;
                ResetT();
            end
        end else begin // ARF (16-bit)
            if (T[3]) begin // M[AR] <= SrcReg1[15:8], AR <= AR + 1
                DisableAll();
                DriveALUWithReg(SrcReg1);
                Write_MemAR();
                INC_AR();

                MuxCSel = 2'd1;
            end else if (T[4]) begin // M[AR] <= SrcReg1[7:0]
                DisableAll();
                DriveALUWithReg(SrcReg1);
                Write_MemAR();
                MuxCSel = 2'd0;
                ALU_WF = 1;
                ResetT();
            end
        end
    end else if (Opcode == 6'h23) begin 
        if (T[3]) begin 
            DisableAll();
            SaveDRToDestReg(DestReg);
            ResetT();
        end
    end
end





endmodule
