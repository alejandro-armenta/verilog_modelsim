cd build
vsim -c -voptargs="+acc" +typdelays work.tb_synch_fifo -do "log -r /*; run -all; quit -f"