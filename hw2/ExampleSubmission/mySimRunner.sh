#!/bin/bash

# Source Vivado settings
source /tools/Xilinx/Vivado/2024.2/settings64.sh

# Set folder variable
folder="Simulation_Files"

# Create directory
mkdir -p "$folder"

# Change to simulation directory
cd "$folder"

# CPU System Simulation
echo "Starting SC Simulation..."
xvlog ../Helper.v
xvlog ../sequence_counter.v  
xvlog ../sequence_counterSimulation.v




xelab -top SC_tb -snapshot sc_sym -debug typical
xsim sc_sym -R
