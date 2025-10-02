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


// TODO: ALUFlags Are updated inconsistently, try to find a logic behind all of this erratic unprofessional  @#()!$*

// TODO: WRITE operations use MuxCSel and it goes from MSB to LSB: {M[AR], M[AR+1], M[AR+2], M[AR+3]} <= ALUOut
//       READ operations use DR and it goes from LSB to MSB: DR[31:0] <= {M[AR], M[AR+1], M[AR+2], M[AR+3]}


// Special Attention needs to be paid to operations which work with MuxCOut or DROut
/*
    if AR INC: DR_FunSel = 2'd2;
    if SP DEC: MuxCSel = 2'd0, 2'd1, 2'd2, 2'd3; // Consecutively
*/

// TODO: If FunSel is changed So must RegSel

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
if (Opcode == 6'h00 || ((Opcode == 6'h01) && ~Z) || ((Opcode == 6'h02) && Z)) begin
    if (T[3]) begin // PC <= IR[7:0] 
        DisableAll();
        MuxBSel = 2'd3;
        ARF_FunSel = 2'd2;
        ARF_RegSel = 3'b100;
        ResetT();
    end
end else if (Opcode == 6'h07) begin // M[SP] <= PC, SP <= SP - 1, PC <= IR[7:0] (16-bit), // TODO: Regroup OPs WARNING: this updates SP even at the last operation
    if (T[3]) begin
        DisableAll();
        //Instruction: M[SP] <-  PC[7:0], SP <-  SP - 1, PC <-  VALUE (16 bit)
        //T2: M[SP] <- pc[0:7], SP <- SP -1
        Mem_WR = 1'b1; // write 1 read 0 we need to write
        Mem_CS = 1'b0; // enable memory
        ALU_FunSel = 5'b10000; // select 32 bit from A
        ALU_WF = 1;
        MuxCSel = 2'b00;//ALU[0:7]
        ARF_RegSel = 3'b010; // sp select
        ARF_OutDSel = 2'b01; // select sp to be output of(memory address input)
        ARF_OutCSel = 2'b00; // select pc so it will go to mux d
        ARF_FunSel = 2'b00; //decrment
        MuxDSel = 1'b1; // ARF out(pc)
    end else if (T[4]) begin
        DisableAll();
        //T3:M[sp] <- pc[15:8], sp <- sp -1
        Mem_WR = 1'b1; // write 1 read 0 we need to write on memory
        Mem_CS = 1'b0; // enable memory
        ALU_FunSel = 5'b10000; // select 16 bit from A
        ALU_WF = 1'b1;
        MuxCSel = 2'b01;//ALU[0:7]
        ARF_RegSel = 3'b010; // sp select
        ARF_OutDSel = 2'b01; // select sp to be output of
        ARF_OutCSel = 2'b00; // select pc so it will go to mux d
        ARF_FunSel = 2'b00; //decrment
        MuxDSel = 1;
    end else if (T[5]) begin
        DisableAll();
        ARF_FunSel = 2'b10; //load
        ARF_RegSel = 3'b100; // pc enable
        MuxBSel = 2'b11; // IR[0:7] value
        ResetT(); //reset sequence counter      
    end
end else if (Opcode == 6'h08) begin // SP <= SP + 1, PC <= M[SP] (16-bit), // WARNING: this updates SP even at the last operation
    if (T[3]) begin
        DisableAll();
        // SP <= SP + 1
        ARF_FunSel = 2'd1;
        ARF_RegSel = 3'b010;

        // DR[7:0] <= M[SP]
        ARF_OutDSel = 2'd1;
        Mem_CS = 0; Mem_WR = 0;
        DR_E = 1; DR_FunSel = 2'd1;
    end else if (T[4]) begin
        DR_FunSel = 2'd2;
    end else if (T[5]) begin
        DisableAll();
        // PC <= DR
        MuxBSel = 2'd2;
        ARF_FunSel = 2'd2;
        ARF_RegSel = 3'b100;
        ResetT();
    end
end else if (Opcode == 6'h21) begin // DR <= M[AR] (16-bit)
    if (T[3]) begin
        // DR[7:0] <= M[AR]
        DisableAll();
        ARF_OutDSel = 2'd2;
        Mem_CS = 0; Mem_WR = 0;
        DR_E = 1; DR_FunSel = 2'd1;

        // AR <= AR + 1
        ARF_FunSel = 2'd1;
        ARF_RegSel = 3'b001;
    end else if (T[4]) begin
        // DR[15:0] <= M[AR], M[AR+1]
        DR_FunSel = 2'd2;

        // No INC AR
        ARF_RegSel = 3'b000;
        ResetT();
    end 
end else if (Opcode == 6'h22) begin // DR <= M[AR] (32-bit)
    if (T[3]) begin
        // DR[7:0] <= M[AR]
        DisableAll();
        ARF_OutDSel = 2'd2;
        Mem_CS = 0; Mem_WR = 0;
        DR_E = 1; DR_FunSel = 2'd1;

        // AR <= AR + 1
        ARF_FunSel = 2'd1;
        ARF_RegSel = 3'b001;
    end else if (T[4]) begin
        // DR[15:0] <= M[AR], M[AR+1]
        DR_FunSel = 2'd2;

        // INC AR
    end else if (T[5]) begin 
    end else if (T[6]) begin
        ARF_RegSel = 3'b000;
        ResetT();
    end
end


// Green Ones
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
    if (T[3]) begin
        DisableAll();
        // DR[7:0] <= M[AR]
        ARF_OutDSel = 2'd2;
        Mem_CS = 0; Mem_WR = 0;
        DR_E = 1; DR_FunSel = 2'd1;

        // AR <= AR + 1
        ARF_FunSel = 2'd1;
        ARF_RegSel = 3'b001;
    end else if (T[4]) begin
        // DR[15:0] <= M[AR], M[AR+1]
        DR_FunSel = 2'd2;

        // No INC AR
        ARF_RegSel = 3'b000;
    end else if (T[5]) begin // DestReg <= DR
        DisableAll();
        SaveDRToDestReg(DestReg);
        ResetT();
    end
end else if (Opcode == 6'h1C) begin // DestReg <= M[AR] (32-bit)
    if (T[3]) begin
        DisableAll();
        // DR[7:0] <= M[AR]
        ARF_OutDSel = 2'd2;
        Mem_CS = 0; Mem_WR = 0;
        DR_E = 1; DR_FunSel = 2'd1;

        // AR <= AR + 1
        ARF_FunSel = 2'd1;
        ARF_RegSel = 3'b001;
    end else if (T[4]) begin
        // DR[15:0] <= M[AR], M[AR+1]
        DR_FunSel = 2'd2;
    end else if (T[5]) begin
        DR_FunSel = 2'd2;
    end else if (T[6]) begin
        ARF_RegSel = 3'b000; // No INC AR
    end else if (T[7]) begin // DestReg <= DR
        DisableAll();
        SaveDRToDestReg(DestReg);
        ResetT();
    end
end else if (Opcode == 6'h1D) begin // M[AR] <= SrcReg1 (32 and 16-bit)
    if (SrcReg1[2]) begin // From RF
        if (T[3]) begin
            DisableAll();
            // M[AR] <= SrcReg1[31:24]
            DriveALUWithReg(SrcReg1);
            MuxCSel = 2'd3; // [31:24]
            Mem_CS = 0; Mem_WR = 1;
            ARF_OutDSel = 2'd2; 
            // AR <= AR+1
            ARF_FunSel = 2'd1;
            ARF_RegSel = 3'b001;
        end else if (T[4]) begin
            MuxCSel = 2'd2; // [23:16]
        end else if (T[5]) begin
            MuxCSel = 2'd1; // [15:8]
        end else if (T[6]) begin
            MuxCSel = 2'd0;
            ARF_RegSel = 3'b000; // No INC AR
            ResetT();
        end 
    end else begin // FROM ARF
        if (T[3]) begin
            DisableAll();
            // M[AR] <= SrcReg1[31:24]
            DriveALUWithReg(SrcReg1);
            MuxCSel = 2'd1; // [15:8]
            Mem_CS = 0; Mem_WR = 1;
            ARF_OutDSel = 2'd2; 
            // AR <= AR+1
            ARF_FunSel = 2'd1;
            ARF_RegSel = 3'b001;
        end else if (T[4]) begin
            MuxCSel = 2'd0; // [7:0]
            ARF_RegSel = 3'b000; // No INC AR
            ResetT();
        end
    end
end else if (Opcode == 6'h23) begin // DestReg <= DR
    if (T[3]) begin
        DisableAll();
        SaveDRToDestReg(DestReg);
        ResetT();
    end
end


// Red Ones
if (Opcode == 6'h03) begin // SP <= SP+1, RegSel <= M[SP] (16-bit)
    if (T[3]) begin
        DisableAll();
        // SP <= SP + 1
        ARF_FunSel = 2'd1;
        ARF_RegSel = 3'b010;

        // DR[7:0] <= M[SP]
        ARF_OutDSel = 2'd1;
        Mem_CS = 0; Mem_WR = 0;
        DR_E = 1; DR_FunSel = 2'd1;
    end else if (T[4]) begin
        // No INC SP
        ARF_RegSel = 3'b000;

        // DR[15:0] <= M[SP], M[SP+1]
        DR_FunSel = 2'd2;
    end else if (T[5]) begin // RegSel <= DR
        DisableAll();
        SaveDRToDestReg({1'b1, RegSel});
        ResetT();
    end
end else if (Opcode == 6'h04) begin // M[SP] <= RegSel, SP <= SP - 1 (16-bit)
    if (T[3]) begin
        DisableAll();
        // M[SP] <= RegSel[7:0]
        // // Mem.I = RegSel[7:0]
        DriveALUWithReg({1'b1, RegSel}); // ALUOut = RegSel
        MuxCSel = 2'd0;
        // // Mem.Address = SP
        ARF_OutDSel = 2'd1;
        // // Write Mem
        Mem_CS = 0; Mem_WR = 1;

        // SP <= SP - 1
        ARF_FunSel = 2'd0;
        ARF_RegSel = 3'b010;
    end else if (T[4]) begin
        MuxCSel = 2'd1; // RegSel[15:8]

        // No DEC SP
        ARF_RegSel = 3'b000;
        ResetT();
    end
end else if (Opcode == 6'h05) begin // SP <= SP + 1, RegSel <= M[SP] (32-bit)
    if (T[3]) begin
        DisableAll();
        // SP <= SP + 1
        ARF_FunSel = 2'd1;
        ARF_RegSel = 3'b010;

        // DR[7:0] <= M[SP]
        ARF_OutDSel = 2'd1;
        Mem_CS = 0; Mem_WR = 0;
        DR_E = 1; DR_FunSel = 2'd1;
    end else if (T[4]) begin
        // DR[15:0] <= M[SP], M[SP+1]
        DR_FunSel = 2'd2;
    end else if (T[5]) begin
    end else if (T[6]) begin
        ARF_RegSel = 3'b000; // No INC SP
    end else if (T[7]) begin // RegSel <= DR
        DisableAll();
        SaveDRToDestReg({1'b1, RegSel});
        ResetT();
    end
end else if (Opcode == 6'h06) begin // M[SP] <= RegSel, SP <= SP - 1 (32-bit)
    if (T[3]) begin
        DisableAll();
        // M[SP] <= RegSel[7:0]
        // // Mem.I = RegSel[7:0]
        DriveALUWithReg({1'b1, RegSel}); // ALUOut = RegSel
        MuxCSel = 2'd0;
        // // Mem.Address = SP
        ARF_OutDSel = 2'd1;
        // // Write Mem
        Mem_CS = 0; Mem_WR = 1;

        // SP <= SP - 1
        ARF_FunSel = 2'd0;
        ARF_RegSel = 3'b010;
    end else if (T[4]) begin
        MuxCSel = 2'd1;
    end else if (T[5]) begin
        MuxCSel = 2'd2;
    end
    else if (T[6]) begin
        MuxCSel = 2'd3; // RegSel[15:8]

        // No DEC SP
        ARF_RegSel = 3'b000;
        ResetT();
    end
end else if (Opcode == 6'h19) begin // RegSel[7:0] <= IR[7:0], IF errors then recheck h1A
    if (T[3]) begin
        DisableAll();
        SaveIRToDestReg({1'b1, RegSel}); 

        // Update the flags
        RF_OutASel = {1'd0, RegSel}; MuxDSel = 1'b0;
        ALU_WF = 1; ALU_FunSel = 5'b10000;
        ResetT();
    end
end else if (Opcode == 6'h1A) begin // RegSel <= {RegSel[23:0], IR[7:0]}
    if (T[3]) begin
        DisableAll();
        SaveIRToDestReg({1'b1, RegSel});
        RF_FunSel = 3'd6; // Overrides SaveIRToDestReg's load operation to SHIFT LOAD IR
        ResetT();
    end
end else if (Opcode == 6'h1E) begin // RegSel <= M[ADDRESS] (16-bit) TODO: Address is IR or AR? HERE IR
    if (T[3]) begin // AR <= IR[7:0]
        DisableAll();
        MuxBSel = 2'd3;
        ARF_FunSel = 2'd2;
        ARF_RegSel = 3'b001;
    end else if (T[4]) begin // DR <= M[AR], AR <= AR + 1
        DisableAll();
        // DR[7:0] <= M[AR]
        ARF_OutDSel = 2'd2;
        Mem_CS = 0; Mem_WR = 0;
        DR_E = 1; DR_FunSel = 2'd1;
        // AR <= AR + 1
        ARF_FunSel = 2'd1;
        ARF_RegSel = 3'b001;
    end else if (T[5]) begin
        // DR[15:0] <= {M[AR], M[AR+1]}
        DR_FunSel = 2'd2;
        // No INC AR
        ARF_RegSel = 3'b000;
    end else if (T[6]) begin
        DisableAll();
        SaveDRToDestReg({1'b1, RegSel});
        ResetT();
    end
end else if (Opcode == 6'h1F) begin // RegSel <= M[IR] (32-bit)
    if (T[3]) begin // AR <= IR[7:0]
        DisableAll();
        MuxBSel = 2'd3;
        ARF_FunSel = 2'd2;
        ARF_RegSel = 3'b001;
    end else if (T[4]) begin // DR <= M[AR], AR <= AR + 1, 
        DisableAll(); 
        // DR[7:0] <= M[AR]
        ARF_OutDSel = 2'd2;
        Mem_CS = 0; Mem_WR = 0;
        DR_E = 1; DR_FunSel = 2'd1;
        // AR <= AR + 1
        ARF_FunSel = 2'd1;
        ARF_RegSel = 3'b001;
    end else if (T[5]) begin // 15-0
        DR_FunSel = 2'd2;
    end else if (T[6]) begin // 23-0
    end else if (T[7]) begin // 31-0
        // No INC AR
        ARF_RegSel = 3'b000;
    end else if (T[8]) begin
        DisableAll();
        SaveDRToDestReg({1'b1, RegSel});
        ResetT();
    end
end else if (Opcode == 6'h20) begin // M[IR] <= RegSel (32-bit)
    if (T[3]) begin // AR <= IR[7:0]
        DisableAll();
        MuxBSel = 2'd3;
        ARF_FunSel = 2'd2;
        ARF_RegSel = 3'b001;
    end else if (T[4]) begin  // 7:0
        DisableAll();
        // ALUOut = RegSel[7:0]
        DriveALUWithReg({1'b1, RegSel});
        MuxCSel = 2'd3;

        // M[AR] <= RegSel[7:0]
        ARF_OutDSel = 2'd2;
        Mem_CS = 0; Mem_WR = 1;
        
        // AR <= AR + 1
        ARF_FunSel = 2'd1;
        ARF_RegSel = 3'b001;
    end else if (T[5]) begin // 15:8
        // ALUOut = RegSel[15:8]
        MuxCSel = 2'd2;
    end else if (T[6]) begin
        MuxCSel = 2'd1;
    end else if (T[7]) begin
        MuxCSel = 2'd0;
        // No INC AR
        ARF_RegSel = 3'b000;
        ResetT();
    end
end else if (Opcode == 6'h24) begin // M[AR+IR] <= RegSel (32-bit)
    if (T[3]) begin // Save IR to S3
        DisableAll();
        MuxASel = 2'd3;
        RF_ScrSel = 4'b0010;
        RF_FunSel = 3'd2;
    end else if (T[4]) begin // AR <= AR + IR // TODO: ALU_WF ?= 1?
        DisableAll();
        // ALU.B = S3 (IR)
        RF_OutBSel = 3'd6;
        // ALU.A = AR
        ARF_OutCSel = 2'd2; MuxDSel = 1'd1;
        // ALUOut = AR + IR
        ALU_FunSel = 5'b10100;
        // AR <= ALUOut
        MuxBSel = 2'd0;
        ARF_FunSel = 2'd2;
        ARF_RegSel = 3'b001;
    end else if (T[5]) begin // 7:0
        DisableAll();
        // ALUOut = RegSel
        DriveALUWithReg({1'b1, RegSel});
        // RegSel[31:24]
        MuxCSel = 2'd3;
        // M[AR+IR] <= RegSel[7:0]
        ARF_OutDSel = 2'd2;
        Mem_CS = 0; Mem_WR = 1;
        // AR <= AR + 1
        ARF_FunSel = 2'd1;
        ARF_RegSel = 3'b001;
    end else if (T[6]) begin // 23:16
        MuxCSel = 2'd2;
    end else if (T[7]) begin // 15:8
        MuxCSel = 2'd1; 
    end else if (T[8]) begin // 7:0
        MuxCSel = 2'd0;
        // No INC AR
        ARF_RegSel = 3'b000;
        ResetT();
    end
end
end
endmodule