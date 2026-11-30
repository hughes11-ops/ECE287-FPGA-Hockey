module ps2_receiver (
    input wire clk,
    input wire ps2_clk,
    input wire ps2_data,

    output reg [7:0] scan_code,
    output reg scan_valid
);

    reg [2:0] clk_sync = 3'b111;
    reg [2:0] data_sync = 3'b111;

    reg [10:0] shift = 0;
    reg [3:0] bit_count = 0;

    always @(posedge clk) begin

        clk_sync <= {clk_sync[1:0], ps2_clk};
        data_sync <= {data_sync[1:0], ps2_data};

        scan_valid <= 1'b0;

        // Detect falling edge of PS/2 clock
        if (clk_sync[2:1] == 2'b10) begin

            if (bit_count == 0) begin

                // Start bit
                if (data_sync[2] == 1'b0)
                    bit_count <= 1;

            end else begin

                shift[bit_count-1] <= data_sync[2];

                if (bit_count == 10) begin

                    // Stop bit received
                    if (data_sync[2] == 1'b1) begin
                        scan_code <= shift[7:0];
                        scan_valid <= 1'b1;
                    end

                    bit_count <= 0;

                end else begin
                    bit_count <= bit_count + 1'b1;
                end

            end
        end
    end

endmodule


module keyboard_input (
    input wire clk,
    input wire ps2_clk,
    input wire ps2_data,

    output reg p1_up,
    output reg p1_down,
    output reg p1_left,
    output reg p1_right,
    output reg p1_shoot,

    output reg p2_up,
    output reg p2_down,
    output reg p2_left,
    output reg p2_right,
    output reg p2_shoot,
	 
	 output reg start_game
);

    wire [7:0] scan_code;
    wire scan_valid;

    reg extended = 0;
    reg break_code = 0;

    ps2_receiver receiver (
        .clk(clk),
        .ps2_clk(ps2_clk),
        .ps2_data(ps2_data),
        .scan_code(scan_code),
        .scan_valid(scan_valid)
    );

    initial begin
        p1_up = 0;
        p1_down = 0;
        p1_left = 0;
        p1_right = 0;
        p1_shoot = 0;

        p2_up = 0;
        p2_down = 0;
        p2_left = 0;
        p2_right = 0;
        p2_shoot = 0;
		  start_game = 0;
    end

    always @(posedge clk) begin

        if (scan_valid) begin

            if (scan_code == 8'hE0) begin
                extended <= 1'b1;
            end

            else if (scan_code == 8'hF0) begin
                break_code <= 1'b1;
            end

            else begin

                if (!extended) begin

                    case (scan_code)

                        // Player 1 WASD
                        8'h1D: p1_up    <= !break_code; // W
                        8'h1B: p1_down  <= !break_code; // S
                        8'h1C: p1_left  <= !break_code; // A
                        8'h23: p1_right <= !break_code; // D

                        // Player 1 shoot
                        8'h29: p1_shoot <= !break_code; // Space

                        // Player 2 shoot
                        8'h5A: p2_shoot <= !break_code; // Enter
								
								// Start Game
								8'h4D: start_game <= !break_code; // P

                        default: ;

                    endcase

                end else begin

                    // Player 2 arrow keys
                    case (scan_code)

                        8'h75: p2_up    <= !break_code;
                        8'h72: p2_down  <= !break_code;
                        8'h6B: p2_left  <= !break_code;
                        8'h74: p2_right <= !break_code;

                        default: ;

                    endcase

                end

                extended <= 1'b0;
                break_code <= 1'b0;

            end
        end
    end

endmodule