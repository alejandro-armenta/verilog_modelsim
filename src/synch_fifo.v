
module synch_fifo #(
    parameter FIFO_PTR = 4,
    FIFO_WIDTH = 32
) (
    fifo_clk,
    rstb,
    fifo_wren,
    fifo_wrdata,
    fifo_rden,
    fifo_rddata,
    fifo_full,
    fifo_empty,
    fifo_room_avail,
    fifo_data_avail
);

  input fifo_clk;
  input rstb;

  input fifo_wren;
  input [FIFO_WIDTH-1:0] fifo_wrdata;

  input fifo_rden;

  output [FIFO_WIDTH-1:0] fifo_rddata;

  output fifo_full;
  output fifo_empty;

  output [FIFO_PTR:0] fifo_room_avail;
  output [FIFO_PTR:0] fifo_data_avail;

  localparam FIFO_DEPTH = 1 << FIFO_PTR;
  localparam FIFO_DEPTH_MINUS1 = FIFO_DEPTH - 1;

  reg [FIFO_PTR-1:0] wr_ptr, wr_ptr_nxt;
  reg [FIFO_PTR-1:0] rd_ptr, rd_ptr_nxt;
  reg [FIFO_PTR:0] num_entries, num_entries_nxt;
  reg fifo_full, fifo_empty;
  wire fifo_full_nxt, fifo_empty_nxt;
  reg [FIFO_PTR:0] fifo_room_avail;
  wire [FIFO_PTR:0] fifo_room_avail_nxt;
  wire [FIFO_PTR:0] fifo_data_avail;

  // lo que tu controlas son los punteros y la sram solo se encarga de hacer el store dentro de si misma.

  wire safe_wren = fifo_wren && !fifo_full;
  wire safe_rden = fifo_rden && !fifo_empty;

  always @(*) begin

    wr_ptr_nxt = wr_ptr;

    if (safe_wren) begin

      if (wr_ptr == FIFO_DEPTH_MINUS1) wr_ptr_nxt = 0;
      else wr_ptr_nxt = wr_ptr + 1;

    end

  end

  // circular buffer
  always @(*) begin

    rd_ptr_nxt = rd_ptr;

    if (safe_rden) begin

      if (rd_ptr == FIFO_DEPTH_MINUS1) rd_ptr_nxt = 0;
      else rd_ptr_nxt = rd_ptr + 1;

    end

  end

  // es un gusano
  // este es un valor absoluto

  always @(*) begin

    num_entries_nxt = num_entries;

    if (safe_wren && safe_rden) num_entries_nxt = num_entries;
    else if (safe_wren) num_entries_nxt = num_entries + 1;
    else if (safe_rden) num_entries_nxt = num_entries - 1;

  end

  // eres un genio
  assign fifo_full_nxt = (num_entries_nxt == FIFO_DEPTH);
  assign fifo_empty_nxt = (num_entries_nxt == 0);
  assign fifo_room_avail_nxt = FIFO_DEPTH - num_entries_nxt;
  assign fifo_data_avail = num_entries;

  // aca tu controlas los punteros

  always @(posedge fifo_clk or negedge rstb) begin

    if (!rstb) begin

      num_entries <= 'd0;
      wr_ptr <= 'd0;
      rd_ptr <= 'd0;
      fifo_full <= 1'b0;
      fifo_empty <= 1'b1;
      fifo_room_avail <= FIFO_DEPTH;


    end else begin

      wr_ptr <= wr_ptr_nxt;
      rd_ptr <= rd_ptr_nxt;
      num_entries <= num_entries_nxt;
      fifo_full <= fifo_full_nxt;
      fifo_empty <= fifo_empty_nxt;
      fifo_room_avail <= fifo_room_avail_nxt;

    end

  end

  // aqui tu controlas la data

  sram #(
      .FIFO_PTR  (FIFO_PTR),
      .FIFO_WIDTH(FIFO_WIDTH)
  ) sram_0 (
      .wrclk (fifo_clk),
      .wren  (safe_wren),
      .rden  (safe_rden),
      .rdclk (fifo_clk),
      .wrptr (wr_ptr),
      .rdptr (rd_ptr),
      .wrdata(fifo_wrdata),
      .rddata(fifo_rddata)
  );


endmodule
