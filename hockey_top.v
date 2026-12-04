
module Hockey_Top (

    input wire CLOCK_50,

    input wire PS2_CLK,
    input wire PS2_DAT,
    input wire [3:0] KEY,
	 input wire [9:0] SW,

    output wire VGA_CLK,
    output wire VGA_HS,
    output wire VGA_VS,
    output wire VGA_BLANK_N,
    output wire VGA_SYNC_N,

    output wire [7:0] VGA_R,
    output wire [7:0] VGA_G,
    output wire [7:0] VGA_B

);

    // ------------------------------------------------
    // VGA PIXEL CLOCK
    // ------------------------------------------------

    reg pixel_clk = 0;

    always @(posedge CLOCK_50)
        pixel_clk <= ~pixel_clk;

    assign VGA_CLK = pixel_clk;
    assign VGA_SYNC_N = 1'b0;

    wire [9:0] pixel_x;
    wire [9:0] pixel_y;
    wire video_on;

    vga_controller vga (
        .clk(pixel_clk),
        .reset(1'b0),
        .pixel_x(pixel_x),
        .pixel_y(pixel_y),
        .hsync(VGA_HS),
        .vsync(VGA_VS),
        .video_on(video_on)
    );

    assign VGA_BLANK_N = video_on;


    // ------------------------------------------------
    // KEYBOARD INPUT
    // ------------------------------------------------

    wire p1_up, p1_down, p1_left, p1_right;
    wire p1_shoot;

    wire p2_up, p2_down, p2_left, p2_right;
    wire p2_shoot;
	 
	 wire start_game;

    keyboard_input keyboard (
        .clk(CLOCK_50),
        .ps2_clk(PS2_CLK),
        .ps2_data(PS2_DAT),

        .p1_up(p1_up),
        .p1_down(p1_down),
        .p1_left(p1_left),
        .p1_right(p1_right),
        .p1_shoot(p1_shoot),

        .p2_up(p2_up),
        .p2_down(p2_down),
        .p2_left(p2_left),
        .p2_right(p2_right),
        .p2_shoot(p2_shoot),
		  .start_game(start_game)
    );


    // ------------------------------------------------
    // GAME STATE MACHINE
    // ------------------------------------------------

    wire game_active;
    wire overtime;
    wire game_over;

    wire [1:0] winner;

    wire [6:0] minutes;
    wire [5:0] seconds;

    game_fsm game (
        .clk(CLOCK_50),
        .reset_n(KEY[0]),

        // KEY[1] starts the game
        .start_game(start_game),

        .goal_scored(goal_scored),

        .score_red(score_red),
        .score_blue(score_blue),

        .game_active(game_active),
        .overtime(overtime),
        .game_over(game_over),

        .winner(winner),

        .minutes(minutes),
        .seconds(seconds)
    );


    // ------------------------------------------------
    // 60 HZ MOVEMENT CLOCK ENABLE
    // ------------------------------------------------

    reg [19:0] move_counter = 0;
    reg move_tick = 0;

    always @(posedge CLOCK_50) begin

        move_tick <= 0;

        if (move_counter >= 833332) begin
            move_counter <= 0;
            move_tick <= 1;
        end
        else begin
            move_counter <= move_counter + 1'b1;
        end

    end

    // Only allow movement during active gameplay
    wire gameplay_tick = move_tick && game_active;


    // ------------------------------------------------
    // PLAYER POSITIONS AND SCORE SIGNALS
    // ------------------------------------------------

    wire [9:0] p1_x, p1_y;
    wire [9:0] p2_x, p2_y;

    wire signed [1:0] p1_dir_x, p1_dir_y;
    wire signed [1:0] p2_dir_x, p2_dir_y;

    wire [9:0] puck_x;
    wire [9:0] puck_y;
	 wire mega_puck;
	 assign mega_puck = &SW[9:0];

    wire [3:0] score_red;
    wire [3:0] score_blue;

    wire goal_scored;
	 
	 wire start_screen;
	 assign start_screen = !game_active && !game_over;


    // ------------------------------------------------
    // PLAYER CONTROL
    // ------------------------------------------------

    player_control players (

        .clk(CLOCK_50),
        .reset_n(KEY[0]),
        .move_tick(gameplay_tick),

        .p1_up(p1_up),
        .p1_down(p1_down),
        .p1_left(p1_left),
        .p1_right(p1_right),

        .p2_up(p2_up),
        .p2_down(p2_down),
        .p2_left(p2_left),
        .p2_right(p2_right),

        .p1_x(p1_x),
        .p1_y(p1_y),

        .p2_x(p2_x),
        .p2_y(p2_y),

        .p1_dir_x(p1_dir_x),
        .p1_dir_y(p1_dir_y),

        .p2_dir_x(p2_dir_x),
        .p2_dir_y(p2_dir_y),

        .goal_reset(goal_scored)

    );


    // ------------------------------------------------
    // PUCK PHYSICS
    // ------------------------------------------------

    puck_physics puck (

        .clk(CLOCK_50),
        .reset_n(KEY[0]),
        .move_tick(gameplay_tick),

        .shoot_red(p1_shoot),
        .shoot_blue(p2_shoot),

        .p1_x(p1_x),
        .p1_y(p1_y),

        .p2_x(p2_x),
        .p2_y(p2_y),

        .p1_dir_x(p1_dir_x),
        .p1_dir_y(p1_dir_y),

        .p2_dir_x(p2_dir_x),
        .p2_dir_y(p2_dir_y),

        .puck_x(puck_x),
        .puck_y(puck_y),

        .score_red(score_red),
        .score_blue(score_blue),

        .goal_scored(goal_scored)

    );


    // ------------------------------------------------
    // RINK AND PLAYER GRAPHICS
    // ------------------------------------------------

    rink_renderer rink (

        .x(pixel_x),
        .y(pixel_y),
        .active(video_on),

        .p1_x(p1_x),
        .p1_y(p1_y),

        .p2_x(p2_x),
        .p2_y(p2_y),

        .puck_x(puck_x),
        .puck_y(puck_y),
		  .mega_puck(mega_puck),

        .score_red(score_red),
        .score_blue(score_blue),
		  .minutes(minutes),
		  .seconds(seconds),
		  .game_over(game_over),
		  .winner(winner),
		  .start_screen(start_screen),
		  .overtime(overtime),

        .red(VGA_R),
        .green(VGA_G),
        .blue(VGA_B)

    );

endmodule
