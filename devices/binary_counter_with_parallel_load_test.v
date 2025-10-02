`timescale 1ns / 1ps

module binary_counter_with_parallel_load_test();
		
	wire[7:0] Counter_Out;
	reg[7:0] I;
	reg Clock, E_I, E_C;
	reg test_no; 
	
	binary_counter_with_parallel_load ttm(.I(I), .E_I(E_I), .E_C(E_C), .Clock(Clock), .Counter(Counter_Out));
	
	task reset_all;
		begin
			I = 8'h00;
			E_I = 0;
			E_C = 0;	
		end	
	endtask
	
	task cycle;
		begin
			Clock = 0; #5;
			Clock = 1; #5;
		end
	endtask
	
	task CheckValues;
		input[31:0] actual, expected, test_no;
		input [32*8-1:0] name;
		begin 
			if (actual == expected) begin
				$display("[PASS] Test No: %0d, Component: %0s, Actual Value: 0x%h, Expected Value: 0x%h\n", test_no, name, actual, expected);
			end else begin
				$display("[Fail] Test No: %0d, Component: %0s, Actual Value: 0x%h, Expected Value: 0x%h\n", test_no, name, actual, expected);
			end
		end
	endtask
	
	initial begin
		// Test 1
		test_no = 1;
		reset_all();
		E_I = 1;
		cycle();
		CheckValues(Counter_Out, 8'h00, test_no, "Counter_Out");
		
		// Test 2
		test_no = 2;
		reset_all();
		I = 8'h10;
		E_I = 1; 
		cycle();
		CheckValues(Counter_Out, 8'h10, test_no, "Counter_Out");
		
		// Test 3
		test_no = 3;
		reset_all();
		E_C = 1;
		cycle();
		CheckValues(Counter_Out, 8'h11, test_no, "Counter_Out");
		
	end

endmodule
