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


  always @(*) begin

  end


  // write logic
  // /////////////////////////////////////////////

  // no puedes copiar el ligero

  assign wr_ptr_snapshot_value_nxt = snapshot_wrptr ? wr_ptr_wab : wr_ptr_snapshot_value;

  // TODO: finish this 
  binary_to_gray #(
      .PTR(FIFO_PTR)
  ) binary_to_gray_wr (
      .binary_value(),
      .gray_value  ()
  );

  reg  [FIFO_PTR:0] wr_ptr_wab_gray;

  wire [FIFO_PTR:0] wr_ptr_wab_gray_nxt;

  always @(posedge wrclk or negedge rstb_wrclk) begin : flop_wrclk

    if (!rstb_wrclk) begin

      wr_ptr_wab_gray <= 'd0;

    end else begin

      wr_ptr_wab_gray <= wr_ptr_wab_gray_nxt;

    end

  end : flop_wrclk

  reg [FIFO_PTR:0] wr_ptr_wab_gray_sync1;

  reg [FIFO_PTR:0] wr_ptr_wab_gray_sync2;

  always @(posedge rdclk or negedge rstb_rdclk) begin : wr_ptr_two_stage_synchronizer_rdclk

    if (!rstb_rdclk) begin

      wr_ptr_wab_gray_sync1 <= 'd0;
      wr_ptr_wab_gray_sync2 <= 'd0;

    end else begin

      wr_ptr_wab_gray_sync1 <= wr_ptr_wab_gray;
      wr_ptr_wab_gray_sync2 <= wr_ptr_wab_gray_sync1;

    end

  end : wr_ptr_two_stage_synchronizer_rdclk

  reg [FIFO_PTR:0] wr_ptr_wab_rdclk;  //this is read pointer on write clock domain 

  wire [FIFO_PTR:0] wr_ptr_wab_rdclk_nxt;  //this is wire output from gray to binary transition on write clock domain for read pointer.

  gray_to_binary #(
      .PTR(FIFO_PTR)
  ) gray_to_binary_wr (
      .gray_value  (wr_ptr_wab_gray_sync2),
      .binary_value(wr_ptr_wab_rdclk_nxt)
  );

  always @(posedge rdclk or negedge rstb_rdclk) begin : write_pointer_rdclk

    if (!rstb_rdclk) begin
      wr_ptr_wab_rdclk <= 'd0;
    end else begin
      wr_ptr_wab_rdclk <= wr_ptr_wab_rdclk_nxt;
    end

  end : write_pointer_rdclk

  // read logic
  // /////////////////////////////////////////////

  // no puedes copiar el ligero

  assign rd_ptr_snapshot_value_nxt = snapshot_rdptr ? rd_ptr_wab : rd_ptr_snapshot_value;

  // TODO: finish this 
  binary_to_gray #(
      .PTR(FIFO_PTR)
  ) binary_to_gray_rd (
      .binary_value(),
      .gray_value  ()
  );

  reg  [FIFO_PTR:0] rd_ptr_wab_gray;

  wire [FIFO_PTR:0] rd_ptr_wab_gray_nxt;

  always @(posedge rdclk or negedge rstb_rdclk) begin : flop_rdclk

    if (!rstb_rdclk) begin

      rd_ptr_wab_gray <= 'd0;

    end else begin

      rd_ptr_wab_gray <= rd_ptr_wab_gray_nxt;

    end

  end : flop_rdclk

  reg [FIFO_PTR:0] rd_ptr_wab_gray_sync1;

  reg [FIFO_PTR:0] rd_ptr_wab_gray_sync2;

  always @(posedge wrclk or negedge rstb_wrclk) begin : rd_ptr_two_stage_synchronizer_wrclk

    if (!rstb_wrclk) begin

      rd_ptr_wab_gray_sync1 <= 'd0;
      rd_ptr_wab_gray_sync2 <= 'd0;

    end else begin

      rd_ptr_wab_gray_sync1 <= rd_ptr_wab_gray;
      rd_ptr_wab_gray_sync2 <= rd_ptr_wab_gray_sync1;

    end

  end : rd_ptr_two_stage_synchronizer_wrclk

  reg [FIFO_PTR:0] rd_ptr_wab_wrclk;  //this is read pointer on write clock domain 

  wire [FIFO_PTR:0] rd_ptr_wab_wrclk_nxt;  //this is wire output from gray to binary transition on write clock domain for read pointer.

  gray_to_binary #(
      .PTR(FIFO_PTR)
  ) gray_to_binary_rd (
      .gray_value  (rd_ptr_wab_gray_sync2),
      .binary_value(rd_ptr_wab_wrclk_nxt)
  );


  always @(posedge wrclk or negedge rstb_wrclk) begin : read_pointer_wrclk

    if (!rstb_wrclk) begin
      rd_ptr_wab_wrclk <= 'd0;
    end else begin
      rd_ptr_wab_wrclk <= rd_ptr_wab_wrclk_nxt;
    end

  end : read_pointer_wrclk

  // /////////////////////////////////////////////

  //                        estas son las reales estas son las transformadas

  assign fifo_full_nxt  = (wr_ptr_wab_nxt[FIFO_PTR] != rd_ptr_wab_wrclk_nxt[FIFO_PTR]) && (wr_ptr_wab_nxt[FIFO_PTR-1:0] == rd_ptr_wab_wrclk_nxt[FIFO_PTR-1:0]);

  assign room_avail_nxt = (wr_ptr_wab[FIFO_PTR] == rd_ptr_wab_wrclk[FIFO_PTR]) ? (FIFO_DEPTH - (wr_ptr_wab[FIFO_PTR-1:0] - rd_ptr_wab_wrclk[FIFO_PTR-1:0])) : (rd_ptr_wab_wrclk[FIFO_PTR-1:0] - wr_ptr_wab[FIFO_PTR-1:0]);

  assign fifo_empty_nxt = (rd_ptr_wab_nxt[FIFO_PTR:0] == wr_ptr_wab_rdclk_nxt[FIFO_PTR:0]);

  assign data_avail_nxt = (rd_ptr_wab[FIFO_PTR] == wr_ptr_wab_rdclk[FIFO_PTR]) ? (wr_ptr_wab_rdclk[FIFO_PTR-1:0] - rd_ptr_wab[FIFO_PTR-1:0]) : (FIFO_DEPTH -(rd_ptr_wab[FIFO_PTR-1:0] - wr_ptr_wab_rdclk[FIFO_PTR-1:0]));

  // son reseteados independientes

  always @(posedge wrclk or negedge rstb_wrclk) begin

    if (!rstb_wrclk) begin

      fifo_full  <= 1'b0;

      room_avail <= FIFO_DEPTH;

    end else begin

      fifo_full  <= fifo_full_nxt;

      room_avail <= room_avail_nxt;

    end

  end


  always @(posedge rdclk or negedge rstb_rdclk) begin

    if (!rstb_rdclk) begin

      fifo_empty <= 1'b1;

      data_avail <= 'd0;

    end else begin

      fifo_empty <= fifo_empty_nxt;

      data_avail <= data_avail_nxt;

    end

  end

endmodule
