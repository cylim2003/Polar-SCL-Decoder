`timescale 1ns / 1ps

module LLR_RAM #(   
    localparam S_IDLE = 2'd0,
    localparam S_WRITE = 2'd1,
    localparam S_READ = 2'd2,
    localparam MIN_STAGE = 2,
    parameter STAGE = 1
)(
    input wire sysclk,
    input wire sysres,
    input wire [1:0] CONTROL, // 0 = IDLE, 01 = WRITE, 10 = READ
    input wire [31:0] din,
    output wire [31:0] douta,
    output wire [31:0] doutb,
    output reg DONE
    );

localparam ACTUAL_STAGE = (STAGE<MIN_STAGE)?MIN_STAGE:STAGE;

reg wea;
reg web;
reg [ACTUAL_STAGE-2:0] addra;
reg [ACTUAL_STAGE-2:0] addrb;
reg [ACTUAL_STAGE-2:0] nexta;
reg [ACTUAL_STAGE-2:0] nextb;
reg leftright;
reg [10:0] COUNT;
always @(posedge sysclk or negedge sysres) begin
    if(sysres == 1'b0) begin
        wea <= 1'b0;
        web <= 1'b0;
        addra <= 4'b0;
        nexta <= 4'b0;
        addrb <= 1<<(ACTUAL_STAGE-2);
        nextb <= 1<<(ACTUAL_STAGE-2);
        leftright <= 1'b0;
        // COUNT <= (1<<STAGE)-1'b1;
        COUNT <= 1'b0;
        DONE <= 1'b0;
    end
    else begin  
        case (CONTROL)
            S_IDLE: begin
                wea <= 1'b0;
                web <= 1'b0;
                addra <= 4'b0;
                addrb <= 1<<(ACTUAL_STAGE-2);
                nexta <= 4'b0;
                nextb <= 1<<(ACTUAL_STAGE-2);
                leftright <= 1'b0;
                COUNT <= 1'b0;
                DONE <= 1'b0;
                // COUNT <= (1<<STAGE)-1'b1;
                end
            S_READ: begin
                if (COUNT < (1<<STAGE)) begin
                    wea <= 1'b0;
                    web <= 1'b0;
                    addra <= addra + 1'b1;
                    addrb <= addrb + 1'b1;
                    COUNT <= COUNT + 3'd4;
                end
                else begin
                    DONE <= 1'b1;
                end
            end
            S_WRITE: begin
                if (COUNT < 2*(1<<(STAGE))) begin
                    if(COUNT < (1<<(STAGE))) begin
                        wea <= 1'b1;
                        web <= 1'b0;
                        addra <= nexta;
                        nexta <= nexta +1'b1;
                    end
                    else begin
                        wea <= 1'b0;
                        web <= 1'b1;
                        addrb <= nextb;
                        nextb <= nextb +1'b1;
                        
                    end
                    COUNT <= COUNT +3'd4;
                end
                else begin
                    DONE <= 1'b1;
                    wea <= 1'b0;
                    web <= 1'b0;
                end
            end
            default: begin
                wea <= 1'b0;
                web <= 1'b0;
                addra <= 4'b0;
                addrb <= 4'd8;
                leftright <= 1'b0;
                DONE <= 1'b0;
                COUNT <= 1'b0;
            end
        endcase
    end
end
        
Block_Ram # (
    .ADDR_WIDTH(ACTUAL_STAGE-1),
    .DATA_WIDTH(32)
) RamStage0_inst(
    .clk(sysclk),
    .wea(wea),                     // 写使能
    .addra(addra),  // 地址
    .dina(din),   // 数据输入
    .douta(douta),   // 数据输出
    .web(web),                     // 写使能
    .addrb(addrb),  // 地址
    .dinb(din),   // 数据输入
    .doutb(doutb)  // 数据输出
);
endmodule
