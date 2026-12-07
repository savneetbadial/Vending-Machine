module MooresFSMTestbench();

logic clk;
logic Reset;
logic Press0;
logic Press1;
logic Press2;
logic ModeSel;
logic InStock;
logic CartFull;
logic CartEmpty;
logic PaidEnough;
logic LastItem;
logic WriteStock;
logic WritePrice;
logic AddToCart;
logic AddMoney;
logic ClearCart;
logic Deducting;
logic NextDeduct;
logic PaidLED;
logic FailLED;
logic [2:0] DisplayMode;

int Errors;

MooresFSM dut(.clk(clk), .Reset(Reset), .Press0(Press0), .Press1(Press1), .Press2(Press2),
.ModeSel(ModeSel), .InStock(InStock), .CartFull(CartFull), .CartEmpty(CartEmpty),
.PaidEnough(PaidEnough), .LastItem(LastItem), .WriteStock(WriteStock), .WritePrice(WritePrice),
.AddToCart(AddToCart), .AddMoney(AddMoney), .ClearCart(ClearCart), .Deducting(Deducting),
.NextDeduct(NextDeduct), .PaidLED(PaidLED), .FailLED(FailLED), .DisplayMode(DisplayMode)
);

always #50 clk = ~clk;

task PressKey(input int key, input string action);
begin
	$display("KEY%0d pressed: %s", key, action);
	@(negedge clk)
	if (key == 0)
		Press0 = 1;
	else if (key == 1)
		Press1 = 1;
	else
		Press2 = 1;
	@(negedge clk)
	Press0 = 0;
	Press1 = 0;
	Press2 = 0;
end
endtask

task NextClock();
begin
	@(negedge clk);
end
endtask

task CheckState(input string expected);
begin
	if (dut.presentState.name() != expected)
	begin
		$display("     Error: state is %s, expected %s", dut.presentState.name(), expected);
		Errors = Errors + 1;
	end
	else
		$display("     Correct: state = %s", expected);
end
endtask

task CheckOutputs(input logic ws, input logic wp, input logic add, input logic money,
input logic clear, input logic ded, input logic next, input logic paid, input logic fail, input int mode);
begin
	if (WriteStock != ws || WritePrice != wp || AddToCart != add || AddMoney != money ||
	ClearCart != clear || Deducting != ded || NextDeduct != next || PaidLED != paid ||
	FailLED != fail || DisplayMode != mode)
	begin
		$display("     Error: outputs WriteStock=%b WritePrice=%b AddToCart=%b AddMoney=%b ClearCart=%b",
		WriteStock, WritePrice, AddToCart, AddMoney, ClearCart);
		$display("            Deducting=%b NextDeduct=%b PaidLED=%b FailLED=%b DisplayMode=%0d",
		Deducting, NextDeduct, PaidLED, FailLED, DisplayMode);
		Errors = Errors + 1;
	end
	else
		$display("     Correct: outputs (DisplayMode = %0d)", mode);
end
endtask

initial
begin
	clk = 0;
	Reset = 0;
	Press0 = 0;
	Press1 = 0;
	Press2 = 0;
	ModeSel = 0;
	InStock = 1;
	CartFull = 0;
	CartEmpty = 1;
	PaidEnough = 0;
	LastItem = 0;
	Errors = 0;

	$display("\n===== Reset goes to Startup =====");
	#200
	Reset = 1;
	NextClock();
	CheckState("Startup");
	CheckOutputs(0, 0, 0, 0, 0, 0, 0, 0, 0, 6);
	repeat(3)
	NextClock();
	CheckState("Startup");

	$display("\n===== Any key leaves Startup =====");
	PressKey(1, "Startup -> Idle");
	CheckState("Idle");
	CheckOutputs(0, 0, 0, 0, 0, 0, 0, 0, 0, 0);

	$display("\n===== Checkout with empty cart is rejected =====");
	PressKey(1, "Idle -> Rejected (CartEmpty = 1)");
	CheckState("Rejected");
	CheckOutputs(0, 0, 0, 0, 0, 0, 0, 0, 1, 5);
	PressKey(2, "Any key leaves Rejected -> Idle");
	CheckState("Idle");

	$display("\n===== View an item =====");
	PressKey(0, "Idle -> CheckItem");
	CheckState("CheckItem");
	CheckOutputs(0, 0, 0, 0, 0, 0, 0, 0, 0, 1);

	$display("\n===== Out of stock and full cart are rejected =====");
	InStock = 0;
	PressKey(1, "Add item with InStock = 0");
	CheckState("Rejected");
	PressKey(0, "Leave Rejected -> Idle");
	PressKey(0, "Idle -> CheckItem");
	InStock = 1;
	CartFull = 1;
	PressKey(1, "Add item with CartFull = 1");
	CheckState("Rejected");
	PressKey(0, "Leave Rejected -> Idle");
	PressKey(0, "Idle -> CheckItem");
	CartFull = 0;

	$display("\n===== Add an item (AddItem lasts 1 clock) =====");
	PressKey(1, "Add item with InStock = 1, CartFull = 0");
	CheckState("AddItem");
	CheckOutputs(0, 0, 1, 0, 0, 0, 0, 0, 0, 1);
	NextClock();
	CheckState("CheckItem");

	$display("\n===== Restock and change price (1 clock each) =====");
	ModeSel = 0;
	PressKey(2, "Restock (ModeSel = 0)");
	CheckState("Restock");
	CheckOutputs(1, 0, 0, 0, 0, 0, 0, 0, 0, 1);
	NextClock();
	CheckState("CheckItem");
	ModeSel = 1;
	PressKey(2, "Change price (ModeSel = 1)");
	CheckState("SetPrice");
	CheckOutputs(0, 1, 0, 0, 0, 0, 0, 0, 0, 1);
	NextClock();
	CheckState("CheckItem");
	ModeSel = 0;

	$display("\n===== Checkout, insert money, cancel =====");
	CartEmpty = 0;
	PressKey(0, "CheckItem -> Idle");
	CheckState("Idle");
	PressKey(1, "Idle -> Pay");
	CheckState("Pay");
	CheckOutputs(0, 0, 0, 0, 0, 0, 0, 0, 0, 2);
	PressKey(1, "Insert money");
	CheckState("InsertMoney");
	CheckOutputs(0, 0, 0, 1, 0, 0, 0, 0, 0, 2);
	NextClock();
	CheckState("Pay");
	PressKey(0, "Cancel");
	CheckState("Cancel");
	CheckOutputs(0, 0, 0, 0, 0, 0, 0, 0, 1, 4);
	PressKey(1, "Any key leaves Cancel -> Clear");
	CheckState("Clear");
	CheckOutputs(0, 0, 0, 0, 1, 0, 0, 0, 0, 0);
	NextClock();
	CheckState("Idle");

	$display("\n===== Pay enough, deduct stock for 2 items, done =====");
	PressKey(1, "Idle -> Pay");
	CheckState("Pay");
	@(negedge clk)
	PaidEnough = 1;
	NextClock();
	CheckState("DeductRead");
	CheckOutputs(0, 0, 0, 0, 0, 1, 0, 0, 0, 2);
	NextClock();
	CheckState("DeductWrite");
	CheckOutputs(1, 0, 0, 0, 0, 1, 1, 0, 0, 2);
	NextClock();
	CheckState("DeductRead");
	LastItem = 1;
	NextClock();
	CheckState("DeductWrite");
	NextClock();
	CheckState("Done");
	CheckOutputs(0, 0, 0, 0, 0, 0, 0, 1, 0, 3);
	PaidEnough = 0;
	LastItem = 0;
	repeat(3)
	NextClock();
	CheckState("Done");
	PressKey(0, "Any key leaves Done -> Clear");
	CheckState("Clear");
	NextClock();
	CheckState("Idle");

	$display("\n===== Reset in the middle of paying =====");
	PressKey(1, "Idle -> Pay");
	CheckState("Pay");
	@(negedge clk)
	Reset = 0;
	#20
	CheckState("Startup");
	Reset = 1;

	$display("\n===== FSM test finished with %0d errors =====\n", Errors);
	$stop;
end

endmodule