cd build
vsim -c +typdelays work.tb_binary_to_gray -do "log -r /*; run -all; quit -f"