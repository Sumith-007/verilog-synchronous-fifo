module synchronous_fifo #(
    parameter DATA_WIDTH=8,
    parameter FIFO_DEPTH=8
)(
    input wire clk,
    input wire rst,

    input wire rd_en,
    input wire wr_en,

    input wire [DATA_WIDTH-1:0]data_in,

    output reg [DATA_WIDTH-1:0]data_out,
    output wire full,
    output wire empty
);

reg [DATA_WIDTH-1:0] mem [0:FIFO_DEPTH-1];

reg [$clog2(FIFO_DEPTH):0] wr_ptr;
reg [$clog2(FIFO_DEPTH):0] rd_ptr;

wire write_accepted;
wire read_accepted;

assign write_accepted= wr_en && !full;
assign read_accepted = rd_en && !empty;

always @(posedge clk) begin
    if(rst)begin
        wr_ptr<=0;
        rd_ptr<=0;
        data_out<=0;
    end
    else begin
        if(write_accepted)
            mem[wr_ptr[2:0]]<=data_in;

        if(write_accepted)
            wr_ptr<=wr_ptr+1;

        if(read_accepted)
            data_out <= mem[rd_ptr[2:0]];
            

        if(read_accepted)
            rd_ptr<=rd_ptr+1;
    end
end

assign empty = (wr_ptr == rd_ptr);

assign full = (wr_ptr[3]!=rd_ptr[3]) && (wr_ptr[2:0] == rd_ptr[2:0]);

endmodule
