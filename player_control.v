
module player_control (
    input wire clk,
    input wire reset_n,
    input wire move_tick,
    input wire goal_reset,

    input wire p1_up,
    input wire p1_down,
    input wire p1_left,
    input wire p1_right,

    input wire p2_up,
    input wire p2_down,
    input wire p2_left,
    input wire p2_right,

    output reg [9:0] p1_x = 220,
    output reg [9:0] p1_y = 240,
    output reg [9:0] p2_x = 420,
    output reg [9:0] p2_y = 240,

    output reg signed [1:0] p1_dir_x = 0,
    output reg signed [1:0] p1_dir_y = 0,
    output reg signed [1:0] p2_dir_x = 0,
    output reg signed [1:0] p2_dir_y = 0
);

    reg [9:0] next_p1_x, next_p1_y;
    reg [9:0] next_p2_x, next_p2_y;

    reg prev_p1_up, prev_p1_down;
    reg prev_p1_left, prev_p1_right;
    reg prev_p2_up, prev_p2_down;
    reg prev_p2_left, prev_p2_right;

    always @(*) begin
        next_p1_x = p1_x;
        next_p1_y = p1_y;
        next_p2_x = p2_x;
        next_p2_y = p2_y;

        if (p1_up && !p1_down && p1_y > 47)
            next_p1_y = p1_y - 3;
        else if (p1_down && !p1_up && p1_y < 433)
            next_p1_y = p1_y + 3;

        if (p1_left && !p1_right && p1_x > 42)
            next_p1_x = p1_x - 3;
        else if (p1_right && !p1_left && p1_x < 598)
            next_p1_x = p1_x + 3;

        if (p2_up && !p2_down && p2_y > 47)
            next_p2_y = p2_y - 3;
        else if (p2_down && !p2_up && p2_y < 433)
            next_p2_y = p2_y + 3;

        if (p2_left && !p2_right && p2_x > 42)
            next_p2_x = p2_x - 3;
        else if (p2_right && !p2_left && p2_x < 598)
            next_p2_x = p2_x + 3;
    end

    wire signed [10:0] dx =
        $signed({1'b0,next_p1_x}) -
        $signed({1'b0,next_p2_x});

    wire signed [10:0] dy =
        $signed({1'b0,next_p1_y}) -
        $signed({1'b0,next_p2_y});

    wire collision =
        (dx > -32 && dx < 32) &&
        (dy > -32 && dy < 32);

    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            p1_x <= 220;
            p1_y <= 240;
            p2_x <= 420;
            p2_y <= 240;

            p1_dir_x <= 0;
            p1_dir_y <= 0;
            p2_dir_x <= 0;
            p2_dir_y <= 0;

            prev_p1_up <= 0;
            prev_p1_down <= 0;
            prev_p1_left <= 0;
            prev_p1_right <= 0;
            prev_p2_up <= 0;
            prev_p2_down <= 0;
            prev_p2_left <= 0;
            prev_p2_right <= 0;
        end

        // Reset positions after a goal
        else if (goal_reset) begin
            p1_x <= 220;
            p1_y <= 240;
            p2_x <= 420;
            p2_y <= 240;

            p1_dir_x <= 0;
            p1_dir_y <= 0;
            p2_dir_x <= 0;
            p2_dir_y <= 0;

            prev_p1_up <= 0;
            prev_p1_down <= 0;
            prev_p1_left <= 0;
            prev_p1_right <= 0;
            prev_p2_up <= 0;
            prev_p2_down <= 0;
            prev_p2_left <= 0;
            prev_p2_right <= 0;
        end

        else if (move_tick) begin
            prev_p1_up <= p1_up;
            prev_p1_down <= p1_down;
            prev_p1_left <= p1_left;
            prev_p1_right <= p1_right;

            prev_p2_up <= p2_up;
            prev_p2_down <= p2_down;
            prev_p2_left <= p2_left;
            prev_p2_right <= p2_right;

            if (!collision) begin
                p1_x <= next_p1_x;
                p1_y <= next_p1_y;
                p2_x <= next_p2_x;
                p2_y <= next_p2_y;
            end

            if ((p1_up && !prev_p1_up) ||
                (p1_down && !prev_p1_down) ||
                (p1_left && !prev_p1_left) ||
                (p1_right && !prev_p1_right)) begin

                if (p1_right && !p1_left)
                    p1_dir_x <= 1;
                else if (p1_left && !p1_right)
                    p1_dir_x <= -1;
                else
                    p1_dir_x <= 0;

                if (p1_down && !p1_up)
                    p1_dir_y <= 1;
                else if (p1_up && !p1_down)
                    p1_dir_y <= -1;
                else
                    p1_dir_y <= 0;
            end

            if ((p2_up && !prev_p2_up) ||
                (p2_down && !prev_p2_down) ||
                (p2_left && !prev_p2_left) ||
                (p2_right && !prev_p2_right)) begin

                if (p2_right && !p2_left)
                    p2_dir_x <= 1;
                else if (p2_left && !p2_right)
                    p2_dir_x <= -1;
                else
                    p2_dir_x <= 0;

                if (p2_down && !p2_up)
                    p2_dir_y <= 1;
                else if (p2_up && !p2_down)
                    p2_dir_y <= -1;
                else
                    p2_dir_y <= 0;
            end
        end
    end
endmodule
