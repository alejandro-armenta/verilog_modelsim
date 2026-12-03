assign fifo_full_nxt = (wr_ptr_wab_nxt[FIFO_PTR] != wr_ptr_wab_rdclk_sync[FIFO_PTR]) && 
                       (wr_ptr_wab_nxt[FIFO_PTR-1:0] == wr_ptr_wab_rdclk_sync[FIFO_PTR-1:0]);
