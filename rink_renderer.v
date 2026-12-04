
module rink_renderer (
    input wire [9:0] x,
    input wire [9:0] y,
    input wire active,

    input wire [9:0] p1_x,
    input wire [9:0] p1_y,
    input wire [9:0] p2_x,
    input wire [9:0] p2_y,

    input wire [9:0] puck_x,
    input wire [9:0] puck_y,
	 input wire mega_puck,

    input wire [3:0] score_red,
    input wire [3:0] score_blue,

    input wire [6:0] minutes,
    input wire [5:0] seconds,
	 
	 input wire game_over,
	 input wire overtime,
	 input wire start_screen,
    input wire [1:0] winner,

    output reg [7:0] red,
    output reg [7:0] green,
    output reg [7:0] blue
);

    wire [9:0] sx = x - 10'd144;
    wire [9:0] sy = y - 10'd35;

    // PLAYER POSITIONS
    wire signed [11:0] dx1 =
        $signed({2'b00, sx}) - $signed({2'b00, p1_x});

    wire signed [11:0] dy1 =
        $signed({2'b00, sy}) - $signed({2'b00, p1_y});

    wire signed [11:0] dx2 =
        $signed({2'b00, sx}) - $signed({2'b00, p2_x});

    wire signed [11:0] dy2 =
        $signed({2'b00, sy}) - $signed({2'b00, p2_y});

    // PUCK POSITION
    wire signed [11:0] dxp =
        $signed({2'b00, sx}) - $signed({2'b00, puck_x});

    wire signed [11:0] dyp =
        $signed({2'b00, sy}) - $signed({2'b00, puck_y});
	 
	 wire signed [11:0] puck_size;
        assign puck_size = mega_puck ? 12'sd80 : 12'sd7;

    // CENTER CIRCLE
    wire signed [11:0] dcx =
        $signed({2'b00, sx}) - 12'sd320;

    wire signed [11:0] dcy =
        $signed({2'b00, sy}) - 12'sd240;

    wire [23:0] center_dist =
        dcx * dcx + dcy * dcy;


    // -----------------------------------------
    // 3x5 DIGIT FONT
    // -----------------------------------------

    function digit_pixel;
        input [3:0] value;
        input [9:0] px;
        input [9:0] py;
        input [9:0] x0;
        input [9:0] y0;

        integer col;
        integer row;
        integer bit_index;

        reg [14:0] pattern;

        begin
            pattern = 15'b111101101101111;

            case (value)
                0: pattern = 15'b111101101101111;
                1: pattern = 15'b010110010010111;
                2: pattern = 15'b111001111100111;
                3: pattern = 15'b111001111001111;
                4: pattern = 15'b101101111001001;
                5: pattern = 15'b111100111001111;
                6: pattern = 15'b111100111101111;
                7: pattern = 15'b111001001001001;
                8: pattern = 15'b111101111101111;
                9: pattern = 15'b111101111001111;
                default: pattern = 15'b111101101101111;
            endcase

            digit_pixel = 1'b0;

            if (px >= x0 && px < x0 + 10'd15 &&
                py >= y0 && py < y0 + 10'd25) begin

                col = (px - x0) / 5;
                row = (py - y0) / 5;

                bit_index = 14 - (row * 3 + col);

                digit_pixel = pattern[bit_index];
            end
        end
    endfunction


    // -----------------------------------------
    // RED AND BLUE LETTER FONT
    // -----------------------------------------

    // label_blue = 0: RED
    // label_blue = 1: BLUE

    function label_pixel;
        input label_blue;
        input [9:0] px;
        input [9:0] py;
        input [9:0] x0;

        integer char_index;
        integer col;
        integer row;
        integer bit_index;

        reg [7:0] character;
        reg [14:0] pattern;

        begin
            label_pixel = 1'b0;
            character = 8'd0;
            pattern = 15'b000000000000000;

            if (py >= 20 && py < 35 &&
                px >= x0 &&
                px < x0 + (label_blue ? 10'd44 : 10'd33)) begin

                char_index = (px - x0) / 11;
                col = ((px - x0) % 11) / 3;
                row = (py - 20) / 3;

                if (col < 3 && row < 5) begin

                    if (label_blue == 1'b0) begin
                        case (char_index)
                            0: character = "R";
                            1: character = "E";
                            2: character = "D";
                            default: character = 8'd0;
                        endcase
                    end
                    else begin
                        case (char_index)
                            0: character = "B";
                            1: character = "L";
                            2: character = "U";
                            3: character = "E";
                            default: character = 8'd0;
                        endcase
                    end

                    case (character)
                        "R": pattern = 15'b111101111110101;
                        "E": pattern = 15'b111100110100111;
                        "D": pattern = 15'b110101101101110;
                        "B": pattern = 15'b110101110101110;
                        "L": pattern = 15'b100100100100111;
                        "U": pattern = 15'b101101101101111;
                        default: pattern = 15'b000000000000000;
                    endcase

                    bit_index = 14 - (row * 3 + col);
                    label_pixel = pattern[bit_index];
                end
            end
        end
    endfunction
	 
	 // -----------------------------------------
    // GAME-OVER WINNER MESSAGE FONT
    // -----------------------------------------

    function winner_pixel;
        input [1:0] winning_team;
        input [9:0] px;
        input [9:0] py;

        integer char_index;
        integer col;
        integer row;
        integer bit_index;

        integer message_length;
        reg [9:0] x0;
        reg [7:0] character;
        reg [14:0] pattern;

        begin
            winner_pixel = 1'b0;
            character = 8'd0;
            pattern = 15'b000000000000000;

            if (winning_team == 2'b01) begin
                x0 = 10'd270;
                message_length = 9;
            end
            else begin
                x0 = 10'd265;
                message_length = 10;
            end

            if (winning_team != 2'b00 &&
                px >= x0 && px < x0 + message_length * 11 &&
                py >= 210 && py < 225) begin

                char_index = (px - x0) / 11;
                col = ((px - x0) % 11) / 3;
                row = (py - 210) / 3;

                if (col < 3 && row < 5) begin

                    // RED WINS!
                    if (winning_team == 2'b01) begin
                        case (char_index)
                            0: character = "R";
                            1: character = "E";
                            2: character = "D";
                            3: character = " ";
                            4: character = "W";
                            5: character = "I";
                            6: character = "N";
                            7: character = "S";
                            8: character = "!";
                            default: character = 8'd0;
                        endcase
                    end

                    // BLUE WINS!
                    else begin
                        case (char_index)
                            0: character = "B";
                            1: character = "L";
                            2: character = "U";
                            3: character = "E";
                            4: character = " ";
                            5: character = "W";
                            6: character = "I";
                            7: character = "N";
                            8: character = "S";
                            9: character = "!";
                            default: character = 8'd0;
                        endcase
                    end

                    // Letter patterns
                    case (character)
                        "R": pattern = 15'b111101111110101;
                        "E": pattern = 15'b111100110100111;
                        "D": pattern = 15'b110101101101110;
                        "B": pattern = 15'b110101110101110;
                        "L": pattern = 15'b100100100100111;
                        "U": pattern = 15'b101101101101111;
                        "W": pattern = 15'b101101101111111;
                        "I": pattern = 15'b111010010010111;
                        "N": pattern = 15'b101111111111101;
                        "S": pattern = 15'b111100111001111;
                        "!": pattern = 15'b010010010000010;
                        default: pattern = 15'b000000000000000;
                    endcase

                    bit_index = 14 - (row * 3 + col);
                    winner_pixel = pattern[bit_index];
                end
            end
        end
    endfunction

	 


    // -----------------------------------------
    // START-SCREEN TEXT FONT
    // 3x5 characters, scaled to 4x4 pixels
    // -----------------------------------------

    function menu_text_pixel;
        input [2:0] message_id;
        input [9:0] px;
        input [9:0] py;

        integer x0;
        integer y0;
        integer message_length;
        integer char_index;
        integer col;
        integer row;
        integer bit_index;

        reg [7:0] character;
        reg [14:0] pattern;

        begin
            menu_text_pixel = 1'b0;
            character = 8'd0;
            pattern = 15'b000000000000000;
            x0 = 0;
            y0 = 0;
            message_length = 0;

            case (message_id)
                0: begin x0 = 224; y0 = 112; message_length = 11; end // FPGA HOCKEY
                1: begin x0 = 170; y0 = 166; message_length = 17; end // TWO PLAYER HOCKEY
                2: begin x0 = 179; y0 = 238; message_length = 16; end // PRESS P TO START
                3: begin x0 = 197; y0 = 310; message_length = 14; end // RED WASD SPACE
                4: begin x0 = 170; y0 = 350; message_length = 17; end // BLUE ARROWS ENTER
					 5: begin x0 = 251; y0 = 85; message_length = 8; end // OVERTIME
					 6: begin x0 = 125; y0 = 250; message_length = 22; end // PRESS KEY 0 TO RESTART
                default: begin x0 = 0; y0 = 0; message_length = 0; end
            endcase

            if (message_length != 0 &&
                px >= x0 && px < x0 + message_length * 18 - 6 &&
                py >= y0 && py < y0 + 20) begin

                char_index = (px - x0) / 18;
                col = ((px - x0) % 18) / 4;
                row = (py - y0) / 4;

                if (col < 3 && row < 5) begin
                    case (message_id)
                        0: begin
                            case (char_index)
                                0: character = "F";
                                1: character = "P";
                                2: character = "G";
                                3: character = "A";
                                4: character = " ";
                                5: character = "H";
                                6: character = "O";
                                7: character = "C";
                                8: character = "K";
                                9: character = "E";
                                10: character = "Y";
                                default: character = 8'd0;
                            endcase
                        end
                        1: begin
                            case (char_index)
                                0: character = "T";
                                1: character = "W";
                                2: character = "O";
                                3: character = " ";
                                4: character = "P";
                                5: character = "L";
                                6: character = "A";
                                7: character = "Y";
                                8: character = "E";
                                9: character = "R";
                                10: character = " ";
                                11: character = "H";
                                12: character = "O";
                                13: character = "C";
                                14: character = "K";
                                15: character = "E";
                                16: character = "Y";
                                default: character = 8'd0;
                            endcase
                        end
                        2: begin
                            case (char_index)
                                0: character = "P";
                                1: character = "R";
                                2: character = "E";
                                3: character = "S";
                                4: character = "S";
                                5: character = " ";
                                6: character = "P";
                                7: character = " ";
                                8: character = "T";
                                9: character = "O";
                                10: character = " ";
                                11: character = "S";
                                12: character = "T";
                                13: character = "A";
                                14: character = "R";
                                15: character = "T";
                                default: character = 8'd0;
                            endcase
                        end
                        3: begin
                            case (char_index)
                                0: character = "R";
                                1: character = "E";
                                2: character = "D";
                                3: character = " ";
                                4: character = "W";
                                5: character = "A";
                                6: character = "S";
                                7: character = "D";
                                8: character = " ";
                                9: character = "S";
                                10: character = "P";
                                11: character = "A";
                                12: character = "C";
                                13: character = "E";
                                default: character = 8'd0;
                            endcase
                        end
                        4: begin
                            case (char_index)
                                0: character = "B";
                                1: character = "L";
                                2: character = "U";
                                3: character = "E";
                                4: character = " ";
                                5: character = "A";
                                6: character = "R";
                                7: character = "R";
                                8: character = "O";
                                9: character = "W";
                                10: character = "S";
                                11: character = " ";
                                12: character = "E";
                                13: character = "N";
                                14: character = "T";
                                15: character = "E";
                                16: character = "R";
                                default: character = 8'd0;
                            endcase
                        end
								5: begin
									 case (char_index)
										  0: character = "O";
										  1: character = "V";
										  2: character = "E";
										  3: character = "R";
										  4: character = "T";
										  5: character = "I";
										  6: character = "M";
										  7: character = "E";
										  default: character = 8'd0;
									 endcase
								end
								6: begin
									 case (char_index)
										  0:  character = "P";
										  1:  character = "R";
										  2:  character = "E";
										  3:  character = "S";
										  4:  character = "S";
										  5:  character = " ";
										  6:  character = "K";
										  7:  character = "E";
										  8:  character = "Y";
										  9:  character = " ";
										  10: character = "0";
										  11: character = " ";
										  12: character = "T";
										  13: character = "O";
										  14: character = " ";
										  15: character = "R";
										  16: character = "E";
										  17: character = "S";
										  18: character = "T";
										  19: character = "A";
										  20: character = "R";
										  21: character = "T";
										  default: character = 8'd0;
									 endcase
								end
								
                        default: character = 8'd0;
                    endcase

                    case (character)
                        "A": pattern = 15'b010101111101101;
                        "B": pattern = 15'b110101110101110;
                        "C": pattern = 15'b111100100100111;
                        "D": pattern = 15'b110101101101110;
                        "E": pattern = 15'b111100110100111;
                        "F": pattern = 15'b111100110100100;
                        "G": pattern = 15'b111100101101111;
                        "H": pattern = 15'b101101111101101;
								"I": pattern = 15'b111010010010111;
                        "K": pattern = 15'b101101110101101;
                        "L": pattern = 15'b100100100100111;
								"M": pattern = 15'b101111111101101;
                        "N": pattern = 15'b101111111111101;
                        "O": pattern = 15'b111101101101111;
                        "P": pattern = 15'b110101110100100;
                        "R": pattern = 15'b110101110110101;
                        "S": pattern = 15'b111100111001111;
                        "T": pattern = 15'b111010010010010;
                        "U": pattern = 15'b101101101101111;
								"V": pattern = 15'b101101101101010;
                        "W": pattern = 15'b101101101111111;
                        "Y": pattern = 15'b101101010010010;
								"0": pattern = 15'b111101101101111;
                        default: pattern = 15'b000000000000000;
                    endcase

                    bit_index = 14 - (row * 3 + col);
                    menu_text_pixel = pattern[bit_index];
                end
            end
        end
    endfunction

    // -----------------------------------------
    // SCOREBOARD PIXEL DETECTION
    // -----------------------------------------

    wire red_label_pixel =
        label_pixel(1'b0, sx, sy, 10'd230);

    wire blue_label_pixel =
        label_pixel(1'b1, sx, sy, 10'd370);

    wire red_digit_pixel =
        digit_pixel(score_red, sx, sy, 10'd275, 10'd15);

    wire blue_digit_pixel =
        digit_pixel(score_blue, sx, sy, 10'd340, 10'd15);


    // -----------------------------------------
    // GAME CLOCK PIXEL DETECTION
    // -----------------------------------------

    wire clock_min_tens =
        digit_pixel(minutes / 7'd10, sx, sy, 10'd272, 10'd50);

    wire clock_min_ones =
        digit_pixel(minutes % 7'd10, sx, sy, 10'd292, 10'd50);

    wire clock_sec_tens =
        digit_pixel(seconds / 6'd10, sx, sy, 10'd332, 10'd50);

    wire clock_sec_ones =
        digit_pixel(seconds % 6'd10, sx, sy, 10'd352, 10'd50);
		  
	 // -----------------------------------------
    // GAME-OVER MESSAGE PIXEL DETECTION
    // -----------------------------------------

    wire winner_message_pixel =
        winner_pixel(winner, sx, sy);
		  
	 wire restart_message_pixel = 
		  menu_text_pixel(3'd6, sx, sy);
	 

    // Colon between minutes and seconds
    wire clock_colon =
        (sx >= 312 && sx <= 316) &&
        ((sy >= 55 && sy <= 59) ||
         (sy >= 65 && sy <= 69));



    // -----------------------------------------
    // START-SCREEN TEXT PIXELS
    // -----------------------------------------

    wire menu_title_pixel = menu_text_pixel(3'd0, sx, sy);
    wire menu_subtitle_pixel = menu_text_pixel(3'd1, sx, sy);
    wire menu_start_pixel = menu_text_pixel(3'd2, sx, sy);
    wire menu_red_controls_pixel = menu_text_pixel(3'd3, sx, sy);
    wire menu_blue_controls_pixel = menu_text_pixel(3'd4, sx, sy);
	 wire overtime_label_pixel = menu_text_pixel(3'd5, sx, sy);


    // -----------------------------------------
    // MAIN RENDERER
    // -----------------------------------------

    always @(*) begin

        red   = 8'h00;
        green = 8'h00;
        blue  = 8'h00;

        if (active) begin

            // ICE
            red   = 8'hD5;
            green = 8'hEE;
            blue  = 8'hF7;

            // BLUE LINES
            if ((sx >= 198 && sx <= 202) ||
                (sx >= 438 && sx <= 442)) begin
                red   = 8'h00;
                green = 8'h00;
                blue  = 8'hFF;
            end

            // CENTER RED LINE
            if (sx >= 318 && sx <= 322) begin
                red   = 8'hFF;
                green = 8'h00;
                blue  = 8'h00;
            end

            // CENTER FACEOFF CIRCLE
            if (center_dist >= 4356 &&
                center_dist <= 4900) begin
                red   = 8'hFF;
                green = 8'h00;
                blue  = 8'h00;
            end

            // LEFT GOAL
            if (sx >= 20 && sx <= 45 &&
                sy >= 190 && sy <= 290) begin
                red   = 8'hFF;
                green = 8'hFF;
                blue  = 8'hFF;
            end

            // LEFT GOAL OUTLINE
            if (((sx >= 20 && sx <= 25) ||
                 (sx >= 40 && sx <= 45)) &&
                 sy >= 190 && sy <= 290) begin
                red   = 8'hD5;
                green = 8'h20;
                blue  = 8'h30;
            end

            // RIGHT GOAL
            if (sx >= 595 && sx <= 620 &&
                sy >= 190 && sy <= 290) begin
                red   = 8'hFF;
                green = 8'hFF;
                blue  = 8'hFF;
            end

            // RIGHT GOAL OUTLINE
            if (((sx >= 595 && sx <= 600) ||
                 (sx >= 615 && sx <= 620)) &&
                 sy >= 190 && sy <= 290) begin
                red   = 8'h20;
                green = 8'h60;
                blue  = 8'hD5;
            end

            // PLAYER 1 - RED
            if (dx1 >= -16 && dx1 <= 16 &&
                dy1 >= -16 && dy1 <= 16) begin
                red   = 8'hFF;
                green = 8'h00;
                blue  = 8'h00;
            end

            // PLAYER 2 - BLUE
            if (dx2 >= -16 && dx2 <= 16 &&
                dy2 >= -16 && dy2 <= 16) begin
                red   = 8'h00;
                green = 8'h00;
                blue  = 8'hFF;
            end

            // PUCK
            if (dxp >= -puck_size && dxp <= puck_size &&
				dyp >= -puck_size && dyp <= puck_size) begin
					red   = 8'h00;
					green = 8'h00;
					blue  = 8'h00;
				end
				
				

            // ---------------------------------
            // SCOREBOARD
            // ---------------------------------

            // RED LABEL
            if (red_label_pixel) begin
                red   = 8'hFF;
                green = 8'h00;
                blue  = 8'h00;
            end

            // RED SCORE
            if (red_digit_pixel) begin
                red   = 8'hFF;
                green = 8'h00;
                blue  = 8'h00;
            end

            // DASH
            if (sx >= 310 && sx <= 325 &&
                sy >= 25 && sy <= 29) begin
                red   = 8'hFF;
                green = 8'hFF;
                blue  = 8'hFF;
            end

            // BLUE SCORE
            if (blue_digit_pixel) begin
                red   = 8'h00;
                green = 8'h00;
                blue  = 8'hFF;
            end

            // BLUE LABEL
            if (blue_label_pixel) begin
                red   = 8'h00;
                green = 8'h00;
                blue  = 8'hFF;
            end

            // ---------------------------------
            // GAME CLOCK
            // ---------------------------------

            if (clock_min_tens ||
                clock_min_ones ||
                clock_sec_tens ||
                clock_sec_ones ||
                clock_colon) begin

                red   = 8'hFF;
                green = 8'hFF;
                blue  = 8'hFF;

            end
				
				// ---------------------------------
				// OVERTIME DISPLAY
				// ---------------------------------
				
				if (clock_min_tens ||
					 clock_min_ones ||
					 clock_sec_tens ||
					 clock_sec_ones ||
					 clock_colon) begin

					 red   = 8'hFF;
					 green = 8'hFF;
					 blue  = 8'hFF;

				end
				
				// ---------------------------------
				// OVERTIME INDICATOR
				// ---------------------------------

				if (overtime && !game_over && overtime_label_pixel) begin

					 red   = 8'hFF;
					 green = 8'hD0;
					 blue  = 8'h20;

				end
				
				
				// ---------------------------------
            // GAME-OVER BANNER
            // ---------------------------------

            if (game_over) begin

                // Dark background behind message
                if (sx >= 110 && sx <= 530 &&
                    sy >= 195 && sy <= 280) begin

                    red   = 8'h10;
                    green = 8'h10;
                    blue  = 8'h10;

                end

                // Winner message
                if (winner_message_pixel) begin

                    if (winner == 2'b01) begin
                        // RED WINS
                        red   = 8'hFF;
                        green = 8'h00;
                        blue  = 8'h00;
                    end
                    else if (winner == 2'b10) begin
                        // BLUE WINS
                        red   = 8'h00;
                        green = 8'h00;
                        blue  = 8'hFF;
                    end

                end
					 
					 // Restart instructions
					 if (restart_message_pixel) begin
						  red   = 8'hFF;
						  green = 8'hFF;
						  blue  = 8'h00;
					 end
            end

            // ---------------------------------
            // START SCREEN
            // ---------------------------------

            if (start_screen) begin

                // Dark blue background
                red   = 8'h08;
                green = 8'h18;
                blue  = 8'h35;

                // Ice-rink outline
                if ((sx >= 90 && sx <= 550 && sy >= 75 && sy <= 405) &&
                    ((sx >= 90 && sx <= 94) ||
                     (sx >= 546 && sx <= 550) ||
                     (sy >= 75 && sy <= 79) ||
                     (sy >= 401 && sy <= 405))) begin
                    red   = 8'hD5;
                    green = 8'hEE;
                    blue  = 8'hF7;
                end

                // Center line and faceoff circle
                if (sx >= 318 && sx <= 322 &&
                    sy >= 80 && sy <= 400) begin
                    red   = 8'hC0;
                    green = 8'h30;
                    blue  = 8'h40;
                end

                if (center_dist >= 4356 && center_dist <= 4900) begin
                    red   = 8'hC0;
                    green = 8'h30;
                    blue  = 8'h40;
                end

                // FPGA HOCKEY title
                if (menu_title_pixel) begin
                    red   = 8'hFF;
                    green = 8'hFF;
                    blue  = 8'hFF;
                end

                // TWO PLAYER HOCKEY subtitle
                if (menu_subtitle_pixel) begin
                    red   = 8'h50;
                    green = 8'hC8;
                    blue  = 8'hFF;
                end

                // PRESS P TO START prompt
                if (menu_start_pixel) begin
                    red   = 8'hFF;
                    green = 8'hE0;
                    blue  = 8'h40;
                end

                // Red player controls
                if (menu_red_controls_pixel) begin
                    red   = 8'hFF;
                    green = 8'h70;
                    blue  = 8'h70;
                end

                // Blue player controls
                if (menu_blue_controls_pixel) begin
                    red   = 8'h70;
                    green = 8'hA0;
                    blue  = 8'hFF;
                end
            end


        end
    end

endmodule
