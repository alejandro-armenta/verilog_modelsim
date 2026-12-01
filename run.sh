cd build
vsim -c -voptargs="+acc" +typdelays work.tb_asynch_fifo -do "log -r /*; run -all; quit -f"