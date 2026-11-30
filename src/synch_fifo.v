
module synch_fifo #(
) (
    fifo_clk,
    resetb_clk,

    write_en,
    write_ptr,
    write_data,

    read_en,
    read_ptr,
    read_data,

    fifo_full,
    fifo_empty,

    room_available,
    data_available
);


  input fifo_clk;
  input resetb_clk;

  input write_en;
  input write_ptr;
  input write_data;

  input read_en;
  input read_ptr;

  output read_data;

  output fifo_full;
  output fifo_empty;

  output room_available;
  output data_available;


endmodule
