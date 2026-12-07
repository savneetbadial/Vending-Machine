module MooresFSM(
input logic clk,
input logic Reset,
input logic Press0,
input logic Press1,
input logic Press2,
input logic ModeSel,
input logic InStock,
input logic CartFull,
input logic CartEmpty,
input logic PaidEnough,
input logic LastItem,
output logic WriteStock,
output logic WritePrice,
output logic AddToCart,
output logic AddMoney,
output logic ClearCart,
output logic Deducting,
output logic NextDeduct,
output logic PaidLED,
output logic FailLED,
output logic [3:0] DisplayMode
);

typedef enum logic[3:0] {Startup, Idle, CheckItem, AddItem, Restock, SetPrice, Pay, InsertMoney,
DeductRead, DeductWrite, Done, Cancel, Rejected, Clear, Inventory, EmptyCart} stateType;
stateType presentState = Startup, nextState;

always_ff @(posedge clk or negedge Reset)
begin
if (Reset == 1'b0)
	presentState <= Startup;
else
	presentState <= nextState;
end

always_comb
begin
case(presentState)

Startup: if(Press0)
	nextState = Idle;
else
	nextState = Startup;

Idle:	if(Press0)
	nextState = CheckItem;
else if(Press1 && CartEmpty)
	nextState = EmptyCart;
else if(Press1)
	nextState = Pay;
else if(Press2)
	nextState = Inventory;
else
	nextState = Idle;

CheckItem:	if(Press0)
			nextState = Idle;
		else if(Press1 && InStock && !CartFull)
			nextState = AddItem;
		else if(Press1)
			nextState = Rejected;
		else
			nextState = CheckItem;

Inventory: if(Press0)
			nextState = Idle;
		else if(Press2 && ModeSel)
			nextState = SetPrice;
		else if(Press2)
			nextState = Restock;
		else
			nextState = Inventory;

AddItem:	
	nextState = CheckItem;

Restock:
	nextState = Inventory;

SetPrice:
	nextState = Inventory;

Pay:	if(PaidEnough)
		nextState = DeductRead;
	else if(Press0)
		nextState = Cancel;
	else if(Press1)
		nextState = InsertMoney;
	else
		nextState = Pay;

InsertMoney:	
	nextState = Pay;

DeductRead:	
	nextState = DeductWrite;

DeductWrite:	
	if(LastItem)
		nextState = Done;
	else
		nextState = DeductRead;

Done:	if(Press0 || Press1 || Press2)
		nextState = Clear;
	else
		nextState = Done;

Cancel:	if(Press0 || Press1 || Press2)
		nextState = Clear;
	else
		nextState = Cancel;

Rejected: if(Press0 || Press1 || Press2)
		nextState = Idle;
	else
		nextState = Rejected;

EmptyCart: if(Press0 || Press1 || Press2)
		nextState = Idle;
	else
		nextState = EmptyCart;

Clear:	nextState = Idle;

default: nextState = Idle;

	endcase
end

always_comb
begin
	WriteStock = 1'b0;
	WritePrice = 1'b0;
	AddToCart = 1'b0;
	AddMoney = 1'b0;
	ClearCart = 1'b0;
	Deducting = 1'b0;
	NextDeduct = 1'b0;
	PaidLED = 1'b0;
	FailLED = 1'b0;
	DisplayMode = 0;

case(presentState)

Startup: DisplayMode = 6;
	
Idle: DisplayMode = 0;
	
CheckItem:DisplayMode = 1;
	
AddItem:
begin
	AddToCart = 1'b1;
	DisplayMode = 3'd1;
end

Inventory: DisplayMode = 7;

Restock:
begin
	WriteStock = 1;
	DisplayMode = 7;
end

SetPrice:
begin
	WritePrice = 1;
	DisplayMode = 7;
end
	
Pay:
	DisplayMode = 3'd2;
	
InsertMoney:
begin
	AddMoney = 1;
	DisplayMode = 2;
end
	
DeductRead:
begin
	Deducting = 1;
	DisplayMode = 2;
end
	
DeductWrite:
begin
	Deducting = 1;
	WriteStock = 1;
	NextDeduct = 1;
	DisplayMode = 2;
end
	
Done:
begin
	PaidLED = 1;
	DisplayMode = 3;
end
	
Cancel:
begin
	FailLED = 1;
	DisplayMode = 4;
end
	
Rejected:
begin
	FailLED = 1;
	DisplayMode = 5;
end
	
Clear:
begin
	ClearCart = 1;
	DisplayMode = 0;
end
	
EmptyCart:
begin
	FailLED = 1;
	DisplayMode = 8;
end

default:
	DisplayMode = 0;
	
endcase
end
endmodule
