`timescale 1ns / 1ps

module SC_tb();
	integer test_no;
	wire clock;
	wire reset;
	reg T_Reset;
	wire [11:0] T;
	
	CrystalOscillator clk();
	ResetGenerator rg();
	
    assign clock = clk.clock;
	assign reset = rg.reset;
	
	FileOperation F();
	
    task ResetT;
        begin
            T_Reset = 1;
        end
    endtask
    
    SC sc(.Clock(clock), .Reset(reset), .T(T)); 
    

	initial begin 
		F.SimulationName ="SC";
		F.InitializeSimulation(0);
        clk.clock = 0;
        
        // Test 1
        test_no = 1;
        rg.ActivateReset();
		clk.Clock();
		rg.DeactivateReset();
        F.CheckValues(T, 12'd1, test_no, "T");
        
        // Test 2
        test_no = 2;
        clk.Clock();
        F.CheckValues(T, 12'd2, test_no, "T");
        
        // Test 3
        test_no = 3;
        sc.T = 12'b1000_0000_0000;
        clk.Clock();
        F.CheckValues(T, 12'd1, test_no, "T");
	end
	
endmodule
