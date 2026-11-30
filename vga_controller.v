module vga_controller (
    input  wire clk,
    input  wire reset,
    output wire [9:0] pixel_x,
    output wire [9:0] pixel_y,
    output wire hsync,
    output wire vsync,
    output wire video_on
);

    reg [9:0] h_count;
    reg [9:0] v_count;

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            h_count <= 0;
            v_count <= 0;
        end else begin
            if (h_count == 799) begin
                h_count <= 0;
                if (v_count == 524)
                    v_count <= 0;
                else
                    v_count <= v_count + 1'b1;
            end else begin
                h_count <= h_count + 1'b1;
            end
        end
    end

    assign pixel_x = h_count;
    assign pixel_y = v_count;

    assign hsync = ~(h_count < 96);
    assign vsync = ~(v_count < 2);

    assign video_on =
        (h_count >= 144 && h_count < 784) &&
        (v_count >= 35 && v_count < 515);

endmodule