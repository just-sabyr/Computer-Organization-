`timescale 1ns / 1ps

// TODO: Verify that any module is not setting values of submodules by hand, reason is making code that is synthesizeable
//       the previous submodules pass this criteria even including ALUSystem WOW!

// T[0] : Clear RF Registers only but ARF should not be altered (Source: Test 1), IR should not be altered (Kadir Hoca in class)
// 		  TODO: I think DR should be reset but clarify. No it shouldn't be touched, instead the operations that used can clear it if they want
// Reset : Clear ARF Registers // Needs a posedge afterwards to make it synthesizeable
//        TODO: Prof is telling that i should change all of the modules to have Asynchronous Reset


// Sequence Counter was implemented as a separate module, however, the CPUSimulation doesn't allow for it

// TODO: Email the prof and ask whether the ALU_WF and ALU.FLagsOut should be updated even if ALU is used as a passthrough

// Register Reference Operations are done in this manner:
// Load the operands to RF.S1 and RF.S2 @ T[3]
// Perform the operation, allow Flag Update


// TODO: Preset S4 with 1 for DEC, INC operations through ALU //
// TODO: DestReg <= SrcReg1 + SrcReg2 Expects ALU.FlagsOut updates
//       Is it ok if DR <= M[AR] does not update ALU.FlagsOut?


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
            2'b10: ARF_RegSel = 3'b001;
            2'b11: ARF_RegSel = 3'b001;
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
        .Clock(clk.clock),         .DR_FunSel(DR_FunSel),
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

            ARF_FunSel = 2'd1;
            ARF_RegSel = 3'b100;

            SetS4_with_1(); // Preset S4 with 1 // Used for INC, DEC reg ref operations
        end

        if (T[1]) begin // IR[15:8] <= M[PC], PC <= PC + 1
            IR_LH = 1; // Assuming T[1] is always preceded by T[0]
        end

        if (T[2]) begin // Decode
            DisableAll();
            Opcode = IROut[15:10];
            I = IROut[0];

            if (I) begin // First Type
                RegSel = IROut[9:8];
                Address = IROut[7:0];
            end else begin // Second Type
                DestReg = IROut[9:7];
                SrcReg1 = IROut[6:4];
                SrcReg2 = IROut[3:1];
            end
        end
    end



// Execute

always @(*) begin
    // Golden Ones
    if (Opcode == 6'h08) begin // SP <= SP + 1, PC <= M[SP] (16-bit)
        if (T[3]) begin // DR <= {24'b0, M[SP]}; SP <= SP + 1
            DisableAll();
            ARF_OutDSel = 2'd1;
            Mem_CS = 0; Mem_WR = 0;
            DR_E = 1; DR_FunSel = 2'd1;

            ARF_RegSel = 3'b010;
            ARF_FunSel = 2'd1;
        end else if (T[4]) begin // DR <= {16'b0, M[SP], M[SP+1]}; SP <= SP + 1
            DR_FunSel = 2'd2;
        end else if (T[5]) begin // PC <= DR;
            DisableAll();
            MuxBSel = 2'd2;
            ARF_RegSel = 3'b100;
            ARF_FunSel = 2'd2;
            ResetT();
        end
    end else if (Opcode == 6'h21 || Opcode == 6'h22) begin // DR <= M[AR] 
        if (T[3]) begin  // DR <= {24'b0, M[AR]}; AR <= AR + 1
            DisableAll();
            ARF_OutDSel = 2'd2;
            Mem_CS = 0; Mem_WR = 0;
            DR_E = 1; DR_FunSel = 2'd1;

            ARF_RegSel = 3'b001;
            ARF_FunSel = 2'd1;
        end else if (T[4]) begin // DR <= {16'b0, M[AR], M[AR+1]}; AR <= AR + 1
            DR_E = 2'd2;
            if (Opcode == 6'h21) ResetT(); // 16-bit version ends here
        end else if (T[5]) begin // DR <= {8'b0, M[AR], M[AR+1], M[AR+2]}; AR <= AR + 1
            DR_E = 2'd2; 
        end else if (T[6]) begin
            DR_E = 2'd2; 
            ResetT(); // 32-bit version ends here
        end
    end

    // Green Ones
    if (~I) begin // S4 is preloaded with 1 for this operations
        if (Opcode >= 6'h09 && Opcode <= 6'h18) begin
            if (T[3]) begin // Load SrcReg1 to S1
                DisableAll();
                LoadSrcReg1ToS1(SrcReg1);
            end else if (T[4]) begin // Load SrcReg2 to S2
                DisableAll();
                LoadSrcReg2ToS2(SrcReg2);
            end else if (T[5]) begin // Perform Operation & Save to DestReg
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
            // DR <= M[AR]
            // DestReg <= DR
            if (T[3]) begin
                DisableAll();
                ARF_OutDSel = 2'd2;
                Mem_CS = 0; Mem_WR = 0;

                DR_E = 1;
                DR_FunSel = 2'd1;

                ARF_FunSel = 2'd2;
                ARF_RegSel = 3'b001;
            end else if (T[4]) begin
                DR_FunSel = 2'd2;
                ARF_RegSel = 3'b000;
            end else if (T[5]) begin
                DisableAll();
                SaveDRToDestReg(DestReg);
                ResetT();
            end 
        end else if (Opcode == 6'h1C) begin // DestReg <= M[AR] 32-bit
            if (T[3]) begin // [7:0]
                DisableAll();
                ARF_OutDSel = 2'd2;
                Mem_CS = 0; Mem_WR = 0;

                DR_E = 1;
                DR_FunSel = 2'd1;

                ARF_FunSel = 2'd1;
                ARF_RegSel = 3'b001;
            end else if (T[4]) begin // 15:8
                DR_FunSel = 2'd2;
            end else if (T[5]) begin // 23:16
                DR_FunSel = 2'd2;
            end else if (T[6]) begin // 31:24
                ARF_RegSel = 3'b000;
            end else if (T[7]) begin
                DisableAll();
                SaveDRToDestReg(DestReg);
                ResetT();
            end 
        end else if (Opcode == 6'h23) begin // DestReg <= DR
            if (T[3]) begin
                DisableAll();
                SaveDRToDestReg(DestReg);
                ResetT();
            end
        end

// Purple Ones ~I
        else if (Opcode == 6'h1E) begin // DestReg <= M[AR]
            if (T[3]) begin
                DisableAll();
                ARF_OutDSel = 2'd2;
                Mem_CS = 0; Mem_WR = 0;
                DR_E = 1; DR_FunSel = 2'd1;

                ARF_FunSel = 2'd1;
                ARF_RegSel = 3'b001;
            end else if (T[4]) begin
                DR_FunSel = 2'd2;
                ARF_RegSel = 2'b000;
            end else if (T[5]) begin
                DisableAll();
                SaveDRToDestReg(DestReg);
                ResetT();
            end
        end
    end

    // Red Ones
    if (I) begin
        if (Opcode == 6'h00 || ((Opcode == 6'h01) && ~Z) || ((Opcode == 6'h02) && Z)) begin
            if (T[3]) begin // PC <= IR[7:0] // TODO: WARNING PC is 16-bit
                DisableAll();
                MuxBSel = 2'd3;
                ARF_FunSel = 2'd2;
                ARF_RegSel = 3'b100;
                ResetT();
            end
        end else if (Opcode == 6'h07) begin // IR Doesn't change value, after { M[SP] <= PC; SP <= SP-1; } is done twice PC <= ADDRESS
            if (T[3]) begin // M[SP] <= PC[7:0]; SP <= SP-1
                DisableAll();
                ARF_OutCSel = 2'd0;
                MuxDSel = 1'd1;
                ALU_FunSel = 5'b10000;

                MuxCSel = 1'b0; 
                ARF_OutDSel = 2'd1;
                Mem_CS = 0; Mem_WR = 1;

                ARF_FunSel = 2'd0;
                ARF_RegSel = 3'b010;
            end else if (T[4]) begin // M[SP-1], M[SP] <= PC[15:8], PC[7:0], 
                MuxCSel = 1'b1;
            end else if (T[5]) begin // PC <= IR[7:0] // TODO: WARNING PC is 16-bit
                DisableAll();
                MuxBSel = 2'd3;
                ARF_FunSel = 2'd2;
                ARF_RegSel = 3'b100;
                ResetT();
            end
        end else if (Opcode == 6'h19) begin // RegSel <= IR[7:0]
            if (T[3]) begin
                DisableAll();
                MuxASel = 2'd3;
                SaveIRToDestReg({1'b1, RegSel});
            end else if (T[4]) begin // Update ALU.FlagsOut
                DisableAll();
                RF_OutASel = RegSel;     
                MuxDSel = 1'b0;           
                ALU_WF = 1; ALU_FunSel = 5'b10000;
                ResetT();
            end
        end else if (Opcode == 6'h1A) begin // Load RF.Rx to RF.S3
            if (T[3]) begin
                DisableAll();
                LoadSrcRegToS3({1'b1, RegSel});
            end else if (T[4]) begin
                DisableAll();
                MuxASel = 2'd3;
                RF_FunSel = 3'd6; // R[23:0], I[7:0]
                RF_ScrSel = 4'b0010;

                // TODO: ALUFlagsOut must be set
                ResetT();
            end
        end else if (Opcode == 6'h20) begin // 32-bit M[ADDRESS] <= RegSel
            if (T[3]) begin // AR <= IR[7:0]
                DisableAll();
                MuxBSel = 2'd3; 
                ARF_FunSel = 2'd2;
                ARF_RegSel = 3'b001;
            end else if (T[4]) begin // M[AR] <= RegSel[7:0], AR+1
                DisableAll();

                ARF_OutDSel = 2'd2;
                RF_OutASel = DestReg;
                MuxDSel = 1'd0;
                ALU_FunSel = 5'b10000;
                ALU_WF = 1;

                MuxCSel = 2'd0;
                Mem_CS = 0; Mem_WR = 1;

                ARF_FunSel = 2'd1;
                ARF_RegSel = 3'b001;
            end else if (T[5]) begin // RegSel[15:8]
                ALU_WF = 0;
                MuxCSel = 2'd1;
            end else if (T[6]) begin // RegSel[23:16]
                MuxCSel = 2'd2;
            end else if (T[7]) begin  
                MuxCSel = 2'd2;
            end else if (T[8]) begin
                MuxCSel = 2'd3;
                ARF_RegSel = 3'b000; // AR no INC
                ResetT();
            end
        end else if (Opcode == 6'h24) begin
            // Load IR to S1
            // Load AR to ALU.A, ALUOut = AR + OFFSET from S1, AR <= ALUOut
            // Mem.Address = AR, MuxCOut = RegSel, M[AR] <= RegSel, ALU_WF = 1
            if (T[3]) begin
                DisableAll();
                MuxASel = 2'd3;
                RF_FunSel = 3'd2;
                RF_ScrSel = 4'b1000;
            end else if (T[4]) begin
                DisableAll();
                ARF_OutCSel = 2'd2;
                MuxDSel = 1'd1;
                RF_OutBSel = 3'd4;
                ALU_FunSel = 5'b10100;
                
                MuxBSel = 2'd0;
                ARF_FunSel = 2'd2;
                ARF_RegSel = 2'd2;
            end else if (T[5]) begin
                DisableAll();
                ARF_OutDSel = 2'd2;

                RF_OutASel = RegSel;
                MuxDSel = 1'b0;
                ALU_FunSel = 5'b10000;
                ALU_WF = 1;
                MuxCSel = 2'd0;

                Mem_CS = 0; Mem_WR = 1;

                ARF_FunSel = 2'd1;
                ARF_RegSel = 3'b001;
            end else if (T[6]) begin
                ALU_WF = 0;
                MuxCSel = 2'd1;
                ARF_RegSel = 3'b000;
                ResetT();
            end
        end

// Purple Ones I:
        else if (Opcode == 6'h1E) begin // RegSel <= M[AR] (16-bit)
            if (T[3]) begin
                DisableAll();
                ARF_OutDSel = 2'd2;
                Mem_CS = 0; Mem_WR = 0;
                
                DR_E = 1; DR_FunSel = 2'd1;

                ARF_FunSel = 2'd1;
                ARF_RegSel = 3'b001;
            end else if (T[4]) begin
                DR_FunSel = 2'd2;
                ARF_RegSel = 3'b000;
            end else if (T[5]) begin
                DisableAll();
                SaveDRToDestReg({1'b1, RegSel});
                ResetT();
            end
        end else if (Opcode == 6'h1F) begin // 32-bit 
            if (T[3]) begin // [7:0]
                DisableAll();
                ARF_OutDSel = 2'd2;
                Mem_CS = 0; Mem_WR = 0;
                
                DR_E = 1; DR_FunSel = 2'd1;

                ARF_FunSel = 2'd1;
                ARF_RegSel = 3'b001;
            end else if (T[4]) begin // [15:8]
                DR_FunSel = 2'd2;
            end else if (T[5]) begin // [23:16]
            end else if (T[6]) begin // [31:24]
                ARF_RegSel = 3'b000;
            end else if (T[7]) begin
                DisableAll();
                SaveDRToDestReg({1'b1, RegSel});
                ResetT();
            end
        end 
    end
end

endmodule
