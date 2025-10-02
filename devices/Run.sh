# Source Vivado settings
source /tools/Xilinx/Vivado/2024.2/settings64.sh

# Simulation
xvlog binary_counter_with_parallel_load.v
xvlog binary_counter_with_parallel_load_test.v
xelab -top binary_counter_with_parallel_load_test -snapshot tb -debug typical
xsim tb -R
