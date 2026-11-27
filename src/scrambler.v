
// processes 8 bits of parallel data every clock period

module scrambler (
    clk,
    resetb,
    data_in,
    k_in,
    disabl_scram,
    data_out,
    k_out
);

  input clk;
  input resetb;
  input disabl_scram;

  input [7:0] data_in;
  // con esto tu controlas a este dispositivo y le dices a es data normal o es de control
  input k_in;

  output [7:0] data_out;
  // con este tu le dices al de afuera es de control o data 
  output k_out;

  reg [15:0] lfsr;
  reg [15:0] lfsr_next;
  wire [15:0] lfsr_int;

  reg [7:0] data_out;
  reg [7:0] data_out_next;
  wire [7:0] data_out_int;

  reg k_out;

  wire initialize_scrambler;
  wire pause_scrambler;

  localparam LFSR_INIT = 16'hFFFF;

  // como quedaria una vez que lo avanzas 8 veces

  assign lfsr_int[0] = lfsr[8];
  assign lfsr_int[1] = lfsr[9];
  assign lfsr_int[2] = lfsr[10];
  assign lfsr_int[3] = lfsr[8] ^ lfsr[11];
  assign lfsr_int[4] = lfsr[8] ^ lfsr[9] ^ lfsr[12];
  assign lfsr_int[5] = lfsr[8] ^ lfsr[9] ^ lfsr[10] ^ lfsr[13];
  assign lfsr_int[6] = lfsr[9] ^ lfsr[10] ^ lfsr[11] ^ lfsr[14];
  assign lfsr_int[7] = lfsr[10] ^ lfsr[11] ^ lfsr[12] ^ lfsr[15];
  assign lfsr_int[8] = lfsr[0] ^ lfsr[11] ^ lfsr[12] ^ lfsr[13];
  assign lfsr_int[9] = lfsr[1] ^ lfsr[12] ^ lfsr[13] ^ lfsr[14];
  assign lfsr_int[10] = lfsr[2] ^ lfsr[13] ^ lfsr[14] ^ lfsr[15];
  assign lfsr_int[11] = lfsr[3] ^ lfsr[14] ^ lfsr[15];
  assign lfsr_int[12] = lfsr[4] ^ lfsr[15];
  assign lfsr_int[13] = lfsr[5];
  assign lfsr_int[14] = lfsr[6];
  assign lfsr_int[15] = lfsr[7];

  // este de aqui sincroniza los dos
  assign initialize_scrambler = (data_in == 8'hBC) && (k_in == 1'b1);
  assign pause_scrambler = (data_in == 8'h1C) && (k_in == 1'b1);

  always @(*) begin

    lfsr_next = lfsr;

    if (disabl_scram || pause_scrambler) lfsr_next = lfsr;
    else if (initialize_scrambler) lfsr_next = LFSR_INIT;
    else lfsr_next = lfsr_int;

  end

  always @(posedge clk or negedge resetb) begin

    // no puede ser zero
    if (!resetb) lfsr <= LFSR_INIT;
    else lfsr <= lfsr_next;

  end

  assign data_out_int[0] = data_in[0] ^ lfsr[15];
  assign data_out_int[1] = data_in[1] ^ lfsr[14];
  assign data_out_int[2] = data_in[2] ^ lfsr[13];
  assign data_out_int[3] = data_in[3] ^ lfsr[12];
  assign data_out_int[4] = data_in[4] ^ lfsr[11];
  assign data_out_int[5] = data_in[5] ^ lfsr[10];
  assign data_out_int[6] = data_in[6] ^ lfsr[9];
  assign data_out_int[7] = data_in[7] ^ lfsr[8];

  always @(*) begin

    data_out_next = data_out_int;

    // esta cosa es un multiplezer escoge entre la data scrambled o la data original que en realidad no es data sino control pero tambien puedes mandar data tipo no scrambled con disabl_scram

    // puedes mandar data puedes mandar data de control

    if (disabl_scram || k_in) data_out_next = data_in;
    else data_out_next = data_out_int;

  end

  always @(posedge clk or negedge resetb) begin

    if (!resetb) begin
      k_out <= 1'b0;
      data_out <= 8'h00;
    end else begin
      k_out <= k_in;
      data_out <= data_out_next;
    end

  end

endmodule
