cd build
vsim -c +typdelays work.tb_scrambler -do "log -r /*; run -all; quit -f"