module asynch_fifo #(
    parameter FIFO_PTR = 4,
    FIFO_WIDTH = 32
) (
    wrclk,

    rstb_wrclk,

    write_en,

    write_data,

    snapshot_wrptr,

    rollback_wrptr,

    reset_wrptr,

    rdclk,

    rstb_rdclk,

    read_en,

    read_data,

    snapshot_rdptr,

    rollback_rdptr,

    reset_rdptr,

    fifo_full,

    fifo_empty,

    room_avail,

    data_avail
);

  input wrclk;  //senal del clock de escritura.

  input rstb_wrclk;  //resetear el estado de las variables dependientes al wrclk.

  input write_en;  //abilitar escritura de datos al fifo.

  input [FIFO_WIDTH-1:0] write_data;  //datos de escritura ENTRADA.

  input snapshot_wrptr;  //make a snapshot of write pointer at that instant

  input rollback_wrptr;  //reset to snapshot write pointer

  input reset_wrptr;  //reset write pointer to zero.

  // ///////////////////////////////////////////

  input rdclk;  //senal del clock de lectura.

  input rstb_rdclk;  //resetear el estado de las variables dependientes al read clock.

  input read_en;  //abilitar lectura de datos al fifo.

  output [FIFO_WIDTH-1:0] read_data;  //datos de lectura SALIDA.

  input snapshot_rdptr;  //make a snapshot of read pointer at that instant

  input rollback_rdptr;  //reset to snapshot read pointer

  input reset_rdptr;  //reset read pointer to zero.

  // ///////////////////////////////////////////

  output fifo_full;  //senal de fifo llena.

  output fifo_empty;  //senal de fifo vacia.

  output [FIFO_PTR:0] room_avail;  //numero de elementos vacios dentro del fifo.

  output [FIFO_PTR:0] data_avail;  //numero de elementos dentro del fifo.

  localparam FIFO_DEPTH = 1 << FIFO_PTR;

  localparam FIFO_TWICEDEPTH_MINUS1 = (2 * FIFO_DEPTH) - 1;

  // punteros reales

  // ////////////////////////////////////////////

  // escritura

  reg [FIFO_PTR:0] wr_ptr_wab, wr_ptr_wab_nxt;  //registro de punteros con wraparaound bit

  reg [FIFO_PTR:0] room_avail;  //registro para numero de elementos vacios dentro del fifo.

  wire [FIFO_PTR:0] room_avail_nxt;  //wire para numero de elementos vacios dentro del fifo.

  reg [FIFO_PTR:0] wr_ptr_snapshot_value;  //registro para valor guardado de snapshot

  wire [FIFO_PTR:0] wr_ptr_snapshot_value_nxt;  //wire para valor guardado de snapshot

  reg fifo_full;  //registro para senal de fifo llena.

  wire fifo_full_nxt;  //wire para senal de fifo llena.

  wire [FIFO_PTR-1:0] wr_ptr;  // wire para puntero original

  // ////////////////////////////////////////////

  // lectura

  reg [FIFO_PTR:0] rd_ptr_wab, rd_ptr_wab_nxt;  //registro de punteros con wraparaound bit

  reg [FIFO_PTR:0] data_avail;  //registro para numero de elementos dentro del fifo.

  wire [FIFO_PTR:0] data_avail_nxt;  //wire para numero de elementos dentro del fifo.

  reg [FIFO_PTR:0] rd_ptr_snapshot_value;  //registro para valor guardado de snapshot

  wire [FIFO_PTR:0] rd_ptr_snapshot_value_nxt;  //wire para valor guardado de snapshot

  reg fifo_empty;  //registro para senal de fifo vacia.

  wire fifo_empty_nxt;  //wire para senal de fifo vacia.

  wire [FIFO_PTR-1:0] rd_ptr;  // wire para puntero original

endmodule
