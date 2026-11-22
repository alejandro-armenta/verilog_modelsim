`timescale 1ns / 1ps

module tb_scrambler;

  // Clock and Reset
  reg clk;
  reg resetb;
  reg disabl_scram;

  // Stimulus inputs
  reg [7:0] tx_data;
  reg tx_k;

  // Interconnect between Scrambler and Descrambler
  wire [7:0] link_data;
  wire link_k;

  // Descrambler outputs
  wire [7:0] rx_data;
  wire rx_k;

  // 2-stage pipeline registers to align original TX inputs with RX outputs
  reg [7:0] tx_data_d1, tx_data_d2;
  reg tx_k_d1, tx_k_d2;

  integer error_count = 0;

  // 1. Instantiate Scrambler (TX)
  scrambler u_scrambler (
      .clk         (clk),
      .resetb      (resetb),
      .data_in     (tx_data),
      .k_in        (tx_k),
      .disabl_scram(disabl_scram),
      .data_out    (link_data),
      .k_out       (link_k)
  );

  // 2. Instantiate Descrambler (RX)
  scrambler u_descrambler (
      .clk         (clk),
      .resetb      (resetb),
      .data_in     (link_data),
      .k_in        (link_k),
      .disabl_scram(disabl_scram),
      .data_out    (rx_data),
      .k_out       (rx_k)
  );

  // 100 MHz Clock Generation
  initial clk = 0;
  always #5 clk = ~clk;

  // Delay TX inputs by 2 clock cycles (1 cycle for TX reg + 1 cycle for RX reg)
  always @(posedge clk or negedge resetb) begin
    if (!resetb) begin
      tx_data_d1 <= 8'h00;
      tx_data_d2 <= 8'h00;
      tx_k_d1    <= 1'b0;
      tx_k_d2    <= 1'b0;
    end else begin
      tx_data_d1 <= tx_data;
      tx_data_d2 <= tx_data_d1;
      tx_k_d1    <= tx_k;
      tx_k_d2    <= tx_k_d1;
    end
  end

  // Helper task to send one byte per clock cycle
  task send_byte(input [7:0] data, input k);
    begin
      @(negedge clk);
      tx_data = data;
      tx_k    = k;
    end
  endtask

  // Main Stimulus Sequence
  initial begin
    // Waveform dump setup
    $dumpfile("scrambler_tb.vcd");
    $dumpvars(0, tb_scrambler);

    // Initialize signals
    resetb       = 0;
    disabl_scram = 0;
    tx_data      = 8'h00;
    tx_k         = 1'b0;

    // Hold reset for a few cycles
    #25;
    resetb = 1;

    // --- Test 1: Send COM (K28.5 = 8'hBC) to initialize LFSR ---
    send_byte(8'hBC, 1'b1);

    // --- Test 2: Send normal payload bytes ---
    send_byte(8'h11, 1'b0);
    send_byte(8'h22, 1'b0);
    send_byte(8'h33, 1'b0);
    send_byte(8'h44, 1'b0);

    // --- Test 3: Send SKP (K28.0 = 8'h1C) to pause LFSR ---
    send_byte(8'h1C, 1'b1);
    send_byte(8'h1C, 1'b1);

    // --- Test 4: Resume normal payload bytes ---
    send_byte(8'hAA, 1'b0);
    send_byte(8'hBB, 1'b0);
    send_byte(8'hCC, 1'b0);

    // --- Test 5: Bypass scrambling with disabl_scram ---
    @(negedge clk);
    disabl_scram = 1'b1;
    send_byte(8'h55, 1'b0);
    send_byte(8'h66, 1'b0);

    @(negedge clk);
    disabl_scram = 1'b0;
    send_byte(8'h77, 1'b0);

    // Wait for the 2-cycle pipeline to flush
    repeat (4) @(posedge clk);

    // Final Pass/Fail Report
    if (error_count == 0) begin
      $display("\n[PASS] All scrambled and descrambled bytes matched!\n");
    end else begin
      $display("\n[FAIL] Found %0d mismatches.\n", error_count);
    end

    $finish;
  end

  // Self-Checking Monitor
  reg [2:0] valid_pipe;
  always @(posedge clk or negedge resetb) begin
    if (!resetb) begin
      valid_pipe <= 3'b000;
    end else begin
      // Wait 3 clock cycles after reset before checking outputs
      valid_pipe <= {valid_pipe[1:0], 1'b1};

      if (valid_pipe[2]) begin
        // Verify descrambled data matches delayed TX data
        if (rx_data !== tx_data_d2 || rx_k !== tx_k_d2) begin
          $display("[ERROR] Time %0t: Expected (data=%h, k=%b), Got (data=%h, k=%b)", $time,
                   tx_data_d2, tx_k_d2, rx_data, rx_k);
          error_count = error_count + 1;
        end

        // Verify that regular data is actually scrambled on the link when enabled
        if (!disabl_scram && !tx_k_d1 && (link_data === tx_data_d1)) begin
          $display("[WARNING] Time %0t: Payload byte %h was not scrambled on link!", $time,
                   tx_data_d1);
        end
      end
    end
  end

endmodule
