// Copyright 1986-2022 Xilinx, Inc. All Rights Reserved.
// Copyright 2022-2024 Advanced Micro Devices, Inc. All Rights Reserved.
// --------------------------------------------------------------------------------
// Tool Version: Vivado v.2024.2 (lin64) Build 5239630 Fri Nov 08 22:34:34 MST 2024
// Date        : Sun Aug 10 14:50:24 2025
// Host        : ASUS running 64-bit Ubuntu 22.04.5 LTS
// Command     : write_verilog -mode funcsim -nolib -force -file
//               /home/sabyr/Documents/comp_org/hw2_gui/project_1.sim/sim_1/impl/func/xsim/CPUSystemSimulation_Factorial_func_impl.v
// Design      : CPUSystem
// Purpose     : This verilog netlist is a functional simulation representation of the design and should not be modified
//               or synthesized. This netlist cannot be used for SDF annotated simulation.
// Device      : xc7a100tcsg324-1
// --------------------------------------------------------------------------------
`timescale 1 ps / 1 ps

(* ECO_CHECKSUM = "fe9a1d56" *) 
(* NotValidForBitStream *)
(* \DesignAttr:ENABLE_NOC_NETLIST_VIEW  *) 
(* \DesignAttr:ENABLE_AIE_NETLIST_VIEW  *) 
module CPUSystem
   (Clock,
    Reset,
    T);
  input Clock;
  input Reset;
  output [11:0]T;

  wire Clock;
  wire Clock_IBUF;
  wire Clock_IBUF_BUFG;
  wire Reset;
  wire Reset_IBUF;
  wire [11:0]T;
  wire [11:0]T_OBUF;
  wire \T_reg[0]_lopt_replica_1 ;
  wire \T_reg[10]_lopt_replica_1 ;
  wire \T_reg[11]_lopt_replica_1 ;
  wire \T_reg[1]_lopt_replica_1 ;
  wire \T_reg[2]_lopt_replica_1 ;
  wire \T_reg[3]_lopt_replica_1 ;
  wire \T_reg[4]_lopt_replica_1 ;
  wire \T_reg[5]_lopt_replica_1 ;
  wire \T_reg[6]_lopt_replica_1 ;
  wire \T_reg[7]_lopt_replica_1 ;
  wire \T_reg[8]_lopt_replica_1 ;
  wire \T_reg[9]_lopt_replica_1 ;
  wire temp_i_1_n_0;
  wire temp_reg_n_0;

  BUFG Clock_IBUF_BUFG_inst
       (.I(Clock_IBUF),
        .O(Clock_IBUF_BUFG));
  IBUF Clock_IBUF_inst
       (.I(Clock),
        .O(Clock_IBUF));
  IBUF Reset_IBUF_inst
       (.I(Reset),
        .O(Reset_IBUF));
  (* OPT_MODIFIED = "SWEEP" *) 
  OBUF \T_OBUF[0]_inst 
       (.I(\T_reg[0]_lopt_replica_1 ),
        .O(T[0]));
  (* OPT_MODIFIED = "SWEEP" *) 
  OBUF \T_OBUF[10]_inst 
       (.I(\T_reg[10]_lopt_replica_1 ),
        .O(T[10]));
  (* OPT_MODIFIED = "SWEEP" *) 
  OBUF \T_OBUF[11]_inst 
       (.I(\T_reg[11]_lopt_replica_1 ),
        .O(T[11]));
  (* OPT_MODIFIED = "SWEEP" *) 
  OBUF \T_OBUF[1]_inst 
       (.I(\T_reg[1]_lopt_replica_1 ),
        .O(T[1]));
  (* OPT_MODIFIED = "SWEEP" *) 
  OBUF \T_OBUF[2]_inst 
       (.I(\T_reg[2]_lopt_replica_1 ),
        .O(T[2]));
  (* OPT_MODIFIED = "SWEEP" *) 
  OBUF \T_OBUF[3]_inst 
       (.I(\T_reg[3]_lopt_replica_1 ),
        .O(T[3]));
  (* OPT_MODIFIED = "SWEEP" *) 
  OBUF \T_OBUF[4]_inst 
       (.I(\T_reg[4]_lopt_replica_1 ),
        .O(T[4]));
  (* OPT_MODIFIED = "SWEEP" *) 
  OBUF \T_OBUF[5]_inst 
       (.I(\T_reg[5]_lopt_replica_1 ),
        .O(T[5]));
  (* OPT_MODIFIED = "SWEEP" *) 
  OBUF \T_OBUF[6]_inst 
       (.I(\T_reg[6]_lopt_replica_1 ),
        .O(T[6]));
  (* OPT_MODIFIED = "SWEEP" *) 
  OBUF \T_OBUF[7]_inst 
       (.I(\T_reg[7]_lopt_replica_1 ),
        .O(T[7]));
  (* OPT_MODIFIED = "SWEEP" *) 
  OBUF \T_OBUF[8]_inst 
       (.I(\T_reg[8]_lopt_replica_1 ),
        .O(T[8]));
  (* OPT_MODIFIED = "SWEEP" *) 
  OBUF \T_OBUF[9]_inst 
       (.I(\T_reg[9]_lopt_replica_1 ),
        .O(T[9]));
  FDPE #(
    .INIT(1'b1)) 
    \T_reg[0] 
       (.C(Clock_IBUF_BUFG),
        .CE(1'b1),
        .D(temp_reg_n_0),
        .PRE(temp_i_1_n_0),
        .Q(T_OBUF[0]));
  (* OPT_INSERTED_REPDRIVER *) 
  (* OPT_MODIFIED = "SWEEP" *) 
  FDPE #(
    .INIT(1'b1)) 
    \T_reg[0]_lopt_replica 
       (.C(Clock_IBUF_BUFG),
        .CE(1'b1),
        .D(temp_reg_n_0),
        .PRE(temp_i_1_n_0),
        .Q(\T_reg[0]_lopt_replica_1 ));
  FDCE #(
    .INIT(1'b0)) 
    \T_reg[10] 
       (.C(Clock_IBUF_BUFG),
        .CE(1'b1),
        .CLR(temp_i_1_n_0),
        .D(T_OBUF[9]),
        .Q(T_OBUF[10]));
  (* OPT_INSERTED_REPDRIVER *) 
  (* OPT_MODIFIED = "SWEEP" *) 
  FDCE #(
    .INIT(1'b0)) 
    \T_reg[10]_lopt_replica 
       (.C(Clock_IBUF_BUFG),
        .CE(1'b1),
        .CLR(temp_i_1_n_0),
        .D(T_OBUF[9]),
        .Q(\T_reg[10]_lopt_replica_1 ));
  FDCE #(
    .INIT(1'b0)) 
    \T_reg[11] 
       (.C(Clock_IBUF_BUFG),
        .CE(1'b1),
        .CLR(temp_i_1_n_0),
        .D(T_OBUF[10]),
        .Q(T_OBUF[11]));
  (* OPT_INSERTED_REPDRIVER *) 
  (* OPT_MODIFIED = "SWEEP" *) 
  FDCE #(
    .INIT(1'b0)) 
    \T_reg[11]_lopt_replica 
       (.C(Clock_IBUF_BUFG),
        .CE(1'b1),
        .CLR(temp_i_1_n_0),
        .D(T_OBUF[10]),
        .Q(\T_reg[11]_lopt_replica_1 ));
  FDCE #(
    .INIT(1'b0)) 
    \T_reg[1] 
       (.C(Clock_IBUF_BUFG),
        .CE(1'b1),
        .CLR(temp_i_1_n_0),
        .D(T_OBUF[0]),
        .Q(T_OBUF[1]));
  (* OPT_INSERTED_REPDRIVER *) 
  (* OPT_MODIFIED = "SWEEP" *) 
  FDCE #(
    .INIT(1'b0)) 
    \T_reg[1]_lopt_replica 
       (.C(Clock_IBUF_BUFG),
        .CE(1'b1),
        .CLR(temp_i_1_n_0),
        .D(T_OBUF[0]),
        .Q(\T_reg[1]_lopt_replica_1 ));
  FDCE #(
    .INIT(1'b0)) 
    \T_reg[2] 
       (.C(Clock_IBUF_BUFG),
        .CE(1'b1),
        .CLR(temp_i_1_n_0),
        .D(T_OBUF[1]),
        .Q(T_OBUF[2]));
  (* OPT_INSERTED_REPDRIVER *) 
  (* OPT_MODIFIED = "SWEEP" *) 
  FDCE #(
    .INIT(1'b0)) 
    \T_reg[2]_lopt_replica 
       (.C(Clock_IBUF_BUFG),
        .CE(1'b1),
        .CLR(temp_i_1_n_0),
        .D(T_OBUF[1]),
        .Q(\T_reg[2]_lopt_replica_1 ));
  FDCE #(
    .INIT(1'b0)) 
    \T_reg[3] 
       (.C(Clock_IBUF_BUFG),
        .CE(1'b1),
        .CLR(temp_i_1_n_0),
        .D(T_OBUF[2]),
        .Q(T_OBUF[3]));
  (* OPT_INSERTED_REPDRIVER *) 
  (* OPT_MODIFIED = "SWEEP" *) 
  FDCE #(
    .INIT(1'b0)) 
    \T_reg[3]_lopt_replica 
       (.C(Clock_IBUF_BUFG),
        .CE(1'b1),
        .CLR(temp_i_1_n_0),
        .D(T_OBUF[2]),
        .Q(\T_reg[3]_lopt_replica_1 ));
  FDCE #(
    .INIT(1'b0)) 
    \T_reg[4] 
       (.C(Clock_IBUF_BUFG),
        .CE(1'b1),
        .CLR(temp_i_1_n_0),
        .D(T_OBUF[3]),
        .Q(T_OBUF[4]));
  (* OPT_INSERTED_REPDRIVER *) 
  (* OPT_MODIFIED = "SWEEP" *) 
  FDCE #(
    .INIT(1'b0)) 
    \T_reg[4]_lopt_replica 
       (.C(Clock_IBUF_BUFG),
        .CE(1'b1),
        .CLR(temp_i_1_n_0),
        .D(T_OBUF[3]),
        .Q(\T_reg[4]_lopt_replica_1 ));
  FDCE #(
    .INIT(1'b0)) 
    \T_reg[5] 
       (.C(Clock_IBUF_BUFG),
        .CE(1'b1),
        .CLR(temp_i_1_n_0),
        .D(T_OBUF[4]),
        .Q(T_OBUF[5]));
  (* OPT_INSERTED_REPDRIVER *) 
  (* OPT_MODIFIED = "SWEEP" *) 
  FDCE #(
    .INIT(1'b0)) 
    \T_reg[5]_lopt_replica 
       (.C(Clock_IBUF_BUFG),
        .CE(1'b1),
        .CLR(temp_i_1_n_0),
        .D(T_OBUF[4]),
        .Q(\T_reg[5]_lopt_replica_1 ));
  FDCE #(
    .INIT(1'b0)) 
    \T_reg[6] 
       (.C(Clock_IBUF_BUFG),
        .CE(1'b1),
        .CLR(temp_i_1_n_0),
        .D(T_OBUF[5]),
        .Q(T_OBUF[6]));
  (* OPT_INSERTED_REPDRIVER *) 
  (* OPT_MODIFIED = "SWEEP" *) 
  FDCE #(
    .INIT(1'b0)) 
    \T_reg[6]_lopt_replica 
       (.C(Clock_IBUF_BUFG),
        .CE(1'b1),
        .CLR(temp_i_1_n_0),
        .D(T_OBUF[5]),
        .Q(\T_reg[6]_lopt_replica_1 ));
  FDCE #(
    .INIT(1'b0)) 
    \T_reg[7] 
       (.C(Clock_IBUF_BUFG),
        .CE(1'b1),
        .CLR(temp_i_1_n_0),
        .D(T_OBUF[6]),
        .Q(T_OBUF[7]));
  (* OPT_INSERTED_REPDRIVER *) 
  (* OPT_MODIFIED = "SWEEP" *) 
  FDCE #(
    .INIT(1'b0)) 
    \T_reg[7]_lopt_replica 
       (.C(Clock_IBUF_BUFG),
        .CE(1'b1),
        .CLR(temp_i_1_n_0),
        .D(T_OBUF[6]),
        .Q(\T_reg[7]_lopt_replica_1 ));
  FDCE #(
    .INIT(1'b0)) 
    \T_reg[8] 
       (.C(Clock_IBUF_BUFG),
        .CE(1'b1),
        .CLR(temp_i_1_n_0),
        .D(T_OBUF[7]),
        .Q(T_OBUF[8]));
  (* OPT_INSERTED_REPDRIVER *) 
  (* OPT_MODIFIED = "SWEEP" *) 
  FDCE #(
    .INIT(1'b0)) 
    \T_reg[8]_lopt_replica 
       (.C(Clock_IBUF_BUFG),
        .CE(1'b1),
        .CLR(temp_i_1_n_0),
        .D(T_OBUF[7]),
        .Q(\T_reg[8]_lopt_replica_1 ));
  FDCE #(
    .INIT(1'b0)) 
    \T_reg[9] 
       (.C(Clock_IBUF_BUFG),
        .CE(1'b1),
        .CLR(temp_i_1_n_0),
        .D(T_OBUF[8]),
        .Q(T_OBUF[9]));
  (* OPT_INSERTED_REPDRIVER *) 
  (* OPT_MODIFIED = "SWEEP" *) 
  FDCE #(
    .INIT(1'b0)) 
    \T_reg[9]_lopt_replica 
       (.C(Clock_IBUF_BUFG),
        .CE(1'b1),
        .CLR(temp_i_1_n_0),
        .D(T_OBUF[8]),
        .Q(\T_reg[9]_lopt_replica_1 ));
  LUT1 #(
    .INIT(2'h1)) 
    temp_i_1
       (.I0(Reset_IBUF),
        .O(temp_i_1_n_0));
  FDCE #(
    .INIT(1'b0)) 
    temp_reg
       (.C(Clock_IBUF_BUFG),
        .CE(1'b1),
        .CLR(temp_i_1_n_0),
        .D(T_OBUF[11]),
        .Q(temp_reg_n_0));
endmodule
`ifndef GLBL
`define GLBL
`timescale  1 ps / 1 ps

module glbl ();

    parameter ROC_WIDTH = 100000;
    parameter TOC_WIDTH = 0;
    parameter GRES_WIDTH = 10000;
    parameter GRES_START = 10000;

//--------   STARTUP Globals --------------
    wire GSR;
    wire GTS;
    wire GWE;
    wire PRLD;
    wire GRESTORE;
    tri1 p_up_tmp;
    tri (weak1, strong0) PLL_LOCKG = p_up_tmp;

    wire PROGB_GLBL;
    wire CCLKO_GLBL;
    wire FCSBO_GLBL;
    wire [3:0] DO_GLBL;
    wire [3:0] DI_GLBL;
   
    reg GSR_int;
    reg GTS_int;
    reg PRLD_int;
    reg GRESTORE_int;

//--------   JTAG Globals --------------
    wire JTAG_TDO_GLBL;
    wire JTAG_TCK_GLBL;
    wire JTAG_TDI_GLBL;
    wire JTAG_TMS_GLBL;
    wire JTAG_TRST_GLBL;

    reg JTAG_CAPTURE_GLBL;
    reg JTAG_RESET_GLBL;
    reg JTAG_SHIFT_GLBL;
    reg JTAG_UPDATE_GLBL;
    reg JTAG_RUNTEST_GLBL;

    reg JTAG_SEL1_GLBL = 0;
    reg JTAG_SEL2_GLBL = 0 ;
    reg JTAG_SEL3_GLBL = 0;
    reg JTAG_SEL4_GLBL = 0;

    reg JTAG_USER_TDO1_GLBL = 1'bz;
    reg JTAG_USER_TDO2_GLBL = 1'bz;
    reg JTAG_USER_TDO3_GLBL = 1'bz;
    reg JTAG_USER_TDO4_GLBL = 1'bz;

    assign (strong1, weak0) GSR = GSR_int;
    assign (strong1, weak0) GTS = GTS_int;
    assign (weak1, weak0) PRLD = PRLD_int;
    assign (strong1, weak0) GRESTORE = GRESTORE_int;

    initial begin
	GSR_int = 1'b1;
	PRLD_int = 1'b1;
	#(ROC_WIDTH)
	GSR_int = 1'b0;
	PRLD_int = 1'b0;
    end

    initial begin
	GTS_int = 1'b1;
	#(TOC_WIDTH)
	GTS_int = 1'b0;
    end

    initial begin 
	GRESTORE_int = 1'b0;
	#(GRES_START);
	GRESTORE_int = 1'b1;
	#(GRES_WIDTH);
	GRESTORE_int = 1'b0;
    end

endmodule
`endif
