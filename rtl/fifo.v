/*
 * Synchronous FIFO (First In, First Out) Buffer
 * 
 * Generic parameterized FIFO with configurable width and depth
 * Suitable for clock domain crossing when both clocks are derived from same source
 */

module fifo #(
    parameter DATA_WIDTH = 8,
    parameter FIFO_DEPTH = 16
) (
    input clk,
    input reset,
    
    // Write interface
    input wr_en,
    input [DATA_WIDTH-1:0] wr_data,
    output reg full,
    output reg [3:0] wr_count,
    
    // Read interface
    input rd_en,
    output reg [DATA_WIDTH-1:0] rd_data,
    output reg empty,
    output reg [3:0] rd_count
);

    // Memory array
    reg [DATA_WIDTH-1:0] memory [0:FIFO_DEPTH-1];
    
    // Pointers
    reg [$clog2(FIFO_DEPTH)-1:0] wr_ptr;
    reg [$clog2(FIFO_DEPTH)-1:0] rd_ptr;
    reg [$clog2(FIFO_DEPTH):0] count;  // One extra bit to distinguish full from empty
    
    // Calculate full and empty
    always @(*) begin
        full = (count == FIFO_DEPTH);
        empty = (count == 0);
        wr_count = count[$clog2(FIFO_DEPTH)-1:0];
        rd_count = count[$clog2(FIFO_DEPTH)-1:0];
    end
    
    // Write logic
    always @(posedge clk or negedge reset) begin
        if (!reset) begin
            wr_ptr <= 0;
            memory[0] <= 0;
        end
        else if (wr_en && !full) begin
            memory[wr_ptr] <= wr_data;
            wr_ptr <= wr_ptr + 1;
        end
    end
    
    // Read logic
    always @(posedge clk or negedge reset) begin
        if (!reset) begin
            rd_ptr <= 0;
        end
        else begin
            if (rd_en && !empty) begin
                rd_ptr <= rd_ptr + 1;
            end
        end
    end
    
    // Read data is available combinationally
    assign rd_data = memory[rd_ptr];
    
    // Count logic (tracks number of items in FIFO)
    always @(posedge clk or negedge reset) begin
        if (!reset) begin
            count <= 0;
        end
        else begin
            case ({wr_en && !full, rd_en && !empty})
                2'b01: count <= count - 1;      // Read only
                2'b10: count <= count + 1;      // Write only
                2'b11: count <= count;          // Read and write (no change)
                2'b00: count <= count;          // No operation
            endcase
        end
    end

endmodule
