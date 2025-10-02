`timescale 1ns / 1ps


// TODO: WARNING Verify O, C flags properly
// For example if the system is 8-bit. 
// O: 
//		Addition: 
//			(A < 0, B < 0) & (Res > 0) | (A > 0, B > 0) & (Res < 0) 
// 			where Res is [7:0]  
//			(A[7] == B[7]) && (A[7] == ~Res[7])
//		Subtraction:
// 			(A > 0, B < 0) & (Res < 0) | (A < 0, B > 0) & (Res > 0)
//			where Res is [7:0]
// 		  
// I think O works properly // Checked with DC presentations, they work
// TODO: Review C: Sign Extension might be not what prof expects. but it works properly. Even {C, Res[7:0]} is correct.


module ArithmeticLogicUnit(
	input wire[31:0] A, B,
	input wire[4:0] FunSel,
	input wire WF, Clock,
	output reg[31:0] ALUOut, // TODO: Email, ALUOut reg or wire which is better, wire uses assign but the logic conditions get's mixed up, while reg is like this // DONE: I will not ask
	output reg[3:0] FlagsOut,

	input wire Reset
);

	reg Z, C, N, O;
	
	reg tempC;

	always @(negedge Reset) begin
		ALUOut <= 32'b0; // Not necessary, better to remove to decrease ciruit complexity
		FlagsOut <= 4'b0;
	end


	// ALUOut is combinational and is instantly reflected
	
	always @(*) begin
		ALUOut[31:0] = 32'd0; // Preset with 0
		
		case (FunSel) // TODO: Email Prof, or TA, ask whether ALUOut[31:16] should be caried from the prev cycle, or should it be prefixed with 16'd0 // DONE: No need

			// First Column
			5'd0: begin ALUOut[15:0] = A[15:0]; Z=(ALUOut[15:0] == 16'd0); C=FlagsOut[2]; N=ALUOut[15]; O=FlagsOut[0]; end
			5'd1: begin ALUOut[15:0] = B[15:0]; Z=(ALUOut[15:0] == 16'd0); C=FlagsOut[2]; N=ALUOut[15]; O=FlagsOut[0]; end
			
			5'd2: begin ALUOut[15:0] = ~A[15:0]; Z=(ALUOut[15:0] == 16'd0); C=FlagsOut[2]; N=ALUOut[15]; O=FlagsOut[0]; end
			5'd3: begin ALUOut[15:0] = ~B[15:0]; Z=(ALUOut[15:0] == 16'd0); C=FlagsOut[2]; N=ALUOut[15]; O=FlagsOut[0]; end
			
			5'd4: begin // A+B
				{C, ALUOut[15:0]} = {1'd0, A[15:0]} + {1'd0, B[15:0]};  // TODO: Prefixed with 0, Sign Extension? // DONE: DC slides: no sign extension
				Z = (ALUOut[15:0] == 16'd0); 
				N = ALUOut[15]; 
				O = (A[15] == B[15]) && (ALUOut[15] != A[15]); 
			end // TODO: Check if O handles signed borrow // DONE
			5'd5: begin // A+B+Carry
				{C, ALUOut[15:0]} = {1'd0, A[15:0]} + {1'd0, B[15:0]} + FlagsOut[2];  // TODO: Prefixed with 0, Sign Extension? // DONE
				Z = (ALUOut[15:0] == 16'd0); 
				N = ALUOut[15]; 
				O = (A[15] == B[15]) && (ALUOut[15] != A[15]);  // TODO: Check if O works properly // DONE
			end
			5'd6: begin // A-B	
				{tempC, ALUOut[15:0]} = {1'd0, A[15:0]} + {1'd0 , ~B[15:0]} + 1; // Sign Extend both A and B. // TODO: Email The prof and clarify. Sign Extension result is correct. // DONE: Check DC Slides
				C = ~tempC;
				Z = (ALUOut[15:0] == 16'd0); 
				N = ALUOut[15]; 
				O = (A[15] != B[15]) && (ALUOut[15] != A[15]); 
			end // Pos - Neg = Neg OR Neg - Pos = Pos: Overflow
			
			5'd7: begin // A & B
				ALUOut[15:0] = A[15:0] & B[15:0];
				Z = (ALUOut[15:0] == 16'd0);
				C = FlagsOut[2];
				N = ALUOut[15];
				O = FlagsOut[0];
			end
			5'd8: begin // A | B
				ALUOut[15:0] = A[15:0] | B[15:0];
				Z = (ALUOut[15:0] == 16'd0);
				C = FlagsOut[2];
				N = ALUOut[15];
				O = FlagsOut[0];
			end
			5'd9: begin // A ^ B
				ALUOut[15:0] = A[15:0] ^ B[15:0];
				Z = (ALUOut[15:0] == 16'd0);
				C = FlagsOut[2];
				N = ALUOut[15];
				O = FlagsOut[0];
			end
			5'd10: begin // ~(A & B)
				ALUOut[15:0] = ~(A[15:0] & B[15:0]);
				Z = (ALUOut[15:0] == 16'd0);
				C = FlagsOut[2];
				N = ALUOut[15];
				O = FlagsOut[0];
			end
			
			5'd11: begin // LSL A
				{C, ALUOut[15:1]} = A[15:0]; ALUOut[0] = 0;
				Z = (ALUOut[15:0] == 16'd0);
				N = ALUOut[15];
				O = FlagsOut[0];
			end
			5'd12: begin // LSR A
				{ALUOut[14:0], C} = A[15:0]; ALUOut[15] = 0;
				Z = (ALUOut[15:0] == 16'd0);
				N = ALUOut[15];
				O = FlagsOut[0];
			end
			5'd13: begin // ASR A
			   	ALUOut[15:0] = {A[15], A[15:1]};
			   	Z = (ALUOut[15:0] == 16'd0);
			   	C = A[0];
			   	N = FlagsOut[1];
			   	O = FlagsOut[0];
		   	end
		   	5'd14: begin // CSL A
		   		ALUOut[15:0] = {A[14:0], FlagsOut[2]};
		   		C = A[15];
		   		Z = (ALUOut[15:0] == 16'd0);
		   		N = ALUOut[15];
		   		O = FlagsOut[0];
	   		end
	   		5'd15: begin // CSR A
	   			ALUOut[15:0] = {FlagsOut[2], A[15:1]};
	   			C = A[0];
	   			Z = (ALUOut[15:0] == 16'd0);
	   			N = ALUOut[15];
	   			O = FlagsOut[0];
   			end			
   			
   			// Second Column
			5'd16: begin ALUOut = A; Z=(ALUOut == 32'd0); C=FlagsOut[2]; N=ALUOut[31]; O=FlagsOut[0]; end
			5'd17: begin ALUOut = B; Z=(ALUOut == 32'd0); C=FlagsOut[2]; N=ALUOut[31]; O=FlagsOut[0]; end
			
			5'd18: begin ALUOut = ~A; Z=(ALUOut == 32'd0); C=FlagsOut[2]; N=ALUOut[31]; O=FlagsOut[0]; end
			5'd19: begin ALUOut = ~B; Z=(ALUOut == 32'd0); C=FlagsOut[2]; N=ALUOut[31]; O=FlagsOut[0]; end
			
			5'd20: begin // A+B // TODO: Should I do sign extension and then add
				{C, ALUOut} = {1'd0, A} + {1'd0, B}; 
				Z = (ALUOut == 32'd0); 
				N = ALUOut[31]; 
				O = (A[31] == B[31]) && (ALUOut[31] != A[31]); // A, B have the same sign. The A+B has a different sign
			end 
			5'd21: begin // A+B+Carry
				{C, ALUOut} = {1'd0, A} + {1'd0, B} + FlagsOut[2]; 
				Z = (ALUOut == 32'd0); 
				N = ALUOut[31]; 
				O = (A[31] == B[31]) && (ALUOut[31] != A[31]);
			end
			5'd22: begin // A-B
				{tempC, ALUOut} = {1'd0, A} + {1'd0, ~B} + 1; 
				C = ~tempC;
				Z = (ALUOut == 32'd0); 
				N = ALUOut[31]; 
				O = (A[31] != B[31]) && (ALUOut[31] != A[31]); 
			end
			
			5'd23: begin // A & B
				ALUOut = A & B;
				Z = (ALUOut == 32'd0);
				C = FlagsOut[2];
				N = ALUOut[31];
				O = FlagsOut[0];
			end
			5'd24: begin // A | B
				ALUOut = A | B;
				Z = (ALUOut == 32'd0);
				C = FlagsOut[2];
				N = ALUOut[31];
				O = FlagsOut[0];
			end
			5'd25: begin // A ^ B
				ALUOut = A ^ B;
				Z = (ALUOut == 32'd0);
				C = FlagsOut[2];
				N = ALUOut[31];
				O = FlagsOut[0];
			end
			5'd26: begin // ~(A & B)
				ALUOut = ~(A & B);
				Z = (ALUOut == 32'd0);
				C = FlagsOut[2];
				N = ALUOut[31];
				O = FlagsOut[0];
			end
			
			5'd27: begin // LSL A
				{C, ALUOut[31:1]} = A; ALUOut[0] = 0;
				Z = (ALUOut == 32'd0);
				N = ALUOut[31];
				O = FlagsOut[0];
			end
			5'd28: begin // LSR A
				{ALUOut[30:0], C} = A; ALUOut[31] = 0;
				Z = (ALUOut == 32'd0);
				N = ALUOut[31];
				O = FlagsOut[0];
			end
			5'd29: begin // ASR A
			   	ALUOut = {A[31], A[31:1]};
			   	Z = (ALUOut == 32'd0);
			   	C = A[0];
			   	N = FlagsOut[1];
			   	O = FlagsOut[0];
		   	end
		   	5'd30: begin // CSL A
		   		ALUOut = {A[30:0], FlagsOut[2]};
		   		C = A[31];
		   		Z = (ALUOut == 32'd0);
		   		N = ALUOut[31];
		   		O = FlagsOut[0];
	   		end
	   		5'd31: begin // CSR A
	   			ALUOut = {FlagsOut[2], A[31:1]};
	   			C = A[0];
	   			Z = (ALUOut == 32'd0);
	   			N = ALUOut[31];
	   			O = FlagsOut[0];
   			end				   	   	
			
		endcase
	end
	
	// FlagsOut is sequential and is updated @posedge Clock
	always @(posedge Clock) begin
		if (WF) begin
			FlagsOut <= {Z, C, N, O};
		end
	end
	
endmodule
