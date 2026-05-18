module uart_spi_ascii_art #(
    parameter clk_freq = 50_000_000,
    parameter baud_rate = 115200
)(
    input wire clk,
    input wire rst_n,
    input wire tx_send,
    input wire [7:0] tx_data,
    output wire tx_data_out,
    output wire tx_busy
);

    localparam div_counter = clk_freq / baud_rate - 1; // 433

    reg [8:0] cycle_counter;
    reg [3:0] bit_index;
    
    reg tx_data_out_q;
    assign tx_data_out = tx_data_out_q; 

    reg [9:0] tx_shift_reg;
    reg state;
    
    assign tx_busy = state;
    
    always @(posedge clk) begin
        if (!rst_n) begin
            cycle_counter <= 0;
            bit_index <= 0;
            tx_shift_reg <= 0;
            state <= 0;
            tx_data_out_q <= 1'b1; // Idle is high
        end
        else begin
            if (state == 1) begin // start transaction
                if (cycle_counter == div_counter) begin
                    tx_data_out_q <= tx_shift_reg[bit_index];
                    cycle_counter <= 0;
                    if (bit_index == 9) begin
                        state <= 0;
                        bit_index <= 0;
                        tx_data_out_q <= 1;
                    end else begin
                        bit_index <= bit_index + 1;
                    end
                end
                else begin
                    cycle_counter <= cycle_counter + 1;
                end
            end
            else if (state == 0) begin // Not sending, wait for tx_send signal
                tx_data_out_q <= 1'b1;
                if (tx_send) begin
                    bit_index <= 0;
                    cycle_counter <= div_counter; // Load to maximum value, next clock cycle will send first byte immediately
                    state <= 1;
                    tx_shift_reg <= {1'b1, tx_data, 1'b0};
                end
                else begin
                    // Continue to wait for tx_send signal
                    cycle_counter <= 0;
                    bit_index <= 0;
                    tx_shift_reg <= 0;
                    state <= 0;
                end 
            end
        end
    end 

endmodule