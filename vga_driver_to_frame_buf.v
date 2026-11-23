module vga_driver_to_frame_buf	(
    	//////////// ADC //////////
	//output		          		ADC_CONVST,
	//output		          		ADC_DIN,
	//input 		          		ADC_DOUT,
	//output		          		ADC_SCLK,

	//////////// Audio //////////
	//input 		          		AUD_ADCDAT,
	//inout 		          		AUD_ADCLRCK,
	//inout 		          		AUD_BCLK,
	//output		          		AUD_DACDAT,
	//inout 		          		AUD_DACLRCK,
	//output		          		AUD_XCK,

	//////////// CLOCK //////////
	//input 		          		CLOCK2_50,
	//input 		          		CLOCK3_50,
	//input 		          		CLOCK4_50,
	input 		          		CLOCK_50,

	//////////// SDRAM //////////
	//output		    [12:0]		DRAM_ADDR,
	//output		     [1:0]		DRAM_BA,
	//output		          		DRAM_CAS_N,
	//output		          		DRAM_CKE,
	//output		          		DRAM_CLK,
	//output		          		DRAM_CS_N,
	//inout 		    [15:0]		DRAM_DQ,
	//output		          		DRAM_LDQM,
	//output		          		DRAM_RAS_N,
	//output		          		DRAM_UDQM,
	//output		          		DRAM_WE_N,

	//////////// I2C for Audio and Video-In //////////
	//output		          		FPGA_I2C_SCLK,
	//inout 		          		FPGA_I2C_SDAT,

	//////////// SEG7 //////////
	output		     [6:0]		HEX0,
	output		     [6:0]		HEX1,
	output		     [6:0]		HEX2,
	output		     [6:0]		HEX3,
	//output		     [6:0]		HEX4,
	//output		     [6:0]		HEX5,

	//////////// IR //////////
	//input 		          		IRDA_RXD,
	//output		          		IRDA_TXD,

	//////////// KEY //////////
	input 		     [3:0]		KEY,

	//////////// LED //////////
	output		     [9:0]		LEDR,

	//////////// PS2 //////////
	//inout 		          		PS2_CLK,
	//inout 		          		PS2_CLK2,
	//inout 		          		PS2_DAT,
	//inout 		          		PS2_DAT2,

	//////////// SW //////////
	input 		     [9:0]		SW,

	//////////// Video-In //////////
	//input 		          		TD_CLK27,
	//input 		     [7:0]		TD_DATA,
	//input 		          		TD_HS,
	//output		          		TD_RESET_N,
	//input 		          		TD_VS,

	//////////// VGA //////////
	output		          		VGA_BLANK_N,
	output		     [7:0]		VGA_B,
	output		          		VGA_CLK,
	output		     [7:0]		VGA_G,
	output		          		VGA_HS,
	output		     [7:0]		VGA_R,
	output		          		VGA_SYNC_N,
	output		          		VGA_VS

	//////////// GPIO_0, GPIO_0 connect to GPIO Default //////////
	//inout 		    [35:0]		GPIO_0,

	//////////// GPIO_1, GPIO_1 connect to GPIO Default //////////
	//inout 		    [35:0]		GPIO_1

);

// Turn off all displays.
assign	HEX0		=	7'h00;
assign	HEX1		=	7'h00;
assign	HEX2		=	7'h00;
assign	HEX3		=	7'h00;

// DONE STANDARD PORT DECLARATION ABOVE
/* HANDLE SIGNALS FOR CIRCUIT */
wire clk;
wire rst;

assign clk = CLOCK_50;
assign rst = KEY[0];

wire [9:0]SW_db;
wire left;
wire right;

reg[9:0] xPlayer;
reg[9:0] yPlayer;
reg[9:0] xAlien;
reg[9:0] yAlien;
reg[9:0] xBullet;
reg[9:0] yBullet;
reg[9:0] yMin;
reg[9:0] yMax;

assign left = KEY[1];
assign right = KEY[2];
assign firing = KEY[3];

debounce_switches db(
.clk(clk),
.rst(rst),
.SW(SW), 
.SW_db(SW_db)
);

// VGA DRIVER
wire active_pixels; // is on when we're in the active draw space
wire frame_done;
wire [9:0]x; // current x
wire [9:0]y; // current y - 10 bits = 1024 ... a little bit more than we need

/* the 3 signals to set to write to the picture */
reg [14:0] the_vga_draw_frame_write_mem_address;
reg [23:0] the_vga_draw_frame_write_mem_data;
reg the_vga_draw_frame_write_a_pixel;

/* This is the frame driver point that you can write to the draw_frame */
vga_frame_driver my_frame_driver(
	.clk(clk),
	.rst(rst),
	
	.xPlayer(xPlayer),
	.yPlayer(yPlayer),
	.xAlien(xAlien),
	.yAlien(yAlien),
	.xBullet(xBullet),
	.yBullet(yBullet),
	.yMin(yMin),
	.aliens_alive(aliens_alive),
	.aliens_dead(aliens_dead),
	.success(success),

	.active_pixels(active_pixels),
	.frame_done(frame_done),

	.x(x),
	.y(y),

	.VGA_BLANK_N(VGA_BLANK_N),
	.VGA_CLK(VGA_CLK),
	.VGA_HS(VGA_HS),
	.VGA_SYNC_N(VGA_SYNC_N),
	.VGA_VS(VGA_VS),
	.VGA_B(VGA_B),
	.VGA_G(VGA_G),
	.VGA_R(VGA_R),

	/* writes to the frame buf - you need to figure out how x and y or other details provide a translation */
	.the_vga_draw_frame_write_mem_address(the_vga_draw_frame_write_mem_address),
	.the_vga_draw_frame_write_mem_data(the_vga_draw_frame_write_mem_data),
	.the_vga_draw_frame_write_a_pixel(the_vga_draw_frame_write_a_pixel)
);

//reg [15:0]i;
reg [7:0]S;
reg [7:0]NS;
reg [23:0] count_player;
reg [29:0] count_alien;
reg bullet_active;
reg [49:0] aliens_alive;
reg [5:0] aliens_dead;
reg [3:0] row1;
reg [3:0] row2;
reg [3:0] row3;
reg [3:0] row4;
reg [3:0] row5;
reg success;

wire[9:0] xBarrier;
wire[9:0] width;
wire[9:0] width2;
wire[9:0] height;
//wire[9:0] yBarrier;

assign xBarrier = 10'd50;
assign width = 10'd60;
assign width2 = 10'd30;
assign height = 10'd20;
//assign yBarrier = 10'd360;

parameter 
	START 			= 8'd0,
	RUNNING			= 8'd1,
	DONE 				= 8'd2;
	// W2M is write to memory
	//W2M_INIT 		= 8'd1,
	//W2M_COND 		= 8'd2,
	//W2M_INC 			= 8'd3,
	//W2M_DONE 		= 8'd4,
	// The RFM = READ_FROM_MEMOERY reading cycles
	//RFM_INIT_START = 8'd5,
	//RFM_INIT_WAIT 	= 8'd6,
	//RFM_DRAWING 	= 8'd7,
	//ERROR 			= 8'hFF;

parameter MEMORY_SIZE = 16'd19200; // 160*120 // Number of memory spots ... highly reduced since memory is slow
parameter PIXEL_VIRTUAL_SIZE = 16'd4; // Pixels per spot - therefore 4x4 pixels are drawn per memory location

/* ACTUAL VGA RESOLUTION */
parameter VGA_WIDTH = 16'd640; 
parameter VGA_HEIGHT = 16'd480;

/* Our reduced RESOLUTION 160 by 120 needs a memory of 19,200 words each 24 bits wide */
parameter VIRTUAL_PIXEL_WIDTH = VGA_WIDTH/PIXEL_VIRTUAL_SIZE; // 160
parameter VIRTUAL_PIXEL_HEIGHT = VGA_HEIGHT/PIXEL_VIRTUAL_SIZE; // 120

always @(posedge clk or negedge rst)
begin
	if (rst == 1'b0)
		S <= START;
	else
		S <= NS;
end

always @(*)
begin
	case (S)
	START: NS <= RUNNING;
	RUNNING: if(yMin >= 10'd360 | aliens_dead >= 6'd50)
					NS <= DONE;
				else
					NS <= RUNNING;
	DONE: NS <= DONE;
	endcase
end


always @(posedge clk or negedge rst)
begin	
	if (rst == 1'b0)
	begin
		the_vga_draw_frame_write_mem_address <= 15'd0;
		the_vga_draw_frame_write_mem_data <= 24'd0;
		the_vga_draw_frame_write_a_pixel <= 1'b0;
		xPlayer <= 10'd290;
		yPlayer <= 10'd410;
		xAlien <= 10'd30;
		yAlien <= 10'd240;
		xBullet <= xPlayer + 10'd29;
		yBullet <= 10'd415;
		bullet_active <= 1'b0;
		aliens_alive <= {50{1'b1}};
		aliens_dead <= 6'd0;
		yMin <= yAlien;
		yMax <= yAlien - (9*height);
		row1 <= 4'd0;
		row2 <= 4'd0;
		row3 <= 4'd0;
		row4 <= 4'd0;
		row5 <= 4'd0;
		success <= 1'b0;
	end
	else
	begin
	case (S)
		START:
			begin
				the_vga_draw_frame_write_mem_address <= 15'd0;
				the_vga_draw_frame_write_mem_data <= 24'd0;
				the_vga_draw_frame_write_a_pixel <= 1'b0;
				xPlayer <= 10'd290;
				yPlayer <= 10'd410;
				xAlien <= 10'd30;
				yAlien <= 10'd240;
				xBullet <= xPlayer + 10'd29;
				yBullet <= yPlayer + 10'd5;
				count_player <= 24'd0;
				count_alien <= 30'd0;
				bullet_active <= 1'b0;
				aliens_alive <= {50{1'b1}};
				aliens_dead <= 6'd0;
				yMin <= yAlien;
				yMax <= yAlien - (9*height);
				row1 <= 4'd0;
				row2 <= 4'd0;
				row3 <= 4'd0;
				row4 <= 4'd0;
				row5 <= 4'd0;
				success <= 1'b0;
			end
		RUNNING:
			begin
				if(count_player == 24'd1250000 && count_alien < 30'd50000000)
				begin
					count_player <= 24'd0;
					count_alien <= count_alien + 30'd2;
					if(KEY[1] == 1'b0 && KEY[2] == 1'b1)
					begin
						if(xPlayer <= 10'd579)
						begin
							xPlayer <= xPlayer + 10'd1;
						end
						else
						begin
							xPlayer <= xPlayer;
						end
					end
					else if(KEY[2] == 1'b0 && KEY[1] == 1'b1)
					begin
						if(xPlayer > 10'd0)
						begin
							xPlayer <= xPlayer - 10'd1;
						end
						else
						begin
							xPlayer <= xPlayer;
						end
					end
					else
					begin
							xPlayer <= xPlayer;
					end
					if(KEY[3] == 1'b0 && bullet_active == 1'b0)
					begin
						bullet_active <= 1'b1;
						xBullet <= xPlayer + 10'd29;
						yBullet <= 10'd415;
					end
					else if(KEY[3] == 1'b1 && bullet_active == 1'b0)
					begin
						xBullet <= xPlayer + 10'd29;
						yBullet <= 10'd415;
					end
					else if(bullet_active == 1'b1)
					begin
						if((yBullet-10'd5>= 10'd360 && yBullet-10'd5<10'd380) && ((xBullet>=xBarrier && xBullet<xBarrier+width) | (xBullet>=xBarrier+(2*width) && xBullet<xBarrier+(3*width)) | 
						(xBullet>=xBarrier+(4*width) && xBullet<xBarrier+(5*width)) | (xBullet>=xBarrier+(6*width) && xBullet<xBarrier+(7*width)) | 
						(xBullet>=xBarrier+(8*width) && xBullet<xBarrier+(9*width))))
						begin
							bullet_active <= 1'b0;
						end
						else if (yBullet-10'd5<yAlien && yBullet-10'd5>=yAlien-height)
						begin
							if(xBullet>=xAlien && xBullet<xAlien+width2 && aliens_alive[0] == 1'b1)
								begin
									aliens_alive[0] <= 1'b0;
									bullet_active <= 1'b0;
									aliens_dead <= aliens_dead + 6'd1;
									row1 <= row1 + 4'd1;
								end
							else if(xBullet>=xAlien+(2*width2) && xBullet<xAlien+(3*width2) && aliens_alive[1] == 1'b1)
								begin
									aliens_alive[1] <= 1'b0;
									bullet_active <= 1'b0;
									aliens_dead <= aliens_dead + 6'd1;
									row1 <= row1 + 4'd1;
								end
							else if(xBullet>=xAlien+(4*width2) && xBullet<xAlien+(5*width2) && aliens_alive[2] == 1'b1)
								begin
									aliens_alive[2] <= 1'b0;
									bullet_active <= 1'b0;
									aliens_dead <= aliens_dead + 6'd1;
									row1 <= row1 + 4'd1;
								end
							else if(xBullet>=xAlien+(6*width2) && xBullet<xAlien+(7*width2) && aliens_alive[3] == 1'b1)
								begin
									aliens_alive[3] <= 1'b0;
									bullet_active <= 1'b0;
									aliens_dead <= aliens_dead + 6'd1;
									row1 <= row1 + 4'd1;
								end 
							else if(xBullet>=xAlien+(8*width2) && xBullet<xAlien+(9*width2) && aliens_alive[4] == 1'b1)
								begin
									aliens_alive[4] <= 1'b0;
									bullet_active <= 1'b0;
									aliens_dead <= aliens_dead + 6'd1;
									row1 <= row1 + 4'd1;
								end
							else if(xBullet>=xAlien+(10*width2) && xBullet<xAlien+(11*width2) && aliens_alive[5] == 1'b1)
								begin
									aliens_alive[5] <= 1'b0;
									bullet_active <= 1'b0;
									aliens_dead <= aliens_dead + 6'd1;
									row1 <= row1 + 4'd1;
								end
							else if(xBullet>=xAlien+(12*width2) && xBullet<xAlien+(13*width2) && aliens_alive[6] == 1'b1)
								begin
									aliens_alive[6] <= 1'b0;
									bullet_active <= 1'b0;
									aliens_dead <= aliens_dead + 6'd1;
									row1 <= row1 + 4'd1;
								end
							else if(xBullet>=xAlien+(14*width2) && xBullet<xAlien+(15*width2) && aliens_alive[7] == 1'b1)
								begin
									aliens_alive[7] <= 1'b0;
									bullet_active <= 1'b0;
									aliens_dead <= aliens_dead + 6'd1;
									row1 <= row1 + 4'd1;
								end 
							else if(xBullet>=xAlien+(16*width2) && xBullet<xAlien+(17*width2) && aliens_alive[8] == 1'b1)
								begin
									aliens_alive[8] <= 1'b0;
									bullet_active <= 1'b0;
									aliens_dead <= aliens_dead + 6'd1;
									row1 <= row1 + 4'd1;
								end 
							else if(xBullet>=xAlien+(18*width2) && xBullet<xAlien+(19*width2) && aliens_alive[9] == 1'b1)
								begin
									aliens_alive[9] <= 1'b0;
									bullet_active <= 1'b0;
									aliens_dead <= aliens_dead + 6'd1;
									row1 <= row1 + 4'd1;
								end
							else
							begin
								bullet_active <= 1'b1;
								yBullet <= yBullet - 10'd5;
							end
						end
						else if (yBullet-10'd5<yAlien-(2*height) && yBullet-10'd5>=yAlien-(3*height))
						begin
							if(xBullet>=xAlien && xBullet<xAlien+width2 && aliens_alive[10] == 1'b1)
								begin
									aliens_alive[10] <= 1'b0;
									bullet_active <= 1'b0;
									aliens_dead <= aliens_dead + 6'd1;
									row2 <= row2 + 4'd1;
								end
							else if(xBullet>=xAlien+(2*width2) && xBullet<xAlien+(3*width2) && aliens_alive[11] == 1'b1)
								begin
									aliens_alive[11] <= 1'b0;
									bullet_active <= 1'b0;
									aliens_dead <= aliens_dead + 6'd1;
									row2 <= row2 + 4'd1;
								end
							else if(xBullet>=xAlien+(4*width2) && xBullet<xAlien+(5*width2) && aliens_alive[12] == 1'b1)
								begin
									aliens_alive[12] <= 1'b0;
									bullet_active <= 1'b0;
									aliens_dead <= aliens_dead + 6'd1;
									row2 <= row2 + 4'd1;
								end
							else if(xBullet>=xAlien+(6*width2) && xBullet<xAlien+(7*width2) && aliens_alive[13] == 1'b1)
								begin
									aliens_alive[13] <= 1'b0;
									bullet_active <= 1'b0;
									aliens_dead <= aliens_dead + 6'd1;
									row2 <= row2 + 4'd1;
								end 
							else if(xBullet>=xAlien+(8*width2) && xBullet<xAlien+(9*width2) && aliens_alive[14] == 1'b1)
								begin
									aliens_alive[14] <= 1'b0;
									bullet_active <= 1'b0;
									aliens_dead <= aliens_dead + 6'd1;
									row2 <= row2 + 4'd1;
								end
							else if(xBullet>=xAlien+(10*width2) && xBullet<xAlien+(11*width2) && aliens_alive[15] == 1'b1)
								begin
									aliens_alive[15] <= 1'b0;
									bullet_active <= 1'b0;
									aliens_dead <= aliens_dead + 6'd1;
									row2 <= row2 + 4'd1;
								end
							else if(xBullet>=xAlien+(12*width2) && xBullet<xAlien+(13*width2) && aliens_alive[16] == 1'b1)
								begin
									aliens_alive[16] <= 1'b0;
									bullet_active <= 1'b0;
									aliens_dead <= aliens_dead + 6'd1;
									row2 <= row2 + 4'd1;
								end
							else if(xBullet>=xAlien+(14*width2) && xBullet<xAlien+(15*width2) && aliens_alive[17] == 1'b1)
								begin
									aliens_alive[17] <= 1'b0;
									bullet_active <= 1'b0;
									aliens_dead <= aliens_dead + 6'd1;
									row2 <= row2 + 4'd1;
								end 
							else if(xBullet>=xAlien+(16*width2) && xBullet<xAlien+(17*width2) && aliens_alive[18] == 1'b1)
								begin
									aliens_alive[18] <= 1'b0;
									bullet_active <= 1'b0;
									aliens_dead <= aliens_dead + 6'd1;
									row2 <= row2 + 4'd1;
								end 
							else if(xBullet>=xAlien+(18*width2) && xBullet<xAlien+(19*width2) && aliens_alive[19] == 1'b1)
								begin
									aliens_alive[19] <= 1'b0;
									bullet_active <= 1'b0;
									aliens_dead <= aliens_dead + 6'd1;
									row2 <= row2 + 4'd1;
								end
							else
							begin
								bullet_active <= 1'b1;
								yBullet <= yBullet - 10'd5;
							end
						end
						else if (yBullet-10'd5<yAlien-(4*height) && yBullet-10'd5>=yAlien-(5*height))
						begin
							if(xBullet>=xAlien && xBullet<xAlien+width2 && aliens_alive[20] == 1'b1)
								begin
									aliens_alive[20] <= 1'b0;
									bullet_active <= 1'b0;
									aliens_dead <= aliens_dead + 6'd1;
									row3 <= row3 + 4'd1;
								end
							else if(xBullet>=xAlien+(2*width2) && xBullet<xAlien+(3*width2) && aliens_alive[21] == 1'b1)
								begin
									aliens_alive[21] <= 1'b0;
									bullet_active <= 1'b0;
									aliens_dead <= aliens_dead + 6'd1;
									row3 <= row3 + 4'd1;
								end
							else if(xBullet>=xAlien+(4*width2) && xBullet<xAlien+(5*width2) && aliens_alive[22] == 1'b1)
								begin
									aliens_alive[22] <= 1'b0;
									bullet_active <= 1'b0;
									aliens_dead <= aliens_dead + 6'd1;
									row3 <= row3 + 4'd1;
								end
							else if(xBullet>=xAlien+(6*width2) && xBullet<xAlien+(7*width2) && aliens_alive[23] == 1'b1)
								begin
									aliens_alive[23] <= 1'b0;
									bullet_active <= 1'b0;
									aliens_dead <= aliens_dead + 6'd1;
									row3 <= row3 + 4'd1;
								end 
							else if(xBullet>=xAlien+(8*width2) && xBullet<xAlien+(9*width2) && aliens_alive[24] == 1'b1)
								begin
									aliens_alive[24] <= 1'b0;
									bullet_active <= 1'b0;
									aliens_dead <= aliens_dead + 6'd1;
									row3 <= row3 + 4'd1;
								end
							else if(xBullet>=xAlien+(10*width2) && xBullet<xAlien+(11*width2) && aliens_alive[25] == 1'b1)
								begin
									aliens_alive[25] <= 1'b0;
									bullet_active <= 1'b0;
									aliens_dead <= aliens_dead + 6'd1;
									row3 <= row3 + 4'd1;
								end
							else if(xBullet>=xAlien+(12*width2) && xBullet<xAlien+(13*width2) && aliens_alive[26] == 1'b1)
								begin
									aliens_alive[26] <= 1'b0;
									bullet_active <= 1'b0;
									aliens_dead <= aliens_dead + 6'd1;
									row3 <= row3 + 4'd1;
								end
							else if(xBullet>=xAlien+(14*width2) && xBullet<xAlien+(15*width2) && aliens_alive[27] == 1'b1)
								begin
									aliens_alive[27] <= 1'b0;
									bullet_active <= 1'b0;
									aliens_dead <= aliens_dead + 6'd1;
									row3 <= row3 + 4'd1;
								end 
							else if(xBullet>=xAlien+(16*width2) && xBullet<xAlien+(17*width2) && aliens_alive[28] == 1'b1)
								begin
									aliens_alive[28] <= 1'b0;
									bullet_active <= 1'b0;
									aliens_dead <= aliens_dead + 6'd1;
									row3 <= row3 + 4'd1;
								end 
							else if(xBullet>=xAlien+(18*width2) && xBullet<xAlien+(19*width2) && aliens_alive[29] == 1'b1)
								begin
									aliens_alive[29] <= 1'b0;
									bullet_active <= 1'b0;
									aliens_dead <= aliens_dead + 6'd1;
									row3 <= row3 + 4'd1;
								end
							else
							begin
								bullet_active <= 1'b1;
								yBullet <= yBullet - 10'd5;
							end
						end
						else if (yBullet-10'd5<yAlien-(6*height) && yBullet-10'd5>=yAlien-(7*height))
						begin
							if(xBullet>=xAlien && xBullet<xAlien+width2 && aliens_alive[30] == 1'b1)
								begin
									aliens_alive[30] <= 1'b0;
									bullet_active <= 1'b0;
									aliens_dead <= aliens_dead + 6'd1;
									row4 <= row4 + 4'd1;
								end
							else if(xBullet>=xAlien+(2*width2) && xBullet<xAlien+(3*width2) && aliens_alive[31] == 1'b1)
								begin
									aliens_alive[31] <= 1'b0;
									bullet_active <= 1'b0;
									aliens_dead <= aliens_dead + 6'd1;
									row4 <= row4 + 4'd1;
								end
							else if(xBullet>=xAlien+(4*width2) && xBullet<xAlien+(5*width2) && aliens_alive[32] == 1'b1)
								begin
									aliens_alive[32] <= 1'b0;
									bullet_active <= 1'b0;
									aliens_dead <= aliens_dead + 6'd1;
									row4 <= row4 + 4'd1;
								end
							else if(xBullet>=xAlien+(6*width2) && xBullet<xAlien+(7*width2) && aliens_alive[33] == 1'b1)
								begin
									aliens_alive[33] <= 1'b0;
									bullet_active <= 1'b0;
									aliens_dead <= aliens_dead + 6'd1;
									row4 <= row4 + 4'd1;
								end 
							else if(xBullet>=xAlien+(8*width2) && xBullet<xAlien+(9*width2) && aliens_alive[34] == 1'b1)
								begin
									aliens_alive[34] <= 1'b0;
									bullet_active <= 1'b0;
									aliens_dead <= aliens_dead + 6'd1;
									row4 <= row4 + 4'd1;
								end
							else if(xBullet>=xAlien+(10*width2) && xBullet<xAlien+(11*width2) && aliens_alive[35] == 1'b1)
								begin
									aliens_alive[35] <= 1'b0;
									bullet_active <= 1'b0;
									aliens_dead <= aliens_dead + 6'd1;
									row4 <= row4 + 4'd1;
								end
							else if(xBullet>=xAlien+(12*width2) && xBullet<xAlien+(13*width2) && aliens_alive[36] == 1'b1)
								begin
									aliens_alive[36] <= 1'b0;
									bullet_active <= 1'b0;
									aliens_dead <= aliens_dead + 6'd1;
									row4 <= row4 + 4'd1;
								end
							else if(xBullet>=xAlien+(14*width2) && xBullet<xAlien+(15*width2) && aliens_alive[37] == 1'b1)
								begin
									aliens_alive[37] <= 1'b0;
									bullet_active <= 1'b0;
									aliens_dead <= aliens_dead + 6'd1;
									row4 <= row4 + 4'd1;
								end 
							else if(xBullet>=xAlien+(16*width2) && xBullet<xAlien+(17*width2) && aliens_alive[38] == 1'b1)
								begin
									aliens_alive[38] <= 1'b0;
									bullet_active <= 1'b0;
									aliens_dead <= aliens_dead + 6'd1;
									row4 <= row4 + 4'd1;
								end 
							else if(xBullet>=xAlien+(18*width2) && xBullet<xAlien+(19*width2) && aliens_alive[39] == 1'b1)
								begin
									aliens_alive[39] <= 1'b0;
									bullet_active <= 1'b0;
									aliens_dead <= aliens_dead + 6'd1;
									row4 <= row4 + 4'd1;
								end
							else
							begin
								bullet_active <= 1'b1;
								yBullet <= yBullet - 10'd5;
							end
						end
						else if (yBullet-10'd5<yAlien-(8*height) && yBullet-10'd5>=yAlien-(9*height))
						begin
							if(xBullet>=xAlien && xBullet<xAlien+width2 && aliens_alive[40] == 1'b1)
								begin
									aliens_alive[40] <= 1'b0;
									bullet_active <= 1'b0;
									aliens_dead <= aliens_dead + 6'd1;
									row5 <= row5 + 4'd1;
								end
							else if(xBullet>=xAlien+(2*width2) && xBullet<xAlien+(3*width2) && aliens_alive[41] == 1'b1)
								begin
									aliens_alive[41] <= 1'b0;
									bullet_active <= 1'b0;
									aliens_dead <= aliens_dead + 6'd1;
									row5 <= row5 + 4'd1;
								end
							else if(xBullet>=xAlien+(4*width2) && xBullet<xAlien+(5*width2) && aliens_alive[42] == 1'b1)
								begin
									aliens_alive[42] <= 1'b0;
									bullet_active <= 1'b0;
									aliens_dead <= aliens_dead + 6'd1;
									row5 <= row5 + 4'd1;
								end
							else if(xBullet>=xAlien+(6*width2) && xBullet<xAlien+(7*width2) && aliens_alive[43] == 1'b1)
								begin
									aliens_alive[43] <= 1'b0;
									bullet_active <= 1'b0;
									aliens_dead <= aliens_dead + 6'd1;
									row5 <= row5 + 4'd1;
								end 
							else if(xBullet>=xAlien+(8*width2) && xBullet<xAlien+(9*width2) && aliens_alive[44] == 1'b1)
								begin
									aliens_alive[44] <= 1'b0;
									bullet_active <= 1'b0;
									aliens_dead <= aliens_dead + 6'd1;
									row5 <= row5 + 4'd1;
								end
							else if(xBullet>=xAlien+(10*width2) && xBullet<xAlien+(11*width2) && aliens_alive[45] == 1'b1)
								begin
									aliens_alive[45] <= 1'b0;
									bullet_active <= 1'b0;
									aliens_dead <= aliens_dead + 6'd1;
									row5 <= row5 + 4'd1;
								end
							else if(xBullet>=xAlien+(12*width2) && xBullet<xAlien+(13*width2) && aliens_alive[46] == 1'b1)
								begin
									aliens_alive[46] <= 1'b0;
									bullet_active <= 1'b0;
									aliens_dead <= aliens_dead + 6'd1;
									row5 <= row5 + 4'd1;
								end
							else if(xBullet>=xAlien+(14*width2) && xBullet<xAlien+(15*width2) && aliens_alive[47] == 1'b1)
								begin
									aliens_alive[47] <= 1'b0;
									bullet_active <= 1'b0;
									aliens_dead <= aliens_dead + 6'd1;
									row5 <= row5 + 4'd1;
								end 
							else if(xBullet>=xAlien+(16*width2) && xBullet<xAlien+(17*width2) && aliens_alive[48] == 1'b1)
								begin
									aliens_alive[48] <= 1'b0;
									bullet_active <= 1'b0;
									aliens_dead <= aliens_dead + 6'd1;
									row5 <= row5 + 4'd1;
								end 
							else if(xBullet>=xAlien+(18*width2) && xBullet<xAlien+(19*width2) && aliens_alive[49] == 1'b1)
								begin
									aliens_alive[49] <= 1'b0;
									bullet_active <= 1'b0;
									aliens_dead <= aliens_dead + 6'd1;
									row5 <= row5 + 4'd1;
								end
							else
							begin
								bullet_active <= 1'b1;
								yBullet <= yBullet - 10'd5;
							end
						end
						else if(yBullet < yMax)
						begin
							bullet_active <= 1'b0;
						end
						else
						begin
							bullet_active <= 1'b1;
							yBullet <= yBullet - 10'd5;
						end
					end
				end
				else if(count_player < 24'd1250000 && count_alien < 30'd50000000)
				begin
					count_player<= count_player + 24'd1;
					count_alien<= count_alien + 30'd2;
				end
				else
				begin
					count_alien<= 30'd0;
					yAlien<= yAlien + 10'd1;
							if(row1 == 4'd10 && row2 == 4'd10 && row3 == 4'd10 && row4 == 4'd10 && row5 == 4'd10)
								begin
									yMin <= yAlien - (9*height);
									yMax <= yAlien - (9*height);
								end
							else if(row1 == 4'd10 && row2 == 4'd10 && row3 == 4'd10 && row4 == 4'd10)
								begin
									yMin <= yAlien - (8*height);
									yMax <= yAlien - (9*height);
								end
							else if(row1 == 4'd10 && row2 == 4'd10 && row3 == 4'd10)
								begin
									yMin <= yAlien - (6*height);
									yMax <= yAlien - (9*height);
								end
							else if(row1 == 4'd10 && row2 == 4'd10)
								begin
									yMin <= yAlien - (4*height);
									yMax <= yAlien - (9*height);
								end
							else if(row1 == 4'd10)
								begin
									yMin <= yAlien - (2*height);
									yMax <= yAlien - (9*height);
								end
							else
								begin
									yMin <= yAlien;
									yMax <= yAlien - (9*height);
								end
				end
			end
		DONE:
			begin
				if(aliens_dead >= 6'd50)
					begin
						the_vga_draw_frame_write_mem_address <= 15'd0;
						the_vga_draw_frame_write_mem_data <= 24'd0;
						the_vga_draw_frame_write_a_pixel <= 1'b0;
						xPlayer <= xPlayer;
						yPlayer <= yPlayer;
						xAlien <= xAlien;
						yAlien <= yAlien;
						count_player <= count_player;
						count_alien <= count_alien;
						yMin<=yMin;
						yMax<=yMax;
						aliens_alive <= aliens_alive;
						aliens_dead <= aliens_dead;
						row1 <= row1;
						row2 <= row2;
						row3 <= row3;
						row4 <= row4;
						row5 <= row5;
						success <= 1'b1;
					end
				else
					begin
						the_vga_draw_frame_write_mem_address <= 15'd0;
						the_vga_draw_frame_write_mem_data <= 24'd0;
						the_vga_draw_frame_write_a_pixel <= 1'b0;
						xPlayer <= xPlayer;
						yPlayer <= yPlayer;
						xAlien <= xAlien;
						yAlien <= yAlien;
						count_player <= count_player;
						count_alien <= count_alien;
						yMin<=yMin;
						yMax<=yMax;
						aliens_alive <= aliens_alive;
						aliens_dead <= aliens_dead;
						row1 <= row1;
						row2 <= row2;
						row3 <= row3;
						row4 <= row4;
						row5 <= row5;
						success <=  1'b0; //swap
					end
			end
		endcase
	end
end


endmodule