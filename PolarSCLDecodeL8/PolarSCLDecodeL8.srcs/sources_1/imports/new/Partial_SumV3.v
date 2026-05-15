`timescale 1ns / 1ps

module Partial_SumV3#(
    parameter N = 1024,
    parameter STAGES = 10,
    parameter PATH = 1

)
(
    input wire sysclk,
    input wire sysres,
    input wire [10:0] i,
    input wire [4:0] s,
    input wire U_input, //input U for writing
    input wire readEn,
    input wire writeEn,
    input wire COMPLETED,
    input wire [31:0] crossTempU,
    input wire [31:0] pathInputdouta,
    input wire [31:0] pathInputdoutb,
    input wire [31:0] pathReadInput,
    output wire [31:0] pathOutputdouta,
    output wire [31:0] pathOutputdoutb,
    output wire [31:0] pathReadOutput,
    output wire [5:0] updateRamPageOffset,
    output reg [31:0] tempU,
    output reg isUpdating,
    output reg readComplete,
    output reg [3:0] U_feedback,
    output reg [5:0] current_RamPage
    );

genvar z;
generate
    for (z = 0; z < STAGES; z = z + 1) begin : Partial_Sum_RAM
            Block_Ram# (
                .ADDR_WIDTH(5),
                .DATA_WIDTH(32)
            )Partial_Sum_RAM_inst(
                .clk(sysclk),
                .wea(wea[z]),              // 写使能
                .addra(stageAddrA[z]),  // 地址
                .dina(dina[z]),             // 数据输入
                .douta(douta[z]),       // 数据输出
                .web(web[z]),              // 写使能
                .addrb(stageAddrB[z]),  // 地址
                .dinb(dinb[z]),             // 数据输入
                .doutb(doutb[z])        // 数据输出
            );
    end
endgenerate
reg [4:0] stageAddrA [STAGES-1:0]; //stage 9 -> 0 
reg [4:0] stageAddrB [STAGES-1:0];
reg [31:0] dina [STAGES-1:0];
reg [31:0] dinb [STAGES-1:0];
reg [STAGES-1:0] wea;
reg [STAGES-1:0] web;
reg [STAGES:0] count;
reg [STAGES:0] readcount;
reg [4:0] current_s;
reg [10:0] i_count;
reg [31:0] temp_douta; 
reg [31:0] temp_doutb;
reg [5:0] ramPageCount;
reg [5:0] tempramPageCount;
reg [31:0] ramPageCountLow;
reg [31:0] ramPageCountHigh;
reg updateDelay;
reg DELAY1;
reg DELAY2;
reg DELAY3;

wire [STAGES:0] BASE;
wire [STAGES:0] readBASE;
wire[5:0] ramPage; // 32 ramPage total;
wire[5:0] readramPage;
wire [4:0] offset; // 0-31
wire[5:0] NonValidramPage; // 32 ramPage total;

wire [STAGES:0] updateBase; 
wire[5:0] updateRamPage;
wire [4:0] updateOffset; //0-31 
wire [4:0] stride;

wire [5:0] current_RamPage;
assign current_RamPage = (COMPLETED)? (tempramPageCount) :(updateRamPage +ramPageCountLow -2);

wire [STAGES:0] updateNextBase; 
wire[5:0] updateNextRamPage;
wire [5:0] updateNextRamPageOffset; //1-16 rampage total

wire [31:0] douta [STAGES-1:0];
wire [31:0] doutb [STAGES-1:0];

reg [31:0] PSreg[5:0];
reg [3:0] highestUpdateStage;
reg updateRAM;

integer x;
integer l;
integer j;

assign BASE = (i>>(s+1)<<(s+1));
assign readBASE = (count>>(1)<<(1));
assign ramPage = BASE[STAGES:5];
assign readramPage = readBASE[STAGES:5];
assign offset = BASE[4:0]; // 0-16
assign stride = 5'b1 << current_s;



assign updateBase = (i>>(current_s+1)<<(current_s+1));
assign updateOffset = updateBase[4:0];
assign updateRamPage = updateBase[STAGES:5];
assign updateRamPageOffset = (current_s >= 5) ? (1 << (current_s-5)) : 1;

assign pathOutputdouta = douta[current_s];
assign pathReadOutput = douta[current_s];
assign pathOutputdoutb = doutb[current_s];

assign updateNextBase = (i>>(current_s+2)<<(current_s+2));
assign updateNextRamPage = updateNextBase[STAGES:5];
assign updateNextRamPageOffset = (current_s >= 4) ? (1 << (current_s-4)) : 1;
always@(posedge sysclk or negedge sysres) begin
    if(sysres == 1'b0) begin
        count <= 1'b0;
        for(x=0;x< STAGES;x=x+1) begin
            stageAddrA[x] <= 6'b0;
            stageAddrB[x] <= 6'b0;
            dina[x] <= 1'b0;
            dinb[x] <= 1'b0;
        end
        wea <= 1'b0;
        web <=1'b0;
        U_feedback <= 1'b0;
        temp_douta <= 1'b0;
        temp_doutb <= 1'b0;
        ramPageCount <= 1'b0;
        ramPageCountLow <= 1'b1;
        ramPageCountHigh <= 1'b0;
        i_count <= 1'b0;
        isUpdating <= 1'b0;
        updateDelay <= 1'b0;
        DELAY1 <= 1'b0;
        tempU <= 1'b0;
        for(x=0;x<6;x=x+1)begin
            PSreg[x] <= 1'b0;
        end
        updateRAM <= 1'b0;
        highestUpdateStage<=1'b0;
        readComplete <= 1'b0;
        current_s <= 1'b0;
        tempramPageCount<= 1'b0;
        readcount <= 1'b0;
    end
    else if (readEn == 1'b1) begin
        wea<= 1'b0;
        web<= 1'b0;
        DELAY3 <= DELAY2;
        DELAY2 <= DELAY1;
        DELAY1 <= 1'b1;
        if (count < ((1<<s))) begin
            stageAddrA[s] <= ramPage+ramPageCount;
            // temp_douta <= douta[s];
            if (count[4:0] == 5'd20) begin
                ramPageCount <= ramPageCount + 1'b1;
            end
            count <= count + 3'd4;
            if(s == 1) begin
                U_feedback[0]<= douta[s][offset+1];
                U_feedback[1]<= douta[s][offset];
            end
            if(s==0) begin
                U_feedback[0] <= douta[s][offset];
            end
            else begin
                U_feedback <= douta[s][offset+count[4:0]+:4];
            end
        end
        else begin
            ramPageCount<= 1'b0;
            count <= count;
            U_feedback<=1'b0;
            DELAY1 <= 1'b0;
        end
    end
    else if (writeEn == 1'b1) begin
        ramPageCount<= 1'b0;
        tempU <= crossTempU;
        PSreg[0] <= crossTempU;
        count <= 1'b0;
        stageAddrA[0] <= ramPage;
        for(x = 0;x<6;x=x+1)begin
            stageAddrA[x] <= ramPage;
        end
        wea <= 1'b0;
        web <= 1'b0;
        isUpdating <= 1'b1;
        updateDelay <= 1'b0;
        current_s <=  1'b0;
        ramPageCountLow <= 1'b1;
        ramPageCountHigh <= 1'b0;
        DELAY1 <= 1'b0;
        DELAY2 <= 1'b0;
        DELAY3 <= 1'b0;
        for (x = STAGES;x>0;x=x-1)begin
            if(i[x]== 1'b0)begin
                highestUpdateStage <= x;
            end
        end
    end
    else if (isUpdating == 1'b1 && writeEn == 1'b0) begin
        if (updateDelay == 1'b0) begin
            tempU[i[4:0]] <= U_input;
            PSreg[0][i[4:0]] <= U_input;
            DELAY1 <= 1'b1;
            DELAY2 <= DELAY1;
            if (DELAY1 == 1'b1) begin
                wea<= 1'b1;     
                dina[0] <= tempU;
            end
            if(DELAY2 == 1'b1) begin
                updateDelay <= 1'b1;
                DELAY1 <= 1'b0;
                DELAY2 <= 1'b0;
                for(x=1;x<6;x=x+1)begin
                    case (x)
                        1: begin
                            for(l=0;l<32;l=l+2)begin
                                PSreg[1][l] = PSreg[0][l]^PSreg[0][l+1];
                                PSreg[1][l+1] = PSreg[0][l+1];
                            end
                        end
                        2: begin
                            for(l=0;l<32;l=l+4)begin
                                PSreg[2][l] = PSreg[1][l]^PSreg[1][l+2];
                                PSreg[2][l+1] = PSreg[1][l+1]^PSreg[1][l+3];
                                PSreg[2][l+2] = PSreg[1][l+2];
                                PSreg[2][l+3] = PSreg[1][l+3];
                            end
                        end
                        3: begin
                            for(l=0;l<32;l=l+8)begin
                                PSreg[3][l]   = PSreg[2][l]  ^PSreg[2][l+4];
                                PSreg[3][l+1] = PSreg[2][l+1]^PSreg[2][l+5];
                                PSreg[3][l+2] = PSreg[2][l+2]^PSreg[2][l+6];
                                PSreg[3][l+3] = PSreg[2][l+3]^PSreg[2][l+7];
                                PSreg[3][l+4] = PSreg[2][l+4];
                                PSreg[3][l+5] = PSreg[2][l+5];
                                PSreg[3][l+6] = PSreg[2][l+6];
                                PSreg[3][l+7] = PSreg[2][l+7];
                            end
                        end
                        4: begin
                            for(l=0;l<32;l=l+16)begin
                                PSreg[4][l]    = PSreg[3][l]  ^PSreg[3][l+8];
                                PSreg[4][l+1]  = PSreg[3][l+1]^PSreg[3][l+9];
                                PSreg[4][l+2]  = PSreg[3][l+2]^PSreg[3][l+10];
                                PSreg[4][l+3]  = PSreg[3][l+3]^PSreg[3][l+11];
                                PSreg[4][l+4]  = PSreg[3][l+4]^PSreg[3][l+12];
                                PSreg[4][l+5]  = PSreg[3][l+5]^PSreg[3][l+13];
                                PSreg[4][l+6]  = PSreg[3][l+6]^PSreg[3][l+14];
                                PSreg[4][l+7]  = PSreg[3][l+7]^PSreg[3][l+15];
                                PSreg[4][l+8]  = PSreg[3][l+8];  
                                PSreg[4][l+9]  = PSreg[3][l+9];  
                                PSreg[4][l+10] = PSreg[3][l+10];
                                PSreg[4][l+11] = PSreg[3][l+11];
                                PSreg[4][l+12] = PSreg[3][l+12];
                                PSreg[4][l+13] = PSreg[3][l+13];
                                PSreg[4][l+14] = PSreg[3][l+14];
                                PSreg[4][l+15] = PSreg[3][l+15];
                            end
                        end
                        5: begin
                            for(l=0;l<16;l=l+1)begin
                                PSreg[5][l] = PSreg[4][l] ^PSreg[4][l+16];
                            end
                            for(l=16;l<32;l=l+1)begin
                                PSreg[5][l] = PSreg[4][l];
                            end
                        end
                    endcase
                end
            end
        end
        else if (updateDelay == 1'b1 && i[current_s]==1'b1 && updateRAM == 1'b0) begin
            if (highestUpdateStage >=5) begin
                DELAY1 <= 1'b1;
                for(x =1 ;x < 6;x = x+1) begin
                    dina[x] <= PSreg[x];
                    wea[x] <= 1'b1;
                end
                if(i == (N-1'b1)) begin
                    isUpdating <= 1'b0;
                end
                if(DELAY1==1'b1) begin
                    DELAY1 <= 1'b0;
                    wea<= 1'b0;
                    current_s <= 3'd5;
                    updateRAM <= 1'b1;
                    stageAddrA[5] <= updateRamPage-1'b1;
                    stageAddrB[5] <= updateRamPage;
                    stageAddrA[6] <= updateRamPage-1'b1;
                    stageAddrB[6] <= updateRamPage;
                    end
                end
            else begin
                for(x=0;x<6;x=x+1)begin
                    if(x <= highestUpdateStage)begin
                        dina[x] <=  PSreg[x];
                        wea[x] <= 1'b1;
                    end
                    current_s <= highestUpdateStage;
                end
            end
        end
        else if (updateRAM == 1'b1 && i[current_s]==1'b1) begin
            if (count < ((1<<current_s))) begin
                    stageAddrA[current_s] <= updateRamPage +ramPageCountLow; //LowerRam Read
                    stageAddrB[current_s] <= updateRamPage +updateRamPageOffset+ramPageCountLow;
                    stageAddrA[current_s+1] <= updateRamPage +ramPageCountHigh;
                    stageAddrB[current_s+1] <= updateRamPage +updateRamPageOffset+ramPageCountHigh;
                    ramPageCountLow <= ramPageCountLow + 1'b1; 
                    DELAY3 <= DELAY2;
                    DELAY2 <= DELAY1;       
                    DELAY1 <= 1'b1;
                    if (DELAY1 == 1'b1) begin    
                        wea<= (1'b1<<(current_s+1));
                        web<= (1'b1<<(current_s+1));
                        dina[current_s +1] <= pathInputdouta ^ doutb[current_s];
                        dinb[current_s +1] <=  doutb[current_s];
                        ramPageCountHigh <= ramPageCountHigh + 1'b1;
                        count <= count + 10'd32;
                    end
                end
            else begin
                current_s <= current_s + 1'b1;
                count <= 1'b0;
                wea <= 1'b0;
                web <= 1'b0;
                DELAY1 <= 1'b0;
                DELAY2 <= 1'b0;
                DELAY3 <= 1'b0;
                ramPageCountLow<= 1'b1;
                ramPageCountHigh <= 1'b0;
                stageAddrA[current_s+2] <= updateNextRamPage;
                stageAddrB[current_s+2] <= updateNextRamPage+updateNextRamPageOffset;
                stageAddrA[current_s+1] <= updateNextRamPage;
                stageAddrB[current_s+1] <= updateNextRamPage+updateNextRamPageOffset;
            end
        end
        else begin
            if(i[4:0] == 5'd31) begin
                tempU <= 5'd0;
                for(x=0;x<6;x=x+1)begin
                    PSreg[x] <= 5'd0;
                end
            end
            updateRAM <= 1'b0;
            highestUpdateStage <= 1'b0;
            current_s<= 1'b0;
            isUpdating <= 1'b0;
            wea <=1'b0;
            web <=1'b0;
            DELAY1 <= 1'b0;
            DELAY2 <= 1'b0;
            DELAY3 <= 1'b0;
        end
    end
    else if (COMPLETED == 1'b1) begin
        if (readcount < N) begin
            wea <= 1'b0;
            web <= 1'b0;
            stageAddrA[0] <= ramPageCount;
            DELAY1 <= 1'b1;
            DELAY2 <= DELAY1;
            if (readcount[4:0] == 5'd28) begin
                ramPageCount <= ramPageCount + 1'b1;
            end
            if(readcount[4:0] == 5'd31) begin
                tempramPageCount <= ramPageCount;
            end
            if(DELAY1 == 1'b1) begin
                U_feedback <= temp_douta[readcount[4:0]];
                readcount <= readcount + 1'b1;
            end
            if(DELAY2 == 1'b1)begin
                temp_douta <= pathReadInput;
            end
        end
        else begin
            readcount <= readcount;
            readComplete <= 1'b1;
        end
    end
    else begin
        count<= 1'b0;
        readcount<= 1'b0;
        wea <=1'b0;
        web <=1'b0;
        DELAY1 <= 1'b0;
        DELAY2 <= 1'b0;
        DELAY3 <= 1'b0;
        U_feedback <= 1'b0;
    end
end





endmodule
