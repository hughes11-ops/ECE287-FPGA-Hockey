
module puck_physics (
    input wire clk,
    input wire reset_n,
    input wire move_tick,

    input wire shoot_red,
    input wire shoot_blue,

    input wire [9:0] p1_x,
    input wire [9:0] p1_y,
    input wire [9:0] p2_x,
    input wire [9:0] p2_y,

    input wire signed [1:0] p1_dir_x,
    input wire signed [1:0] p1_dir_y,
    input wire signed [1:0] p2_dir_x,
    input wire signed [1:0] p2_dir_y,

    output reg [9:0] puck_x,
    output reg [9:0] puck_y,

    // NEW: SCORE OUTPUTS
    output reg [3:0] score_red,
    output reg [3:0] score_blue,

    // NEW: GOAL RESET SIGNAL
    output reg goal_scored
);

    // -----------------------------------------
    // POSSESSION STATES
    // -----------------------------------------

    localparam FREE = 2'd0;
    localparam RED  = 2'd1;
    localparam BLUE = 2'd2;

    reg [1:0] possession;

    reg signed [4:0] velocity_x;
    reg signed [4:0] velocity_y;


    // -----------------------------------------
    // PLAYER SHOOTING DIRECTIONS
    // -----------------------------------------

    wire signed [1:0] red_dx =
        (p1_dir_x == 0 && p1_dir_y == 0) ? 2'sd1 : p1_dir_x;

    wire signed [1:0] red_dy =
        (p1_dir_x == 0 && p1_dir_y == 0) ? 2'sd0 : p1_dir_y;

    wire signed [1:0] blue_dx =
        (p2_dir_x == 0 && p2_dir_y == 0) ? -2'sd1 : p2_dir_x;

    wire signed [1:0] blue_dy =
        (p2_dir_x == 0 && p2_dir_y == 0) ? 2'sd0 : p2_dir_y;


    // Extend directions to 11 bits
    wire signed [10:0] rdx =
        {{9{red_dx[1]}}, red_dx};

    wire signed [10:0] rdy =
        {{9{red_dy[1]}}, red_dy};

    wire signed [10:0] bdx =
        {{9{blue_dx[1]}}, blue_dx};

    wire signed [10:0] bdy =
        {{9{blue_dy[1]}}, blue_dy};


    // -----------------------------------------
    // PUCK POSITION WHILE ATTACHED TO PLAYER
    // -----------------------------------------

    wire signed [10:0] red_hold_x =
        $signed({1'b0,p1_x}) + (rdx * 11'sd20);

    wire signed [10:0] red_hold_y =
        $signed({1'b0,p1_y}) + (rdy * 11'sd20);

    wire signed [10:0] blue_hold_x =
        $signed({1'b0,p2_x}) + (bdx * 11'sd20);

    wire signed [10:0] blue_hold_y =
        $signed({1'b0,p2_y}) + (bdy * 11'sd20);


    // -----------------------------------------
    // SHOOTING POSITIONS
    // -----------------------------------------

    wire signed [10:0] red_launch_x =
        $signed({1'b0,p1_x}) + (rdx * 11'sd26);

    wire signed [10:0] red_launch_y =
        $signed({1'b0,p1_y}) + (rdy * 11'sd26);

    wire signed [10:0] blue_launch_x =
        $signed({1'b0,p2_x}) + (bdx * 11'sd26);

    wire signed [10:0] blue_launch_y =
        $signed({1'b0,p2_y}) + (bdy * 11'sd26);


    // -----------------------------------------
    // SHOOTING VELOCITIES
    // -----------------------------------------

    wire signed [4:0] red_vx =
        red_dx * ((red_dx != 0 && red_dy != 0) ? 5'sd3 : 5'sd5);

    wire signed [4:0] red_vy =
        red_dy * ((red_dx != 0 && red_dy != 0) ? 5'sd3 : 5'sd5);

    wire signed [4:0] blue_vx =
        blue_dx * ((blue_dx != 0 && blue_dy != 0) ? 5'sd3 : 5'sd5);

    wire signed [4:0] blue_vy =
        blue_dy * ((blue_dx != 0 && blue_dy != 0) ? 5'sd3 : 5'sd5);


    // -----------------------------------------
    // PUCK MOVEMENT CALCULATIONS
    // -----------------------------------------

    wire signed [10:0] candidate_x =
        $signed({1'b0,puck_x}) + velocity_x;

    wire signed [10:0] candidate_y =
        $signed({1'b0,puck_y}) + velocity_y;


    // -----------------------------------------
    // GOAL DETECTION
    // -----------------------------------------

    // Puck radius is 7 pixels.
    // These limits keep the puck inside the
    // visible goal opening.

    wire puck_in_goal_height =
        (candidate_y >= 197 && candidate_y <= 283);

    // Blue scores in the LEFT goal.
    wire left_goal =
        (candidate_x <= 39) &&
        (velocity_x < 0) &&
        puck_in_goal_height;

    // Red scores in the RIGHT goal.
    wire right_goal =
        (candidate_x >= 601) &&
        (velocity_x > 0) &&
        puck_in_goal_height;


    // -----------------------------------------
    // PUCK-PLAYER COLLISION DETECTION
    // -----------------------------------------

    wire signed [10:0] red_hit_dx =
        candidate_x - $signed({1'b0,p1_x});

    wire signed [10:0] red_hit_dy =
        candidate_y - $signed({1'b0,p1_y});

    wire signed [10:0] blue_hit_dx =
        candidate_x - $signed({1'b0,p2_x});

    wire signed [10:0] blue_hit_dy =
        candidate_y - $signed({1'b0,p2_y});

    wire red_hit =
        (red_hit_dx >= -23 && red_hit_dx <= 23) &&
        (red_hit_dy >= -23 && red_hit_dy <= 23);

    wire blue_hit =
        (blue_hit_dx >= -23 && blue_hit_dx <= 23) &&
        (blue_hit_dy >= -23 && blue_hit_dy <= 23);


    // -----------------------------------------
    // PLAYER-PLAYER CONTACT / STEAL DETECTION
    // -----------------------------------------

    wire signed [10:0] player_dx =
        $signed({1'b0,p1_x}) -
        $signed({1'b0,p2_x});

    wire signed [10:0] player_dy =
        $signed({1'b0,p1_y}) -
        $signed({1'b0,p2_y});

    wire players_touching =
        (player_dx >= -34 && player_dx <= 34) &&
        (player_dy >= -34 && player_dy <= 34);


    // -----------------------------------------
    // MAIN PUCK PHYSICS
    // -----------------------------------------

    always @(posedge clk or negedge reset_n) begin

        if (!reset_n) begin

            puck_x <= 320;
            puck_y <= 240;

            velocity_x <= 0;
            velocity_y <= 0;

            possession <= FREE;

            score_red <= 0;
            score_blue <= 0;

            goal_scored <= 0;

        end

        else begin

            // Clear goal signal by default.
            goal_scored <= 0;

            if (move_tick) begin

                // =================================
                // RED HAS POSSESSION
                // =================================

                if (possession == RED) begin

                    if (shoot_red) begin

                        possession <= FREE;

                        if (red_launch_x < 42)
                            puck_x <= 42;
                        else if (red_launch_x > 598)
                            puck_x <= 598;
                        else
                            puck_x <= red_launch_x[9:0];

                        if (red_launch_y < 47)
                            puck_y <= 47;
                        else if (red_launch_y > 433)
                            puck_y <= 433;
                        else
                            puck_y <= red_launch_y[9:0];

                        velocity_x <= red_vx;
                        velocity_y <= red_vy;

                    end

                    else if (players_touching) begin

                        possession <= BLUE;

                        velocity_x <= 0;
                        velocity_y <= 0;

                        if (blue_hold_x < 42)
                            puck_x <= 42;
                        else if (blue_hold_x > 598)
                            puck_x <= 598;
                        else
                            puck_x <= blue_hold_x[9:0];

                        if (blue_hold_y < 47)
                            puck_y <= 47;
                        else if (blue_hold_y > 433)
                            puck_y <= 433;
                        else
                            puck_y <= blue_hold_y[9:0];

                    end

                    else begin

                        if (red_hold_x < 42)
                            puck_x <= 42;
                        else if (red_hold_x > 598)
                            puck_x <= 598;
                        else
                            puck_x <= red_hold_x[9:0];

                        if (red_hold_y < 47)
                            puck_y <= 47;
                        else if (red_hold_y > 433)
                            puck_y <= 433;
                        else
                            puck_y <= red_hold_y[9:0];

                    end

                end


                // =================================
                // BLUE HAS POSSESSION
                // =================================

                else if (possession == BLUE) begin

                    if (shoot_blue) begin

                        possession <= FREE;

                        if (blue_launch_x < 42)
                            puck_x <= 42;
                        else if (blue_launch_x > 598)
                            puck_x <= 598;
                        else
                            puck_x <= blue_launch_x[9:0];

                        if (blue_launch_y < 47)
                            puck_y <= 47;
                        else if (blue_launch_y > 433)
                            puck_y <= 433;
                        else
                            puck_y <= blue_launch_y[9:0];

                        velocity_x <= blue_vx;
                        velocity_y <= blue_vy;

                    end

                    else if (players_touching) begin

                        possession <= RED;

                        velocity_x <= 0;
                        velocity_y <= 0;

                        if (red_hold_x < 42)
                            puck_x <= 42;
                        else if (red_hold_x > 598)
                            puck_x <= 598;
                        else
                            puck_x <= red_hold_x[9:0];

                        if (red_hold_y < 47)
                            puck_y <= 47;
                        else if (red_hold_y > 433)
                            puck_y <= 433;
                        else
                            puck_y <= red_hold_y[9:0];

                    end

                    else begin

                        if (blue_hold_x < 42)
                            puck_x <= 42;
                        else if (blue_hold_x > 598)
                            puck_x <= 598;
                        else
                            puck_x <= blue_hold_x[9:0];

                        if (blue_hold_y < 47)
                            puck_y <= 47;
                        else if (blue_hold_y > 433)
                            puck_y <= 433;
                        else
                            puck_y <= blue_hold_y[9:0];

                    end

                end


                // =================================
                // FREE PUCK
                // =================================

                else begin

                    // -----------------------------
                    // GOAL DETECTION
                    // -----------------------------

                    if (left_goal) begin

                        score_blue <= score_blue + 1'b1;
                        goal_scored <= 1'b1;

                        puck_x <= 320;
                        puck_y <= 240;

                        velocity_x <= 0;
                        velocity_y <= 0;

                        possession <= FREE;

                    end

                    else if (right_goal) begin

                        score_red <= score_red + 1'b1;
                        goal_scored <= 1'b1;

                        puck_x <= 320;
                        puck_y <= 240;

                        velocity_x <= 0;
                        velocity_y <= 0;

                        possession <= FREE;

                    end


                    // -----------------------------
                    // RED PICKS UP PUCK
                    // -----------------------------

                    else if (red_hit) begin

                        possession <= RED;

                        velocity_x <= 0;
                        velocity_y <= 0;

                        if (red_hold_x < 42)
                            puck_x <= 42;
                        else if (red_hold_x > 598)
                            puck_x <= 598;
                        else
                            puck_x <= red_hold_x[9:0];

                        if (red_hold_y < 47)
                            puck_y <= 47;
                        else if (red_hold_y > 433)
                            puck_y <= 433;
                        else
                            puck_y <= red_hold_y[9:0];

                    end


                    // -----------------------------
                    // BLUE PICKS UP PUCK
                    // -----------------------------

                    else if (blue_hit) begin

                        possession <= BLUE;

                        velocity_x <= 0;
                        velocity_y <= 0;

                        if (blue_hold_x < 42)
                            puck_x <= 42;
                        else if (blue_hold_x > 598)
                            puck_x <= 598;
                        else
                            puck_x <= blue_hold_x[9:0];

                        if (blue_hold_y < 47)
                            puck_y <= 47;
                        else if (blue_hold_y > 433)
                            puck_y <= 433;
                        else
                            puck_y <= blue_hold_y[9:0];

                    end


                    // -----------------------------
                    // FREE PUCK MOVEMENT
                    // -----------------------------

                    else if (velocity_x != 0 || velocity_y != 0) begin

                        // LEFT WALL
                        // Do not bounce if puck is entering
                        // the left goal opening.

                        if (candidate_x <= 42 &&
                            velocity_x < 0 &&
                            !puck_in_goal_height) begin

                            puck_x <= 42;
                            velocity_x <= -velocity_x;

                        end

                        // RIGHT WALL
                        // Do not bounce if puck is entering
                        // the right goal opening.

                        else if (candidate_x >= 598 &&
                                 velocity_x > 0 &&
                                 !puck_in_goal_height) begin

                            puck_x <= 598;
                            velocity_x <= -velocity_x;

                        end

                        else begin

                            puck_x <= candidate_x[9:0];

                        end


                        // TOP WALL

                        if (candidate_y <= 47 && velocity_y < 0) begin

                            puck_y <= 47;
                            velocity_y <= -velocity_y;

                        end

                        // BOTTOM WALL

                        else if (candidate_y >= 433 && velocity_y > 0) begin

                            puck_y <= 433;
                            velocity_y <= -velocity_y;

                        end

                        else begin

                            puck_y <= candidate_y[9:0];

                        end

                    end

                end

            end

        end

    end

endmodule
