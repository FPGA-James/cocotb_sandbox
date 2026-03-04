module axi_fifo #(
  // FIFO Parameters
  parameter int FIFO_DEPTH      = 16,
  parameter int ADDR_WIDTH      = $clog2(FIFO_DEPTH),
  parameter int FIFO_ENABLE     = 1,
  parameter int RAM_PIPELINE    = 0,
  parameter int FIFO_THRESHOLD  = 0,
  parameter int AFUL_THRESHOLD  = 4, // threshold for almost full signal, can be used to trigger flow control before the FIFO is completely full.
  // AXI Stream Parameters
  parameter int AXI_DATA_WIDTH  = 32,
  parameter int AXI_TID_WIDTH   = 8,
  // add more parameters for optional signals if needed, such as TKEEP_WIDTH, TSTRB_WIDTH, etc.
  parameter int LAST_ENABLE     = 1,
  parameter int KEEP_ENABLE     = 1,
  parameter int STRB_ENABLE     = 1,
  parameter int ID_ENABLE       = 1,
  parameter int DEST_ENABLE     = 1,
  parameter int WAKEUP_ENABLE   = 1,
  parameter int USER_ENABLE     = 1
  ) (
    input logic                           clk,
    input logic                           rst_n,

    // AXI Stream Input
    // TDATA is the primary payload data.
    // The width is a function of the specific implementation and needs to be defined by the designer.
    input   logic [AXI_DATA_WIDTH-1:0]    s_axis_tdata,
    // TVALID: indicates the Transmitter is driving a valid transfer.
    // A transfer takes place when both TVALID and TREADY are asserted.
    input   logic                         s_axis_tvalid,
    // TREADY: indicates the Receiver can accept a transfer in the current cycle.
    // A transfer takes place when both TVALID and TREADY are asserted.
    output  logic                         s_axis_tready,
    // TLAST: indicates the boundary of a packet. The last transfer of a packet is marked by asserting TLAST.
    // This signal is used to indicate the end of a packet or frame in AXI Stream communication.
    input   logic                         s_axis_tlast,

    // ----------------------------------------------------------------------------------------------------------------
    // optional AXI Stream signals
    // ----------------------------------------------------------------------------------------------------------------

    // TKEEP: is a byte qualifier signal that indicates which bytes of the TDATA bus are valid. Each bit in TKEEP
    // corresponds to a byte in TDATA, where a value of '1' indicates that the corresponding byte is valid and should
    // be processed, while a value of '0' indicates that the byte is not valid and can be ignored.
    input  logic [AXI_DATA_WIDTH/8-1:0]  s_axis_tkeep,
    // TSTRB: is a byte strobe signal that indicates which bytes of the TDATA bus are being transferred. Similar to TKEEP,
    //each bit in TSTRB corresponds to a byte in TDATA, where a value of '1' indicates that the corresponding byte is
    //being transferred and should be processed, while a value of '0' indicates that the byte is not being transferred and can be ignored.
    input  logic [AXI_DATA_WIDTH/8-1:0]  s_axis_tstrb,
    // TID: is an optional signal used in AXI Stream interfaces to identify the source of a transaction.
    // It is typically used in systems where multiple masters are present, allowing the receiver to distinguish between
    //different data streams or transactions. The width of TID can vary based on the specific implementation and requirements of the system.
    input  logic [AXI_TID_WIDTH-1:0]     s_axis_tid,
    // TDEST: is an optional signal used in AXI Stream interfaces to specify the destination of a transaction. It is
    //typically used in systems where multiple slaves are present, allowing the transmitter to indicate which slave
    //should receive the data. The width of TDEST can vary based on the specific implementation and requirements of the system.
    input logic [AXI_TID_WIDTH-1:0]     s_axis_tdest,
    // TWAKEUP: is an optional signal used in AXI Stream interfaces to indicate that the transmitter is ready to send
    // data after being in a low-power state. It is typically used in power management scenarios where the transmitter
    // can enter a sleep mode to save power and then assert TWAKEUP when it is ready to resume normal operation.
    // The presence and behavior of TWAKEUP can vary based on the specific implementation and requirements of the system.
    input logic                         s_axis_twakeup,
    // TUSER: is an optional signal used in AXI Stream interfaces to carry user-defined information alongside the
    // primary data. It can be used to convey additional metadata or control information that is not part of the
    // standard AXI Stream signals. The width and meaning of TUSER can vary based on the specific implementation
    // and requirements of the system.
    input logic [AXI_DATA_WIDTH/8-1:0]  s_axis_tuser,

    // ----------------------------------------------------------------------------------------------------------------
    // AXI Stream Output
    // ----------------------------------------------------------------------------------------------------------------
    // TDATA is the primary payload data.
    // The width is a function of the specific implementation and needs to be defined by the designer.
    output  logic [AXI_DATA_WIDTH-1:0]    m_axis_tdata,
    // TVALID: indicates the Transmitter is driving a valid transfer.
    // A transfer takes place when both TVALID and TREADY are asserted.
    output  logic                         m_axis_tvalid,
    // TREADY: indicates the Receiver can accept a transfer in the current cycle.
    // A transfer takes place when both TVALID and TREADY are asserted.
    input   logic                         m_axis_tready,
    // TLAST: indicates the boundary of a packet. The last transfer of a packet is marked by asserting TLAST.
    // This signal is used to indicate the end of a packet or frame in AXI Stream communication.
    output  logic                         m_axis_tlast,

    // ----------------------------------------------------------------------------------------------------------------
    // optional AXI Stream signals
    // ----------------------------------------------------------------------------------------------------------------

    // TKEEP: is a byte qualifier signal that indicates which bytes of the TDATA bus are valid. Each bit in TKEEP
    // corresponds to a byte in TDATA, where a value of '1' indicates that the corresponding byte is valid and should
    // be processed, while a value of '0' indicates that the byte is not valid and can be ignored.
    output  logic [AXI_DATA_WIDTH/8-1:0]  m_axis_tkeep,
    // TSTRB: is a byte strobe signal that indicates which bytes of the TDATA bus are being transferred. Similar to TKEEP,
    //each bit in TSTRB corresponds to a byte in TDATA, where a value of '1' indicates that the corresponding byte is
    //being transferred and should be processed, while a value of '0' indicates that the byte is not being transferred and can be ignored.
    output  logic [AXI_DATA_WIDTH/8-1:0]  m_axis_tstrb,
    // TID: is an optional signal used in AXI Stream interfaces to identify the source of a transaction.
    // It is typically used in systems where multiple masters are present, allowing the receiver to distinguish between
    //different data streams or transactions. The width of TID can vary based on the specific implementation and requirements of the system.
    output  logic [AXI_TID_WIDTH-1:0]     m_axis_tid,
    // TDEST: is an optional signal used in AXI Stream interfaces to specify the destination of a transaction. It is
    //typically used in systems where multiple slaves are present, allowing the transmitter to indicate which slave
    //should receive the data. The width of TDEST can vary based on the specific implementation and requirements of the system.
    output  logic [AXI_TID_WIDTH-1:0]     m_axis_tdest,
    // TWAKEUP: is an optional signal used in AXI Stream interfaces to indicate that the transmitter is ready to send
    // data after being in a low-power state. It is typically used in power management scenarios where the transmitter
    // can enter a sleep mode to save power and then assert TWAKEUP when it is ready to resume normal operation.
    // The presence and behavior of TWAKEUP can vary based on the specific implementation and requirements of the system.
    output  logic                         m_axis_twakeup,
    // TUSER: is an optional signal used in AXI Stream interfaces to carry user-defined information alongside the
    // primary data. It can be used to convey additional metadata or control information that is not part of the
    // standard AXI Stream signals. The width and meaning of TUSER can vary based on the specific implementation
    // and requirements of the system.
    output  logic                         m_axis_tuser,

    // FIFO status signals
    output  logic                         fifo_full,
    output  logic                         fifo_almost_full,
    output  logic                         fifo_empty,
    output  logic [ADDR_WIDTH:0]          fifo_ptr
);


  // PARAMETERS generated from top level parametrs
  localparam int ID_WIDTH   = AXI_TID_WIDTH;
  localparam int DEST_WIDTH = AXI_TID_WIDTH;
  localparam int USER_WIDTH = AXI_DATA_WIDTH/8;
  localparam int KEEP_WIDTH = AXI_DATA_WIDTH/8;

  localparam int KEEP_OFFSET = AXI_DATA_WIDTH;
  localparam int LAST_OFFSET = KEEP_OFFSET + (KEEP_ENABLE ? AXI_DATA_WIDTH/8-1:0);
  localparam int ID_OFFSET   = LAST_OFFSET + (LAST_ENABLE ? 1          : 0);
  localparam int DEST_OFFSET = ID_OFFSET   + (ID_ENABLE   ? ID_WIDTH   : 0);
  localparam int USER_OFFSET = DEST_OFFSET + (DEST_ENABLE ? DEST_WIDTH : 0);
  localparam int WIDTH       = USER_OFFSET + (USER_ENABLE ? USER_WIDTH : 0);

  // Logic signals and registers
  logic [ADDR_WIDTH:0]          wr_ptr_reg              = {ADDR_WIDTH+1{1'b0}};
  logic [ADDR_WIDTH:0]          wr_ptr_commit_reg       = {ADDR_WIDTH+1{1'b0}};
  logic [ADDR_WIDTH:0]          rd_ptr_reg              = {ADDR_WIDTH+1{1'b0}};

  // Memory for the FIFO. The depth and width of the memory are determined by the parameters defined at the beginning of the module.
  (* ramstyle = "no_rw_check" *)
  logic [WIDTH-1:0]             mem                     [(2**ADDR_WIDTH)-1:0];
  logic                         mem_read_data_valid_reg = 1'b0;

  // Pipeline registers for the output AXI Stream signals. The depth of the pipeline is determined by the RAM_PIPELINE parameter.
  (* shreg_extract = "no" *)
  logic [WIDTH-1:0]             m_axis_pipe_reg         [RAM_PIPELINE+1-1:0];
  logic [RAM_PIPELINE+1-1:0]    m_axis_tvalid_pipe_reg = 0;

  // temp axi signals
  logic [AXI_DATA_WIDTH-1:0]    m_axis_tdata_reg;
  logic                         m_axis_tvalid_reg;
  logic                         m_axis_tready_reg;
  logic                         m_axis_tlast_reg;
  logic [AXI_DATA_WIDTH/8-1:0]  m_axis_tkeep_reg;
  logic [AXI_DATA_WIDTH/8-1:0]  m_axis_tstrb_reg;
  logic [AXI_TID_WIDTH-1:0]     m_axis_tid_reg;
  logic [AXI_TID_WIDTH-1:0]     m_axis_tdest_reg;
  logic                         m_axis_twakeup_reg;
  logic                         m_axis_tuser_reg;

  // Fifo count signals
  logic [ADDR_WIDTH:0]          fifo_count;
  logic fifo_full_tmp         = (fifo_count == FIFO_DEPTH) ;
  logic fifo_almost_full_tmp  = (fifo_count >= (FIFO_DEPTH - AFUL_THRESHOLD)) ;
  logic fifo_empty_tmp        = (fifo_count == 0);

  // -----------------------------------------------------------------------------------------------------------------
  // Assign statements
  // ------------------------------------------------------------------------------------------------------------------
  // assign statments for RAM status signals
  assign fifo_full            = fifo_full_tmp;
  assign fifo_almost_full     = fifo_almost_full_tmp;
  assign fifo_empty           = fifo_empty_tmp;

  // Optional signals handlers using ternary operators to assign default values when the signals are not enabled.
  // TODO: update *_reg to be output of fifo
  assign  m_axis_tlast   = m_axis_tlast_reg  ; // LAST_ENABLE    ? m_axis_tlast_reg   : 1'b0;
  assign  m_axis_tkeep   = m_axis_tkeep_reg  ; // KEEP_ENABLE    ? m_axis_tkeep_reg   : {KEEP_WIDTH{1'b0}};
  assign  m_axis_tstrb   = m_axis_tstrb_reg  ; // STRB_ENABLE    ? m_axis_tstrb_reg   : {STRB_WIDTH{1'b0}};
  assign  m_axis_tid     = m_axis_tid_reg    ; // ID_ENABLE      ? m_axis_tid_reg     : {ID_WIDTH{1'b0}};
  assign  m_axis_tdest   = m_axis_tdest_reg  ; // DEST_ENABLE    ? m_axis_tdest_reg   : {DEST_WIDTH{1'b0}};
  assign  m_axis_twakeup = m_axis_twakeup_reg; // WAKEUP_ENABLE  ? m_axis_twakeup_reg : 1'b0;
  assign  m_axis_tuser   = m_axis_tuser_reg  ; // USER_ENABLE    ? m_axis_tuser_reg   : {USER_WIDTH{1'b0}};

  // initiaze checks to make sure the parameters are valid.
  // For example, you can check if the FIFO depth is a power of 2,
  // or if the AXI data width is compatible with the TKEEP signal width.
  initial begin
    if (FIFO_DEPTH <= 0) begin
      $error("FIFO_DEPTH must be greater than 0");
    end
    if (AXI_DATA_WIDTH <= 0) begin
      $error("AXI_DATA_WIDTH must be greater than 0");
    end
    if (AXI_TID_WIDTH < 0) begin
      $error("AXI_TID_WIDTH must be non-negative");
    end
    if (AXI_DATA_WIDTH % 8 != 0) begin
      $error("AXI_DATA_WIDTH must be a multiple of 8 to be compatible with TKEEP signal width");
    end

  end

  // If FIFO is disabled, directly connect the input AXI Stream signals to the output AXI Stream signals.
  // This allows the module to function as a simple pass-through without any buffering or flow control.
  if (!FIFO_ENABLE) begin : FIFO_DISABLED
    // If FIFO is disabled, directly connect the input AXI Stream signals to the output AXI Stream signals.
    assign m_axis_tdata_reg   = s_axis_tdata;
    assign m_axis_tvalid_reg  = s_axis_tvalid;
    assign m_axis_tlast_reg   = s_axis_tlast;
    assign m_axis_tkeep_reg   = s_axis_tkeep;
    assign m_axis_tstrb_reg   = s_axis_tstrb;
    assign m_axis_tid_reg     = s_axis_tid;
    assign m_axis_tdest_reg   = s_axis_tdest;
    assign m_axis_twakeup_reg = s_axis_twakeup;
    assign m_axis_tuser_reg   = s_axis_tuser;
    // TREADY signal can be directly connected as well, since there is no buffering or flow control needed.
    assign s_axis_tready = m_axis_tready;

  end else begin : FIFO_ENABLED
    // If FIFO is enabled, implement the FIFO logic here.
    assign s_axis_tready_reg = !fifo_full; // The FIFO can accept new data when it is not full.
    assign m_axis_tvalid_reg = !fifo_empty; // The FIFO has valid data to output when it is not empty.
    // The output data and control signals (TDATA, TLAST, TKEEP, etc.) should be assigned based on the data stored in the FIFO memory and the current read pointer.
    // You can use the read pointer to access the appropriate entry in the FIFO memory and assign the output signals accordingly.
    assign m_axis_tdata_reg = fifo_tdata[rd_ptr_reg[ADDR_WIDTH-1:0]];
    assign m_axis_tkeep_reg = fifo_tkeep[rd_ptr_reg[ADDR_WIDTH-1:0]];
    assign m_axis_tlast_reg = fifo_tlast[rd_ptr_reg[ADDR_WIDTH-1:0]];
    assign m_axis_tid_reg   = fifo_tid[rd_ptr_reg[ADDR_WIDTH-1:0]];
    assign m_axis_tdest_reg = fifo_tdest[rd_ptr_reg[ADDR_WIDTH-1:0]];
    assign m_axis_tuser_reg = fifo_tuser[rd_ptr_reg[ADDR_WIDTH-1:0]];
    // TWAKEUP can be implemented based on specific requirements, such as asserting it when the FIFO is almost full or when certain conditions are met.
    assign m_axis_twakeup_reg = 1'b0;

  end


/*
  Generate the memory for the FIFO. The depth and width of the memory are determined by the parameters defined at the beginning of the module.
  The FIFO can be implemented using a simple array of registers, where the depth of the FIFO is determined by the FIFO_DEPTH parameter and the width of each entry is determined by the AXI_DATA_WIDTH parameter.
*/
  // (* ram_style = "distributed", ramstyle = "no_rw_check, mlab" *)
  logic [AXI_DATA_WIDTH-1:0]  fifo_tdata  [2**ADDR_WIDTH-1:0];
  logic [KEEP_WIDTH-1:0]      fifo_tkeep  [2**ADDR_WIDTH-1:0];
  logic                       fifo_tlast  [2**ADDR_WIDTH-1:0];
  logic [ID_WIDTH-1:0]        fifo_tid    [2**ADDR_WIDTH-1:0];
  logic [DEST_WIDTH-1:0]      fifo_tdest  [2**ADDR_WIDTH-1:0];
  logic [USER_WIDTH-1:0]      fifo_tuser  [2**ADDR_WIDTH-1:0];

  // process to handle poinrers and FIFO status signals
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      // Reset logic: Initialize pointers and status signals
      wr_ptr_reg <= {ADDR_WIDTH+1{1'b0}};
      rd_ptr_reg <= {ADDR_WIDTH+1{1'b0}};
      fifo_count <= {ADDR_WIDTH+1{1'b0}};
    end else begin
      // Write logic: Handle incoming data and update write pointer and FIFO count
      if (s_axis_tvalid && s_axis_tready) begin
        // Write data to FIFO memory
        fifo_tdata[wr_ptr_reg[ADDR_WIDTH-1:0]]  <= s_axis_tdata;
        fifo_tkeep[wr_ptr_reg[ADDR_WIDTH-1:0]]  <= s_axis_tkeep;
        fifo_tlast[wr_ptr_reg[ADDR_WIDTH-1:0]]  <= s_axis_tlast;
        fifo_tid[wr_ptr_reg[ADDR_WIDTH-1:0]]    <= s_axis_tid;
        fifo_tdest[wr_ptr_reg[ADDR_WIDTH-1:0]]  <= s_axis_tdest;
        fifo_tuser[wr_ptr_reg[ADDR_WIDTH-1:0]]  <= s_axis_tuser;
        // Update write pointer and FIFO count
        wr_ptr_reg <= wr_ptr_reg + 1;
        fifo_ptr <= fifo_ptr + 1;
      end

      // Read logic: Handle outgoing data and update read pointer and FIFO count
      // only alloww reading from the fifo when the threshold is met, which means there are enough entries in the fifo to meet the threshold requirement.
      if (m_axis_tvalid && m_axis_tready && fifo_ptr > FIFO_THRESHOLD) begin
        // Update read pointer and FIFO count
        rd_ptr_reg <= rd_ptr_reg + 1;
        fifo_ptr <= fifo_ptr - 1;
      end
    end
  end


endmodule