module LCD(
input logic clk,
input logic rstSync,
input logic [0:15][7:0] TopLine,
input logic [0:15][7:0] BottomLine,
output logic [7:0] LCDData,
output logic LCDRegisters,
output logic LCDEnable
);

typedef enum logic[1:0] {PowerUp, SetupScreen, DataIntake, WaitingForData} stateType;
stateType presentState = PowerUp, nextState;

logic [20:0] Count;
logic [20:0] WaitTime;
logic [5:0] Step;

always_ff @(posedge clk or negedge rstSync)
begin
	if (!rstSync)
		presentState <= PowerUp;
	else
		presentState <= nextState;
end

always_comb
begin

case(presentState)
	
PowerUp: if(Count == 1000000)
		nextState = SetupScreen;
	else
		nextState = PowerUp;
	
SetupScreen: if (Count == 5)
		nextState = DataIntake;
	else
		nextState = SetupScreen;

DataIntake: if (Count == 25)
		nextState = WaitingForData;
	else
		nextState = DataIntake;

WaitingForData: if (Count == WaitTime)
		nextState = SetupScreen;
	else
		nextState = WaitingForData;

default: nextState = PowerUp;

endcase
end

always_ff @(posedge clk or negedge rstSync)
begin
	if(!rstSync) begin
		Count <= 0;
		Step <= 0;
		LCDEnable <= 0;
	end
	else begin
	if (presentState != nextState)
		Count <= 0;
	else
		Count <= Count + 1;

	if (presentState == WaitingForData && nextState == SetupScreen)
	if (Step == 37)
		Step <= 4;
	else
		Step <= Step + 1;

	LCDEnable <= (nextState == DataIntake);
end
end

always_comb
begin

	if (Step < 4)
		WaitTime = 100000;
	else
		WaitTime = 2500;
end

assign LCDRegisters = (Step >= 5 && Step <= 20) || (Step >= 22);

always_comb
begin
	if(Step == 0)
		LCDData = 8'h38;
	else if(Step == 1)
		LCDData = 8'h0C;
	else if(Step == 2)
		LCDData = 8'h06;
	else if(Step == 3)
		LCDData = 8'h01;
	else if(Step == 4)
		LCDData = 8'h80;
	else if(Step < 21)
		LCDData = TopLine[Step - 5];
	else if(Step == 21)
		LCDData = 8'hC0;
	else
		LCDData = BottomLine[Step - 22];
end
endmodule
