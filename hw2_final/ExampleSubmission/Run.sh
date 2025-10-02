#!/bin/bash

# Source Vivado settings
source /tools/Xilinx/Vivado/2024.2/settings64.sh

# Set folder variable
folder="Simulation_Files"

# Create directory
mkdir -p "$folder"

# Copy RAM.mem file
cp "RAM.mem" "$folder/RAM.mem"

# Change to simulation directory
cd "$folder"

# CPU System Simulation
echo "Starting CPU System Simulation..."
xvlog ../Register16bit.v  
xvlog ../Register32bit.v  
xvlog ../RegisterFile.v
xvlog ../AddressRegisterFile.v  
xvlog ../InstructionRegister.v
xvlog ../DataRegister.v  
xvlog ../ArithmeticLogicUnit.v
xvlog ../Memory.v  
xvlog ../ArithmeticLogicUnitSystem.v  
xvlog ../CPUSystem.v
xvlog ../CPUSystemSimulation.v
xvlog ../Helper.v
xelab -top CPUSystemSimulation -snapshot cpusyssim -debug typical
xsim cpusyssim -R

# CPU System Simulation for Factorial
echo "Starting CPU System Simulation for Factorial..."
xvlog ../Register16bit.v  
xvlog ../Register32bit.v  
xvlog ../RegisterFile.v
xvlog ../AddressRegisterFile.v  
xvlog ../InstructionRegister.v
xvlog ../DataRegister.v  
xvlog ../ArithmeticLogicUnit.v
xvlog ../Memory.v  
xvlog ../ArithmeticLogicUnitSystem.v  
xvlog ../CPUSystem.v
xvlog ../CPUSystemSimulation_Factorial.v
xvlog ../Helper.v
xelab -top CPUSystemSimulation_Factorial -snapshot cpusyssim -debug typical
xsim cpusyssim -R

# Return to parent directory
cd ..
