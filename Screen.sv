module Screen(
input logic [3:0] DisplayMode,
input logic [3:0] Selection,
input logic SwitchMode,
input logic [7:0] Keypad,
input logic [6:0] ItemStock,
input logic [6:0] ItemPrice,
input logic [3:0] CartCount,
input logic [10:0] Total,
input logic [10:0] Balance,
input logic [10:0] Change,
input logic [10:0] Paid,
output logic [0:15][7:0] TopLine,
output logic [0:15][7:0] BottomLine
);

logic [10:0] MoneyValue;
logic [3:0] onesStock;
logic [3:0] tensStock;
logic [3:0] onesMoney;
logic [3:0] tensMoney;
logic [3:0] hundredsMoney;
logic [7:0] Row;
logic [7:0] Column;
logic [7:0] Counter;
logic [7:0] Stock0;
logic [7:0] Stock1;
logic [7:0] Money0;
logic [7:0] Money1;
logic [7:0] Money2;
logic [55:0] MoneyText;
logic [10:0] NewValue;
logic [3:0] onesNew;
logic [3:0] tensNew;
logic [7:0] New0;
logic [7:0] New1;
logic [55:0] DueText;
logic [3:0] onesIn;
logic [3:0] tensIn;
logic [3:0] hundredsIn;
logic [7:0] In0;
logic [7:0] In1;
logic [7:0] In2;
logic [31:0] InsertText;

always_comb
begin
	if (DisplayMode == 0)
		MoneyValue = Total;
	else if (DisplayMode == 1 || DisplayMode == 7)
		MoneyValue = ItemPrice;
	else if (DisplayMode == 2)
		MoneyValue = Balance;
	else if (DisplayMode == 3)
		MoneyValue = Change;
	else if (DisplayMode == 4)
		MoneyValue = Paid;
	else
		MoneyValue = 0;
end

Split splitStock(.Magnitude(ItemStock), .OnesPlace(onesStock), .TensPlace(tensStock),
.HundredsPlace());

always_comb
begin
	if(Keypad > 99)
		NewValue = 99;
	else
		NewValue = Keypad;
end

Split splitNew(.Magnitude(NewValue), .OnesPlace(onesNew), .TensPlace(tensNew),
.HundredsPlace());

Split spliIn(.Magnitude(Keypad), .OnesPlace(onesIn), .TensPlace(tensIn),
.HundredsPlace(hundredsIn));

Split splitMoney(.Magnitude(MoneyValue), .OnesPlace(onesMoney), .TensPlace(tensMoney),
.HundredsPlace(hundredsMoney));

assign Row = 48 + Selection[3:2];
assign Column = 48 + Selection[1:0];
assign Counter = 48 + CartCount;
assign Stock0 = 48 + onesStock;
assign Stock1 = 48 + tensStock;
assign Money0 = 48 + onesMoney;
assign Money1 = 48 + tensMoney;
assign Money2 = 48 + hundredsMoney;
assign New0 = 48 + onesNew;
assign New1 = 48 + tensNew;
assign In0 = 48 + onesIn;
assign In1 = 48 + tensIn;
assign In2 = 48 + hundredsIn;

always_comb
begin
	if(hundredsMoney != 0)
		MoneyText = {"$", Money2, Money1, Money0, ".00"};
	else if(tensMoney != 0)
		MoneyText = {" $", Money1, Money0, ".00"};
	else
		MoneyText = {"  $", Money0, ".00"};
end

always_comb
begin
	if (hundredsMoney != 0)
		DueText = {"$", Money2, Money1, Money0, ".00"};
	else if (tensMoney !=0)
		DueText = {"$", Money1, Money0, ".00", " "};
	else
		DueText = {"$", Money0, ".00", "  "};
end

always_comb
begin
	if (hundredsIn != 0)
		InsertText = {"$", In2, In1, In0};
	else if (tensIn !=0)
		InsertText = {" $", In1, In0};
	else
		InsertText = {"  $", In0};
end

always_comb


begin
	if (DisplayMode == 6) begin
		TopLine = " VENDING MACHINE";
		BottomLine = "   Press Key0:  ";
end
	else if (DisplayMode == 0) begin
		TopLine = {"Cart:", Counter, "   ", MoneyText};
		BottomLine = "K0:Items K1:Pay ";
end
	else if (DisplayMode == 1) begin
		TopLine = {"Item ", Row, ",", Column, " ", MoneyText};
		BottomLine = {"Stock:", Stock1, Stock0, " Cart:", Counter, " "};
end

	else if (DisplayMode == 2)begin
		TopLine = {"Due:", DueText, " ", InsertText};
		BottomLine = "K1:Insert K0:Esc";
end
	else if (DisplayMode == 3) begin
		TopLine = "   Thank You!   ";
		BottomLine = {"Change:  ", MoneyText};
end
	else if (DisplayMode == 4) begin
		TopLine = "   Cancelled    ";
		BottomLine = {"Refund:  ", MoneyText};
end
	else if (DisplayMode == 7 && SwitchMode == 1) begin
		TopLine = {"Item ", Row, ",", Column, " ", MoneyText};
		BottomLine = {"Stock:", Stock1, Stock0, " $:", New1, New0, "   "};
end		
	else if (DisplayMode == 7) begin
		TopLine = {"Item ", Row, ",", Column, " ", MoneyText};
		BottomLine = {"Stock:", Stock1, Stock0, " New#:", New1, New0};
end
	else if (DisplayMode == 8) begin
		TopLine = {"  Cart Empty!   "};
		BottomLine = {"Press Any Key:  "};
end				
	else begin
		TopLine = "  Not Allowed!  ";
		BottomLine = "Press any key:  ";
end
end
endmodule