cd build
vsim -c +typdelays work.tb_synch_fifo -do "log -r /*; run -all; quit -f"