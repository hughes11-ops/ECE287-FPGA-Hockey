
module game_fsm (
    input wire clk,
    input wire reset_n,

    input wire start_game,
    input wire goal_scored,

    input wire [3:0] score_red,
    input wire [3:0] score_blue,

    output reg game_active,
    output reg overtime,
    output reg game_over,

    output reg [1:0] winner,

    output reg [6:0] minutes,
    output reg [5:0] seconds
);

    // GAME STATES
    localparam START     = 2'b00;
    localparam REGULATION = 2'b01;
    localparam OVERTIME  = 2'b10;
    localparam GAME_OVER = 2'b11;

    reg [1:0] state;

    // 50 MHz clock counter
    reg [25:0] clock_counter;

    localparam ONE_SECOND = 26'd49_999_999;

    // -----------------------------------------
    // GAME STATE MACHINE AND TIMER
    // -----------------------------------------

    always @(posedge clk or negedge reset_n) begin

        if (!reset_n) begin
            state         <= START;
            clock_counter <= 0;

            minutes       <= 7'd2;
            seconds       <= 6'd0;

            winner        <= 2'b00;

        end
        else begin

            case (state)

                // ---------------------------------
                // START SCREEN
                // ---------------------------------
                START: begin

                    clock_counter <= 0;
                    minutes <= 7'd2;
                    seconds <= 6'd0;

                    if (start_game) begin
                        state <= REGULATION;
                    end

                end


                // ---------------------------------
                // REGULATION
                // ---------------------------------
                REGULATION: begin

                    if (clock_counter == ONE_SECOND) begin

                        clock_counter <= 0;

                        if (seconds == 0) begin

                            if (minutes > 0) begin
                                minutes <= minutes - 1'b1;
                                seconds <= 59;
                            end

                        end
                        else begin
                            seconds <= seconds - 1'b1;
                        end

                    end
                    else begin
                        clock_counter <= clock_counter + 1'b1;
                    end

                    // Time has expired
                    if (minutes == 0 && seconds == 0) begin

                        clock_counter <= 0;

                        if (score_red == score_blue) begin
                            state <= OVERTIME;
                        end
                        else begin
                            state <= GAME_OVER;

                            if (score_red > score_blue)
                                winner <= 2'b01;
                            else
                                winner <= 2'b10;
                        end

                    end

                end


                // ---------------------------------
                // UNLIMITED SUDDEN-DEATH OVERTIME
                // ---------------------------------
                OVERTIME: begin

                    clock_counter <= 0;

                    if (goal_scored) begin

                        if (score_red > score_blue) begin
                            winner <= 2'b01;
                            state <= GAME_OVER;
                        end
                        else if (score_blue > score_red) begin
                            winner <= 2'b10;
                            state <= GAME_OVER;
                        end

                    end

                end


                // ---------------------------------
                // GAME OVER
                // ---------------------------------
                GAME_OVER: begin

                    clock_counter <= 0;

                end

                default: begin
                    state <= START;
                end

            endcase

        end
    end


    // -----------------------------------------
    // STATE OUTPUTS
    // -----------------------------------------

    always @(*) begin

        game_active = 1'b0;
        overtime    = 1'b0;
        game_over   = 1'b0;

        case (state)

            REGULATION: begin
                game_active = 1'b1;
            end

            OVERTIME: begin
                game_active = 1'b1;
                overtime = 1'b1;
            end

            GAME_OVER: begin
                game_over = 1'b1;
            end

            default: begin
                // START state
            end

        endcase

    end

endmodule
