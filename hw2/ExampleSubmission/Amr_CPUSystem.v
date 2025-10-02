`timescale 1ns / 1ps
module CPUSystem (
    input wire Clock,
    input wire Reset,
    output reg [11:0] T
);

// Control signals for the various components
wire I;

// Registers to control RF output and functions
reg [3:0] RF_RegSel;
reg [3:0] RF_ScrSel;
reg [2:0] RF_Fun_Sel;
reg [2:0] RF_Out_B_Sel;
reg [2:0] RF_Out_A_Sel;

// Registers to control MUXes
reg [1:0] Mux_A_Sel;
reg [1:0] Mux_B_Sel;
reg [1:0] Mux_C_Sel;
reg Mux_D_Sel;

// Registers for ALU and Flags
reg [4:0] FunSel;
reg ALU_WF;
reg z;

// Registers to control DR
reg DR_E;
reg [1:0] DR_FunSel;

// Registers to control IR
reg IR_L_H;
reg IR_Write;

// Registers to control ARF
reg [2:0] ARF_RegSel;
reg [1:0] ARF_FunSel;
reg [1:0] OutDSel;
reg [1:0] OutCSel;

// Registers to control memory
reg Mem_WR;
reg Mem_CS;

// Reset signal for the T counter
reg T_Reset;

// Required registers for decoding parts
reg [5:0] Opcode;
reg [1:0] RegSel;
reg [7:0] Address;
reg [2:0] DestReg;
reg [2:0] SrcReg1;
reg [2:0] SrcReg2;

// Tasks for state initialization
task automatic reset_state;
begin
    T = 0;
    RF_RegSel = 4'b1111;
    RF_ScrSel = 4'b1111;
    ARF_RegSel = 3'b111;
    // The following lines assume ALUSys is instantiated.
    // In a real design, this would be handled within the ALUSys.
    // ALUSys.RF.R1.Q = 32'h0;
    // ...
    // ALUSys.ARF.PC.Q = 16'h0;
    // ...
    Mem_CS = 1'b1;
end
endtask

// Task to disable all control signals
task automatic disable_signals;
begin
    // Default values for all control signals
    RF_RegSel   = 4'b0000;
    RF_ScrSel   = 4'b0000;
    RF_Fun_Sel  = 3'b000;
    RF_Out_B_Sel= 3'b000;
    RF_Out_A_Sel= 3'b000;
    Mux_A_Sel   = 2'd0;
    Mux_B_Sel   = 2'd0;
    Mux_C_Sel   = 2'd0;
    Mux_D_Sel   = 1'b0;
    FunSel      = 5'b00000;
    ALU_WF      = 1'b0;
    DR_E        = 1'b0;
    DR_FunSel   = 2'd0;
    IR_L_H      = 1'b0;
    IR_Write    = 1'b0;
    ARF_RegSel  = 3'b000;
    ARF_FunSel  = 2'd0;
    OutDSel     = 2'd0;
    OutCSel     = 2'd0;
    Mem_WR      = 1'b1; // Default to read
    Mem_CS      = 1'b1; // Default to inactive
    T_Reset     = 1'b0;
end
endtask

// Instantiate the ArithmeticLogicUnitSystem
ArithmeticLogicUnitSystem ALUSys(
    .RF_OutASel(RF_Out_A_Sel), .RF_OutBSel(RF_Out_B_Sel),
    .RF_FunSel(RF_Fun_Sel), .RF_RegSel(RF_RegSel), .RF_ScrSel(RF_ScrSel),
    .ALU_FunSel(FunSel), .ALU_WF(ALU_WF), .ARF_OutCSel(OutCSel),
    .ARF_OutDSel(OutDSel), .ARF_FunSel(ARF_FunSel), .ARF_RegSel(ARF_RegSel),
    .IR_LH(IR_L_H), .IR_Write(IR_Write), .Mem_WR(Mem_WR), .Mem_CS(Mem_CS),
    .MuxASel(Mux_A_Sel), .MuxBSel(Mux_B_Sel), .MuxCSel(Mux_C_Sel),
    .Clock(Clock), .DR_FunSel(DR_FunSel), .DR_E(DR_E),
    .MuxDSel(Mux_D_Sel)
);

// Sequential logic for state machine counter
always @(posedge Clock or negedge Reset) begin
    if (!Reset) begin
        T <= 12'h000; // Reset to state 0
    end else begin
        if (T_Reset) begin
            T <= 12'h000; // Reset to state 0
        end else begin
            T <= T + 1; // Increment T on each clock cycle
        end
    end
end

// Combinational logic for control signals
always @(*) begin
    // Disable all signals by default
    disable_signals();

    // Decode instruction fields
    z = ALUSys.ALU.FlagsOut[3];
    Opcode  = ALUSys.IR.IROut[15:10];
    DestReg = ALUSys.IR.IROut[9:7];
    SrcReg1 = ALUSys.IR.IROut[6:4];
    SrcReg2 = ALUSys.IR.IROut[3:1];
    RegSel  = ALUSys.IR.IROut[9:8];
    Address = ALUSys.IR.IROut[7:0];

    // Main state machine
    case (T)
        // Fetch cycle T=0
        12'h000: begin
            // IR(0-7) <- M[PC], PC -> PC + 1
            ARF_RegSel = 3'b100; // Enable PC
            Mem_WR = 1'b0;       // Read from memory
            Mem_CS = 1'b0;       // Enable memory
            IR_L_H = 1'b0;       // Select LSB IR
            IR_Write = 1'b1;     // Enable write in IR
            OutDSel = 2'd0;     // Select PC for memory address
            ARF_FunSel = 2'd1;  // Increment PC by 1
        end

        // Fetch cycle T=1
        12'h001: begin
            // IR(8-15) <- M[PC], PC -> PC + 1
            ARF_RegSel = 3'b100; // Enable PC
            Mem_WR = 1'b0;       // Read from memory
            Mem_CS = 1'b0;       // Enable memory
            IR_L_H = 1'b1;       // Select MSB IR
            IR_Write = 1'b1;     // Enable write in IR
            OutDSel = 2'd0;     // Select PC for memory address
            ARF_FunSel = 2'd1;  // Increment PC by 1
        end

        // Decode and Execute Start cycle T=2
        12'h002: begin
            case (Opcode)
                6'h00: begin // PC <-  VALUE
                    ARF_FunSel = 2'd2;
                    ARF_RegSel = 3'b100;
                    Mux_B_Sel = 2'd3;
                    T_Reset = 1'b1;
                end
                6'h01: begin // IF Z=0 THEN PC <-  VALUE
                    if (z == 1'b0) begin
                        ARF_FunSel = 2'd2;
                        ARF_RegSel = 3'b100;
                        Mux_B_Sel = 2'd3;
                    end
                    T_Reset = 1'b1;
                end
                6'h02: begin // IF Z=1 THEN PC <- VALUE
                    if (z == 1'b1) begin
                        ARF_FunSel = 2'd2;
                        ARF_RegSel = 3'b100;
                        Mux_B_Sel = 2'd3;
                    end
                    T_Reset = 1'b1;
                end
                6'h03, 6'h05: begin // PUSH 16/32-bit
                    ARF_FunSel = 2'd1;
                    ARF_RegSel = 3'b010;
                end
                6'h04, 6'h06: begin // POP 16/32-bit
                    Mem_WR = 1'b1;
                    Mem_CS = 1'b0;
                    ALU_WF = 1;
                    case (RegSel)
                        2'd0: RF_Out_B_Sel = 3'b000;
                        2'd1: RF_Out_B_Sel = 3'b001;
                        2'd2: RF_Out_B_Sel = 3'b010;
                        2'd3: RF_Out_B_Sel = 3'b011;
                    endcase
                    FunSel = 5'b10001;
                    Mux_C_Sel = 2'd0;
                    ARF_RegSel = 3'b010;
                    OutDSel = 2'd1;
                    ARF_FunSel = 2'd0;
                end
                6'h07: begin // PUSH PC
                    Mem_WR = 1'b1;
                    Mem_CS = 1'b0;
                    FunSel = 5'b10000;
                    ALU_WF = 1;
                    Mux_C_Sel = 2'd0;
                    ARF_RegSel = 3'b010;
                    OutDSel = 2'd1;
                    OutCSel = 2'd0;
                    ARF_FunSel = 2'd0;
                    Mux_D_Sel = 1'b1;
                end
                6'h08: begin // POP PC
                    ARF_FunSel = 2'd1;
                    ARF_RegSel = 3'b010;
                end
                6'h09, 6'h0A, 6'h18: begin // MOV, INC, DEC, etc.
                    ALU_WF = 1'b1;
                    RF_Out_A_Sel = {1'b0, SrcReg1[1:0]};
                    OutCSel = SrcReg1[1:0];
                    FunSel = 5'b10000;
                    Mux_A_Sel = 2'd0;
                    Mux_B_Sel = 2'd0;
                    Mux_D_Sel = ~SrcReg1[2];
                    if (DestReg[2] == 1) begin
                        RF_Fun_Sel = 3'b010;
                        case (DestReg[1:0])
                            2'd0: RF_RegSel = 4'b1000;
                            2'd1: RF_RegSel = 4'b0100;
                            2'd2: RF_RegSel = 4'b0010;
                            2'd3: RF_RegSel = 4'b0001;
                        endcase
                    end else begin
                        ARF_FunSel = 2'd2;
                        case (DestReg[1:0])
                            2'd0: ARF_RegSel = 3'b100;
                            2'd1: ARF_RegSel = 3'b010;
                            2'd2: ARF_RegSel = 3'b001;
                            2'd3: ARF_RegSel = 3'b001;
                        endcase
                    end
                    T_Reset = (Opcode == 6'h18);
                end
                6'h0B, 6'h0C, 6'h0D, 6'h0E, 6'h0F, 6'h10: begin // Shifts/NOT
                    ALU_WF = 1'b1;
                    RF_Out_A_Sel = {1'b0, SrcReg1[1:0]};
                    OutCSel = SrcReg1[1:0];
                    if (Opcode == 6'h0B) FunSel = 5'b11011;
                    else if (Opcode == 6'h0C) FunSel = 5'b11100;
                    else if (Opcode == 6'h0D) FunSel = 5'b11101;
                    else if (Opcode == 6'h0E) FunSel = 5'b11110;
                    else if (Opcode == 6'h0F) FunSel = 5'b11111;
                    else FunSel = 5'b10010;
                    Mux_A_Sel = 2'd0;
                    Mux_B_Sel = 2'd0;
                    Mux_D_Sel = ~SrcReg1[2];
                    if (DestReg[2] == 1) begin
                        RF_Fun_Sel = 3'b010;
                        case (DestReg[1:0])
                            2'd0: RF_RegSel = 4'b1000;
                            2'd1: RF_RegSel = 4'b0100;
                            2'd2: RF_RegSel = 4'b0010;
                            2'd3: RF_RegSel = 4'b0001;
                        endcase
                    end else begin
                        ARF_FunSel = 2'd2;
                        case (DestReg[1:0])
                            2'd0: ARF_RegSel = 3'b100;
                            2'd1: ARF_RegSel = 3'b010;
                            2'd2: ARF_RegSel = 3'b001;
                            2'd3: ARF_RegSel = 3'b001;
                        endcase
                    end
                    T_Reset = 1'b1;
                end
                6'h11, 6'h12, 6'h13, 6'h14, 6'h15, 6'h16, 6'h17: begin // Two-source ops
                    RF_ScrSel = 4'b1000;
                    FunSel = 5'b10000;
                    ALU_WF = 1'b1;
                    RF_Fun_Sel = 3'b010;
                    if (SrcReg2[2]) begin
                        RF_Out_A_Sel = {1'b0, SrcReg2[1:0]};
                        Mux_D_Sel = 1'b0;
                        Mux_A_Sel = 2'd0;
                    end else begin
                        OutCSel = SrcReg2[1:0];
                        Mux_D_Sel = 1'b1;
                        Mux_A_Sel = 2'd0;
                    end
                end
                6'h19, 6'h1A: begin // Immediate Load
                    Mux_A_Sel = 2'd3;
                    case (RegSel)
                        2'd0: RF_RegSel = 4'b1000;
                        2'd1: RF_RegSel = 4'b0100;
                        2'd2: RF_RegSel = 4'b0010;
                        2'd3: RF_RegSel = 4'b0001;
                    endcase
                    if (Opcode == 6'h19) RF_Fun_Sel = 3'b010;
                    else RF_Fun_Sel = 3'b110;
                end
                6'h1B, 6'h1C: begin // LOAD from M[AR]
                    Mem_WR = 1'b0;
                    Mem_CS = 1'b0;
                    DR_E = 1'b1;
                    DR_FunSel = 2'd1;
                    ARF_FunSel = 2'd1;
                    ARF_RegSel = 3'b001;
                    OutDSel = 2'd3;
                end
                6'h1E, 6'h1F: begin // LOAD from M[ADDR]
                    ARF_FunSel = 2'd2;
                    ARF_RegSel = 3'b001;
                    Mux_B_Sel = 2'd3;
                end
                6'h1D: begin // STORE to M[AR]
                    Mux_C_Sel = 2'd3;
                    ALU_WF = 1'b1;
                    Mem_WR = 1'b1;
                    Mem_CS = 1'b0;
                    ARF_FunSel = 2'd1;
                    ARF_RegSel = 3'b001;
                    OutDSel = 2'd3;
                    RF_Out_A_Sel = {1'b0, SrcReg1[1:0]};
                    OutCSel = SrcReg1[1:0];
                    Mux_D_Sel = ~SrcReg1[2];
                    FunSel = 5'b10000;
                end
                6'h20: begin // STORE 32-bit (T2)
                    ARF_RegSel = 3'b001;
                    ARF_FunSel = 2'd2;
                    Mux_B_Sel = 2'd3;
                end
                6'h21, 6'h22: begin // LOAD 16/32-bit (T2)
                    ARF_RegSel = 3'b001;
                    OutDSel = 2'd3;
                    Mem_WR = 1'b0;
                    Mem_CS = 1'b0;
                    DR_E = 1'b1;
                    DR_FunSel = 2'd1;
                    ARF_FunSel = 2'd1;
                end
                6'h23: begin // MOV from DR
                    Mux_A_Sel = 2'd2;
                    Mux_B_Sel = 2'd2;
                    if (DestReg[2] == 1) begin
                        RF_Fun_Sel = 3'b010;
                        case (DestReg[1:0])
                            2'd0: RF_RegSel = 4'b1000;
                            2'd1: RF_RegSel = 4'b0100;
                            2'd2: RF_RegSel = 4'b0010;
                            2'd3: RF_RegSel = 4'b0001;
                        endcase
                    end else begin
                        ARF_FunSel = 2'd2;
                        case (DestReg[1:0])
                            2'd0: ARF_RegSel = 3'b100;
                            2'd1: ARF_RegSel = 3'b010;
                            2'd2: ARF_RegSel = 3'b001;
                            2'd3: ARF_RegSel = 3'b001;
                        endcase
                    end
                    T_Reset = 1'b1;
                end
                6'h24: begin // STORE with OFFSET (T2)
                    Mux_A_Sel = 2'd3;
                    RF_ScrSel = 4'b1000;
                    RF_Fun_Sel = 3'b010;
                end
            endcase
        end // T=2

        // Execute cycle T=3
        12'h003: begin
            case (Opcode)
                6'h03, 6'h05: begin // PUSH, DR load 8-bit
                    Mem_WR = 1'b0;
                    Mem_CS = 1'b0;
                    DR_E = 1'b1;
                    DR_FunSel = 2'd1;
                    ARF_FunSel = 2'd1;
                    ARF_RegSel = 3'b010;
                    OutDSel = 2'd1;
                end
                6'h04, 6'h06: begin // POP, Mem Write 8-bit
                    Mem_WR = 1'b1;
                    Mem_CS = 1'b0;
                    case (RegSel)
                        2'd0: RF_Out_B_Sel = 3'b000;
                        2'd1: RF_Out_B_Sel = 3'b001;
                        2'd2: RF_Out_B_Sel = 3'b010;
                        2'd3: RF_Out_B_Sel = 3'b011;
                    endcase
                    FunSel = 5'b10001;
                    Mux_C_Sel = 2'd1;
                    ARF_RegSel = 3'b010;
                    OutDSel = 2'd1;
                    ARF_FunSel = 2'd0;
                    ALU_WF = 1'b1;
                    if (Opcode == 6'h04) T_Reset = 1'b1;
                end
                6'h07: begin // PUSH PC, Mem Write 8-bit
                    Mem_WR = 1'b1;
                    Mem_CS = 1'b0;
                    FunSel = 5'b10000;
                    ALU_WF = 1'b1;
                    Mux_C_Sel = 2'd1;
                    ARF_RegSel = 3'b010;
                    OutDSel = 2'd1;
                    OutCSel = 2'd0;
                    ARF_FunSel = 2'd0;
                    Mux_D_Sel = 1;
                end
                6'h08: begin // POP PC, DR load 8-bit
                    Mem_WR = 1'b0;
                    Mem_CS = 1'b0;
                    OutDSel = 2'd1;
                    ARF_FunSel = 2'd1;
                    ARF_RegSel = 3'b010;
                    DR_E = 1'b1;
                    DR_FunSel = 2'd1;
                end
                6'h09: begin // INC
                    if (DestReg[2] == 1) begin
                        RF_Fun_Sel = 3'b001;
                        case (DestReg[1:0])
                            2'd0: RF_RegSel = 4'b1000;
                            2'd1: RF_RegSel = 4'b0100;
                            2'd2: RF_RegSel = 4'b0010;
                            2'd3: RF_RegSel = 4'b0001;
                        endcase
                    end else begin
                        ARF_FunSel = 2'd1;
                        case (DestReg[1:0])
                            2'd0: ARF_RegSel = 3'b100;
                            2'd1: ARF_RegSel = 3'b010;
                            2'd2: ARF_RegSel = 3'b001;
                            2'd3: ARF_RegSel = 3'b001;
                        endcase
                    end
                end
                6'h0A: begin // DEC
                    if (DestReg[2] == 1) begin
                        RF_Fun_Sel = 3'b000;
                        case (DestReg[1:0])
                            2'd0: RF_RegSel = 4'b1000;
                            2'd1: RF_RegSel = 4'b0100;
                            2'd2: RF_RegSel = 4'b0010;
                            2'd3: RF_RegSel = 4'b0001;
                        endcase
                    end else begin
                        ARF_FunSel = 2'd0;
                        case (DestReg[1:0])
                            2'd0: ARF_RegSel = 3'b100;
                            2'd1: ARF_RegSel = 3'b010;
                            2'd2: ARF_RegSel = 3'b001;
                            2'd3: ARF_RegSel = 3'b001;
                        endcase
                    end
                end
                6'h11, 6'h12, 6'h13, 6'h14, 6'h15, 6'h16, 6'h17: begin // DSEG <- (SERG1 ,SERG2)
                    ALU_WF = 1'b1;
                    RF_Out_B_Sel = 3'b100;
                    RF_Out_A_Sel = {1'b0, SrcReg1[1:0]};
                    OutCSel = SrcReg1[1:0];
                    if (Opcode == 6'h11) FunSel = 5'b10111;
                    else if (Opcode == 6'h12) FunSel = 5'b11000;
                    else if (Opcode == 6'h13) FunSel = 5'b11001;
                    else if (Opcode == 6'h14) FunSel = 5'b11010;
                    else if (Opcode == 6'h15) FunSel = 5'b10100;
                    else if (Opcode == 6'h16) FunSel = 5'b10101;
                    else FunSel = 5'b10110;
                    Mux_A_Sel = 2'd0;
                    Mux_B_Sel = 2'd0;
                    Mux_D_Sel = ~SrcReg1[2];
                    ARF_FunSel = 2'd2;
                    RF_Fun_Sel = 3'b010;
                    if (DestReg[2] == 1) begin
                        case (DestReg[1:0])
                            2'd0: RF_RegSel = 4'b1000;
                            2'd1: RF_RegSel = 4'b0100;
                            2'd2: RF_RegSel = 4'b0010;
                            2'd3: RF_RegSel = 4'b0001;
                        endcase
                    end else begin
                        case (DestReg[1:0])
                            2'd0: ARF_RegSel = 3'b100;
                            2'd1: ARF_RegSel = 3'b010;
                            2'd2: ARF_RegSel = 3'b001;
                            2'd3: ARF_RegSel = 3'b001;
                        endcase
                    end
                    T_Reset = 1'b1;
                end
                6'h1B, 6'h1C: begin // LOAD from M[AR]
                    Mem_WR = 1'b0;
                    Mem_CS = 1'b0;
                    DR_E = 1'b1;
                    DR_FunSel = 2'd2;
                    if (Opcode == 6'h1C) begin
                        ARF_FunSel = 2'd1;
                        ARF_RegSel = 3'b001;
                    end
                    OutDSel = 2'd3;
                end
                6'h19, 6'h1A: begin // Immediate Load
                    Mux_D_Sel = 0;
                    FunSel = 5'b10000;
                    ALU_WF = 1;
                    case (RegSel)
                        2'd0: RF_Out_A_Sel = 3'b000;
                        2'd1: RF_Out_A_Sel = 3'b001;
                        2'd2: RF_Out_A_Sel = 3'b010;
                        2'd3: RF_Out_A_Sel = 3'b011;
                    endcase
                    T_Reset = 1'b1;
                end
                6'h1D: begin // STORE to M[AR]
                    Mux_C_Sel = 2'd2;
                    Mem_WR = 1'b1;
                    Mem_CS = 1'b0;
                    ARF_FunSel = 2'd1;
                    ARF_RegSel = 3'b001;
                    OutDSel = 2'd3;
                    RF_Out_A_Sel = {1'b0, SrcReg1[1:0]};
                    OutCSel = SrcReg1[1:0];
                    Mux_D_Sel = ~SrcReg1[2];
                    FunSel = 5'b10000;
                    ALU_WF = 1'b1;
                end
                6'h1E, 6'h1F: begin // LOAD from M[ADDR]
                    Mem_WR = 1'b0;
                    Mem_CS = 1'b0;
                    DR_E = 1'b1;
                    DR_FunSel = 2'd1;
                    ARF_FunSel = 2'd1;
                    ARF_RegSel = 3'b001;
                    OutDSel = 2'd3;
                end
                6'h20: begin // STORE 32-bit (T3)
                    OutDSel = 2'd2;
                    Mem_WR = 1'b1;
                    Mem_CS = 1'b0;
                    case (RegSel)
                        2'd0: RF_Out_B_Sel = 3'b000;
                        2'd1: RF_Out_B_Sel = 3'b001;
                        2'd2: RF_Out_B_Sel = 3'b010;
                        2'd3: RF_Out_B_Sel = 3'b011;
                    endcase
                    FunSel = 5'b10001;
                    ALU_WF = 1'b1;
                    Mux_C_Sel = 2'd3;
                    ARF_RegSel = 3'b001;
                    ARF_FunSel = 2'd1;
                end
                6'h21, 6'h22: begin // LOAD 16/32-bit (T3)
                    ARF_RegSel = 3'b001;
                    OutDSel = 2'd3;
                    Mem_WR = 1'b0;
                    Mem_CS = 1'b0;
                    DR_E = 1'b1;
                    if (Opcode == 6'h22) begin
                        DR_FunSel = 2'd2;
                        ARF_FunSel = 2'd1;
                    end
                    if (Opcode == 6'h21) T_Reset = 1'b1;
                end
                6'h24: begin // STORE with OFFSET (T3)
                    ALU_WF = 1'b1;
                    RF_Out_B_Sel = 3'b100;
                    OutCSel = 2'd3;
                    FunSel = 5'b10100;
                    ALU_WF = 1'b1;
                    Mux_B_Sel = 2'd0;
                    Mux_D_Sel = 1'b1;
                    ARF_FunSel = 2'd2;
                    ARF_RegSel = 3'b001;
                end
            endcase
        end // T=3

        // Execute cycle T=4
        12'h004: begin
            case (Opcode)
                6'h03, 6'h05: begin
                    Mem_WR = 1'b0;
                    Mem_CS = 1'b0;
                    DR_E = 1'b1;
                    DR_FunSel = 2'd2;
                    if (Opcode == 6'h05) begin
                        ARF_FunSel = 2'd1;
                        ARF_RegSel = 3'b010;
                    end
                    OutDSel = 2'd1;
                end
                6'h06: begin
                    case (RegSel)
                        2'd0: RF_Out_B_Sel = 3'b000;
                        2'd1: RF_Out_B_Sel = 3'b001;
                        2'd2: RF_Out_B_Sel = 3'b010;
                        2'd3: RF_Out_B_Sel = 3'b011;
                    endcase
                    Mem_WR = 1'b1;
                    Mem_CS = 1'b0;
                    FunSel = 5'b10001;
                    ALU_WF = 1'b1;
                    Mux_C_Sel = 2'd2;
                    ARF_RegSel = 3'b010;
                    OutDSel = 2'd1;
                    ARF_FunSel = 2'd0;
                end
                6'h07: begin
                    ARF_FunSel = 2'd2;
                    ARF_RegSel = 3'b100;
                    Mux_B_Sel = 2'd3;
                    T_Reset = 1'b1;
                end
                6'h08: begin
                    Mem_WR = 1'b0;
                    Mem_CS = 1'b0;
                    OutDSel = 2'd1;
                    DR_E = 1'b1;
                    DR_FunSel = 2'd2;
                end
                6'h1B: begin
                    Mux_A_Sel = 2'd2;
                    Mux_B_Sel = 2'd2;
                    if (DestReg[2] == 1) begin
                        RF_Fun_Sel = 3'b010;
                        case (DestReg[1:0])
                            2'd0: RF_RegSel = 4'b1000;
                            2'd1: RF_RegSel = 4'b0100;
                            2'd2: RF_RegSel = 4'b0010;
                            2'd3: RF_RegSel = 4'b0001;
                        endcase
                    end else begin
                        ARF_FunSel = 2'd2;
                        case (DestReg[1:0])
                            2'd0: ARF_RegSel = 3'b100;
                            2'd1: ARF_RegSel = 3'b010;
                            2'd2: ARF_RegSel = 3'b001;
                            2'd3: ARF_RegSel = 3'b001;
                        endcase
                    end
                    T_Reset = 1'b1;
                end
                6'h1C: begin
                    Mem_WR = 1'b0;
                    Mem_CS = 1'b0;
                    DR_E = 1'b1;
                    DR_FunSel = 2'd2;
                    ARF_FunSel = 2'd1;
                    ARF_RegSel = 3'b001;
                    OutDSel = 2'd3;
                end
                6'h1D: begin
                    Mux_C_Sel = 2'd1;
                    Mem_WR = 1'b1;
                    Mem_CS = 1'b0;
                    ARF_FunSel = 2'd1;
                    ARF_RegSel = 3'b001;
                    OutDSel = 2'd3;
                    RF_Out_A_Sel = {1'b0, SrcReg1[1:0]};
                    OutCSel = SrcReg1[1:0];
                    Mux_D_Sel = ~SrcReg1[2];
                    FunSel = 5'b10000;
                    ALU_WF = 1'b1;
                end
                6'h1E, 6'h1F: begin
                    Mem_WR = 1'b0;
                    Mem_CS = 1'b0;
                    DR_E = 1'b1;
                    DR_FunSel = 2'd2;
                    if (Opcode == 6'h1F) begin
                        ARF_FunSel = 2'd1;
                        ARF_RegSel = 3'b001;
                    end
                end
                6'h20: begin
                    OutDSel = 2'd2;
                    Mem_WR = 1'b1;
                    Mem_CS = 1'b0;
                    case (RegSel)
                        2'd0: RF_Out_B_Sel = 3'b000;
                        2'd1: RF_Out_B_Sel = 3'b001;
                        2'd2: RF_Out_B_Sel = 3'b010;
                        2'd3: RF_Out_B_Sel = 3'b011;
                    endcase
                    FunSel = 5'b10001;
                    ALU_WF = 1'b1;
                    Mux_C_Sel = 2'd2;
                    ARF_RegSel = 3'b001;
                    ARF_FunSel = 2'd1;
                end
                6'h22: begin
                    ARF_RegSel = 3'b001;
                    OutDSel = 2'd3;
                    Mem_WR = 1'b0;
                    Mem_CS = 1'b0;
                    DR_E = 1'b1;
                    DR_FunSel = 2'd2;
                    ARF_FunSel = 2'd1;
                end
                6'h09, 6'h0A: begin
                    ALU_WF = 1'b1;
                    RF_Out_A_Sel = {1'b0, DestReg[1:0]};
                    OutCSel = DestReg[1:0];
                    FunSel = 5'b10000;
                    Mux_A_Sel = 2'd0;
                    Mux_B_Sel = 2'd0;
                    Mux_D_Sel = ~DestReg[2];
                    if (DestReg[2] == 1) begin
                        RF_Fun_Sel = 3'b010;
                        case (DestReg[1:0])
                            2'd0: RF_RegSel = 4'b1000;
                            2'd1: RF_RegSel = 4'b0100;
                            2'd2: RF_RegSel = 4'b0010;
                            2'd3: RF_RegSel = 4'b0001;
                        endcase
                    end else begin
                        ARF_FunSel = 2'd2;
                        case (DestReg[1:0])
                            2'd0: ARF_RegSel = 3'b100;
                            2'd1: ARF_RegSel = 3'b010;
                            2'd2: ARF_RegSel = 3'b001;
                            2'd3: ARF_RegSel = 3'b001;
                        endcase
                    end
                    T_Reset = 1'b1;
                end
                6'h24: begin
                    OutDSel = 2'd2;
                    Mem_WR = 1'b1;
                    Mem_CS = 1'b0;
                    ALU_WF = 1'b1;
                    case (RegSel)
                        2'd0: RF_Out_B_Sel = 3'b000;
                        2'd1: RF_Out_B_Sel = 3'b001;
                        2'd2: RF_Out_B_Sel = 3'b010;
                        2'd3: RF_Out_B_Sel = 3'b011;
                    endcase
                    FunSel = 5'b10001;
                    Mux_C_Sel = 2'd3;
                    ARF_RegSel = 3'b001;
                    ARF_FunSel = 2'd1;
                end
            endcase
        end // T=4

        // Execute cycle T=5
        12'h005: begin
            case (Opcode)
                6'h03: begin
                    Mux_A_Sel = 2'd2;
                    RF_Fun_Sel = 3'b010;
                    case (RegSel)
                        2'd0: RF_RegSel = 4'b1000;
                        2'd1: RF_RegSel = 4'b0100;
                        2'd2: RF_RegSel = 4'b0010;
                        2'd3: RF_RegSel = 4'b0001;
                    endcase
                    T_Reset = 1'b1;
                end
                6'h05: begin
                    Mem_WR = 1'b0;
                    Mem_CS = 1'b0;
                    DR_E = 1'b1;
                    DR_FunSel = 2'd2;
                    ARF_FunSel = 2'd1;
                    ARF_RegSel = 3'b010;
                    OutDSel = 2'd1;
                end
                6'h06: begin
                    case (RegSel)
                        2'd0: RF_Out_B_Sel = 3'b000;
                        2'd1: RF_Out_B_Sel = 3'b001;
                        2'd2: RF_Out_B_Sel = 3'b010;
                        2'd3: RF_Out_B_Sel = 3'b011;
                    endcase
                    Mem_WR = 1'b1;
                    Mem_CS = 1'b0;
                    FunSel = 5'b10001;
                    ALU_WF = 1'b1;
                    Mux_C_Sel = 2'd3;
                    ARF_RegSel = 3'b010;
                    OutDSel = 2'd1;
                    ARF_FunSel = 2'd0;
                    T_Reset = 1'b1;
                end
                6'h08: begin
                    ARF_RegSel = 3'b100;
                    ARF_FunSel = 2'd2;
                    Mux_B_Sel = 2'd2;
                    T_Reset = 1'b1;
                end
                6'h1C: begin
                    Mem_WR = 1'b0;
                    Mem_CS = 1'b0;
                    DR_E = 1'b1;
                    DR_FunSel = 2'd2;
                    OutDSel = 2'd3;
                end
                6'h1D: begin
                    Mux_C_Sel = 2'd0;
                    Mem_WR = 1'b1;
                    Mem_CS = 1'b0;
                    OutDSel = 2'd3;
                    RF_Out_A_Sel = {1'b0, SrcReg1[1:0]};
                    OutCSel = SrcReg1[1:0];
                    Mux_D_Sel = ~SrcReg1[2];
                    FunSel = 5'b10000;
                    ALU_WF = 1'b1;
                    T_Reset = 1'b1;
                end
                6'h1E: begin
                    Mux_A_Sel = 2'd2;
                    RF_Fun_Sel = 3'b010;
                    case (RegSel)
                        2'd0: RF_RegSel = 4'b1000;
                        2'd1: RF_RegSel = 4'b0100;
                        2'd2: RF_RegSel = 4'b0010;
                        2'd3: RF_RegSel = 4'b0001;
                    endcase
                    T_Reset = 1'b1;
                end
                6'h20: begin
                    OutDSel = 2'd2;
                    Mem_WR = 1'b1;
                    Mem_CS = 1'b0;
                    case (RegSel)
                        2'd0: RF_Out_B_Sel = 3'b000;
                        2'd1: RF_Out_B_Sel = 3'b001;
                        2'd2: RF_Out_B_Sel = 3'b010;
                        2'd3: RF_Out_B_Sel = 3'b011;
                    endcase
                    FunSel = 5'b10001;
                    ALU_WF = 1'b1;
                    Mux_C_Sel = 2'd1;
                    ARF_RegSel = 3'b001;
                    ARF_FunSel = 2'd1;
                end
                6'h1F: begin
                    Mem_WR = 1'b0;
                    Mem_CS = 1'b0;
                    DR_E = 1'b1;
                    DR_FunSel = 2'd2;
                    ARF_FunSel = 2'd1;
                    ARF_RegSel = 3'b001;
                    OutDSel = 2'd3;
                end
                6'h22: begin
                    OutDSel = 2'd3;
                    Mem_WR = 1'b0;
                    Mem_CS = 1'b0;
                    DR_E = 1'b1;
                    DR_FunSel = 2'd2;
                    T_Reset = 1'b1;
                end
                6'h24: begin
                    OutDSel = 2'd2;
                    Mem_WR = 1'b1;
                    Mem_CS = 1'b0;
                    ALU_WF = 1;
                    case (RegSel)
                        2'd0: RF_Out_B_Sel = 3'b000;
                        2'd1: RF_Out_B_Sel = 3'b001;
                        2'd2: RF_Out_B_Sel = 3'b010;
                        2'd3: RF_Out_B_Sel = 3'b011;
                    endcase
                    FunSel = 5'b10001;
                    Mux_C_Sel = 2'd2;
                    ARF_RegSel = 3'b001;
                    ARF_FunSel = 2'd1;
                end
            endcase
        end // T=5

        // Execute cycle T=6
        12'h006: begin
            case (Opcode)
                6'h05: begin
                    Mem_WR = 1'b0;
                    Mem_CS = 1'b0;
                    DR_E = 1'b1;
                    DR_FunSel = 2'd2;
                    OutDSel = 2'd1;
                end
                6'h1C: begin
                    Mux_A_Sel = 2'd2;
                    Mux_B_Sel = 2'd2;
                    if (DestReg[2] == 1) begin
                        RF_Fun_Sel = 3'b010;
                        case (DestReg[1:0])
                            2'd0: RF_RegSel = 4'b1000;
                            2'd1: RF_RegSel = 4'b0100;
                            2'd2: RF_RegSel = 4'b0010;
                            2'd3: RF_RegSel = 4'b0001;
                        endcase
                    end else begin
                        ARF_FunSel = 2'd2;
                        case (DestReg[1:0])
                            2'd0: ARF_RegSel = 3'b100;
                            2'd1: ARF_RegSel = 3'b010;
                            2'd2: ARF_RegSel = 3'b001;
                            2'd3: ARF_RegSel = 3'b001;
                        endcase
                    end
                    T_Reset = 1'b1;
                end
                6'h1F: begin
                    Mem_WR = 1'b0;
                    Mem_CS = 1'b0;
                    DR_E = 1'b1;
                    DR_FunSel = 2'd2;
                    OutDSel = 2'd3;
                end
                6'h20: begin
                    OutDSel = 2'd2;
                    Mem_WR = 1'b1;
                    Mem_CS = 1'b0;
                    case (RegSel)
                        2'd0: RF_Out_B_Sel = 3'b000;
                        2'd1: RF_Out_B_Sel = 3'b001;
                        2'd2: RF_Out_B_Sel = 3'b010;
                        2'd3: RF_Out_B_Sel = 3'b011;
                    endcase
                    FunSel = 5'b10001;
                    ALU_WF = 1;
                    Mux_C_Sel = 2'd0;
                    T_Reset = 1'b1;
                end
                6'h24: begin
                    OutDSel = 2'd2;
                    Mem_WR = 1'b1;
                    Mem_CS = 1'b0;
                    ALU_WF = 1;
                    case (RegSel)
                        2'd0: RF_Out_B_Sel = 3'b000;
                        2'd1: RF_Out_B_Sel = 3'b001;
                        2'd2: RF_Out_B_Sel = 3'b010;
                        2'd3: RF_Out_B_Sel = 3'b011;
                    endcase
                    FunSel = 5'b10001;
                    Mux_C_Sel = 2'd1;
                    ARF_RegSel = 3'b001;
                    ARF_FunSel = 2'd1;
                end
            endcase
        end // T=6

        // Execute cycle T=7
        12'h007: begin
            case (Opcode)
                6'h05: begin
                    Mux_A_Sel = 2'd2;
                    RF_Fun_Sel = 3'b010;
                    case (RegSel)
                        2'd0: RF_RegSel = 4'b1000;
                        2'd1: RF_RegSel = 4'b0100;
                        2'd2: RF_RegSel = 4'b0010;
                        2'd3: RF_RegSel = 4'b0001;
                    endcase
                    T_Reset = 1'b1;
                end
                6'h1F: begin
                    Mux_A_Sel = 2'd2;
                    RF_Fun_Sel = 3'b010;
                    case (RegSel)
                        2'd0: RF_RegSel = 4'b1000;
                        2'd1: RF_RegSel = 4'b0100;
                        2'd2: RF_RegSel = 4'b0010;
                        2'd3: RF_RegSel = 4'b0001;
                    endcase
                    T_Reset = 1'b1;
                end
                6'h24: begin
                    OutDSel = 2'd2;
                    Mem_WR = 1'b1;
                    Mem_CS = 1'b0;
                    case (RegSel)
                        2'd0: RF_Out_B_Sel = 3'b000;
                        2'd1: RF_Out_B_Sel = 3'b001;
                        2'd2: RF_Out_B_Sel = 3'b010;
                        2'd3: RF_Out_B_Sel = 3'b011;
                    endcase
                    FunSel = 5'b10001;
                    ALU_WF = 1;
                    Mux_C_Sel = 2'd0;
                    T_Reset = 1'b1;
                end
            endcase
        end // T=7
    endcase
end

endmodule
