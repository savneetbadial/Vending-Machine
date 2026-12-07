module ControlsTestbench();

logic clk;
logic rstSync;
logic AddToCart;
logic AddMoney;
logic ClearCart;
logic Deducting;
logic NextDeduct;
logic [3:0] Selection;
logic [7:0] Keypad;
logic [6:0] StockOut;
logic [6:0] PriceOut;
logic [3:0] MemAddress;
logic [6:0] MemData;
logic [3:0] CartCount;
logic [10:0] Total;
logic [10:0] Paid;
logic [10:0] Balance;
logic [10:0] Change;
logic InStock;
logic CartFull;
logic CartEmpty;
logic PaidEnough;
logic LastItem;

int Errors;

Controls dut(.clk(clk), .rstSync(rstSync), .AddToCart(AddToCart), .AddMoney(AddMoney),
.ClearCart(ClearCart), .Deducting(Deducting), .NextDeduct(NextDeduct), .Selection(Selection),
.Keypad(Keypad), .StockOut(StockOut), .PriceOut(PriceOut), .MemAddress(MemAddress),
.MemData(MemData), .CartCount(CartCount), .Total(Total), .Paid(Paid), .Balance(Balance),
.Change(Change), .InStock(InStock), .CartFull(CartFull), .CartEmpty(CartEmpty),
.PaidEnough(PaidEnough), .LastItem(LastItem)
);

always #50 clk = ~clk;

task AddItem(input logic [3:0] item, input logic [6:0] price);
begin
	$display("Add item %0d ($%0d) to cart", item, price);
	Selection = item;
	PriceOut = price;
	@(negedge clk)
	AddToCart = 1;
	@(negedge clk)
	AddToCart = 0;
end
endtask

task InsertMoney(input logic [7:0] amount);
begin
	$display("Insert $%0d", amount);
	Keypad = amount;
	@(negedge clk)
	AddMoney = 1;
	@(negedge clk)
	AddMoney = 0;
end
endtask

task Pulse(input string name);
begin
	$display("Pulse %s", name);
	@(negedge clk)
	if (name == "ClearCart")
		ClearCart = 1;
	else
		NextDeduct = 1;
	@(negedge clk)
	ClearCart = 0;
	NextDeduct = 0;
end
endtask

task CheckValue(input string name, input int actual, input int expected);
begin
	if (actual != expected)
	begin
		$display("     Error: %s = %0d, expected %0d", name, actual, expected);
		Errors = Errors + 1;
	end
	else
		$display("     Correct: %s = %0d", name, actual);
end
endtask

initial
begin
	clk = 0;
	rstSync = 0;
	AddToCart = 0;
	AddMoney = 0;
	ClearCart = 0;
	Deducting = 0;
	NextDeduct = 0;
	Selection = 0;
	Keypad = 0;
	StockOut = 5;
	PriceOut = 1;
	Errors = 0;

	$display("\n===== Reset =====");
	#200
	rstSync = 1;
	@(negedge clk);
	CheckValue("CartCount", CartCount, 0);
	CheckValue("Total", Total, 0);
	CheckValue("Paid", Paid, 0);
	CheckValue("CartEmpty", CartEmpty, 1);
	CheckValue("CartFull", CartFull, 0);

	$display("\n===== Add items to the cart =====");
	AddItem(5, 6);
	CheckValue("CartCount", CartCount, 1);
	CheckValue("Total", Total, 6);
	CheckValue("CartEmpty", CartEmpty, 0);
	AddItem(9, 10);
	CheckValue("CartCount", CartCount, 2);
	CheckValue("Total", Total, 16);

	$display("\n===== InStock counts items already in the cart =====");
	Selection = 5;
	StockOut = 1;
	#1
	CheckValue("InStock (item 5, stock 1, 1 in cart)", InStock, 0);
	StockOut = 2;
	#1
	CheckValue("InStock (item 5, stock 2, 1 in cart)", InStock, 1);
	Selection = 7;
	StockOut = 1;
	#1
	CheckValue("InStock (item 7, stock 1, none in cart)", InStock, 1);
	StockOut = 0;
	#1
	CheckValue("InStock (item 7, stock 0)", InStock, 0);

	$display("\n===== Fill the cart to 8 =====");
	for (int i = 0; i < 6; i++)
		AddItem(i, 1);
	CheckValue("CartCount", CartCount, 8);
	CheckValue("CartFull", CartFull, 1);
	CheckValue("Total", Total, 22);

	$display("\n===== Insert money, balance, change =====");
	InsertMoney(10);
	CheckValue("Paid", Paid, 10);
	CheckValue("Balance", Balance, 12);
	CheckValue("Change", Change, 0);
	CheckValue("PaidEnough", PaidEnough, 0);
	InsertMoney(20);
	CheckValue("Paid", Paid, 30);
	CheckValue("Balance", Balance, 0);
	CheckValue("Change", Change, 8);
	CheckValue("PaidEnough", PaidEnough, 1);

	$display("\n===== Keypad value for restock / price (max 99) =====");
	Deducting = 0;
	Selection = 12;
	Keypad = 25;
	#1
	CheckValue("MemAddress (switches)", MemAddress, 12);
	CheckValue("MemData (keypad 25)", MemData, 25);
	Keypad = 200;
	#1
	CheckValue("MemData (keypad 200, capped)", MemData, 99);

	$display("\n===== Clear the cart =====");
	Pulse("ClearCart");
	CheckValue("CartCount", CartCount, 0);
	CheckValue("Total", Total, 0);
	CheckValue("Paid", Paid, 0);
	CheckValue("CartEmpty", CartEmpty, 1);

	$display("\n===== Deduct stock: walk through a 3 item cart =====");
	AddItem(2, 3);
	AddItem(9, 3);
	AddItem(15, 3);
	Deducting = 1;
	StockOut = 4;
	#1
	CheckValue("MemAddress (cart item 1)", MemAddress, 2);
	CheckValue("MemData (stock 4 - 1)", MemData, 3);
	CheckValue("LastItem", LastItem, 0);
	Pulse("NextDeduct");
	CheckValue("MemAddress (cart item 2)", MemAddress, 9);
	CheckValue("LastItem", LastItem, 0);
	Pulse("NextDeduct");
	CheckValue("MemAddress (cart item 3)", MemAddress, 15);
	CheckValue("LastItem", LastItem, 1);
	StockOut = 0;
	#1
	CheckValue("MemData (stock 0 stays 0)", MemData, 0);
	Deducting = 0;
	Pulse("ClearCart");
	CheckValue("CartCount", CartCount, 0);

	$display("\n===== Controls test finished with %0d errors =====\n", Errors);
	$stop;
end

endmodule