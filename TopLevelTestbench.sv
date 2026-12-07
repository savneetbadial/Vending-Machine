module TopLevelTestbench();

logic clk;
logic [3:0] Buttons;
logic [1:0] SwitchRow;
logic [1:0] SwitchCol;
logic SwitchMode;
logic [7:0] SwitchKeypad;
logic [7:0] LCDData;
logic LCDRegisters;
logic LCDEnable;
logic LCDReadWrite;
logic LCDOn;
logic LEDRed0;
logic LEDGreen7;

int Errors;

TopLevel dut(.clk(clk), .Buttons(Buttons), .SwitchRow(SwitchRow), .SwitchCol(SwitchCol),
.SwitchMode(SwitchMode), .SwitchKeypad(SwitchKeypad), .LCDData(LCDData), .LCDRegisters(LCDRegisters),
.LCDEnable(LCDEnable), .LCDReadWrite(LCDReadWrite), .LCDOn(LCDOn), .LEDRed0(LEDRed0),
.LEDGreen7(LEDGreen7)
);

always #50 clk = ~clk;

// Prints the state, what the LCD shows, and the LEDs
task ShowStatus();
begin
	$display("     State: %-11s | LEDG7=%b LEDR0=%b", dut.Moores.presentState.name(), LEDGreen7, LEDRed0);
	$display("     +----------------+");
	$display("     |%s|", dut.TopLine);
	$display("     |%s|", dut.BottomLine);
	$display("     +----------------+");
end
endtask

// Press and release a KEY (active low), then print what happened
task PressKey(input int key, input string action);
begin
	$display("KEY%0d pressed: %s", key, action);
	@(negedge clk)
	Buttons[key] = 1'b0;
	repeat(5)
	@(negedge clk);
	Buttons[key] = 1'b1;
	repeat(10)
	@(negedge clk);
	ShowStatus();
end
endtask

// Set the row / column switches to pick an item
task SelectItem(input logic [1:0] row, input logic [1:0] col);
begin
	SwitchRow = row;
	SwitchCol = col;
	repeat(3)
	@(negedge clk);
	$display("Switches: selected item [%0d][%0d]", row, col);
end
endtask

// Set the keypad switches (SW7-0) and mode switch (SW8)
task SetSwitches(input logic mode, input logic [7:0] value);
begin
	SwitchMode = mode;
	SwitchKeypad = value;
	@(negedge clk);
	$display("Switches: SW8 = %0d (%s), SW7-0 = %0d", mode, mode ? "change price" : "restock", value);
end
endtask

// Self-checking: compare the state and a value to what we expect
task CheckState(input string expected);
begin
	if (dut.Moores.presentState.name() != expected)
	begin
		$display("     Error: state is %s, expected %s", dut.Moores.presentState.name(), expected);
		Errors = Errors + 1;
	end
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
	clk = 1'b0;
	Buttons = 4'b1111;
	SwitchRow = 2'd0;
	SwitchCol = 2'd0;
	SwitchMode = 1'b0;
	SwitchKeypad = 8'd0;
	Errors = 0;

	//Reset with KEY3
	$display("\n===== KEY3: Reset =====");
	@(negedge clk)
	Buttons[3] = 1'b0;
	repeat(3)
	@(negedge clk);
	Buttons[3] = 1'b1;
	repeat(5)
	@(negedge clk);
	ShowStatus();
	CheckState("Startup");

	//Any key leaves the startup screen
	PressKey(0, "Leave startup screen (Startup -> Idle)");
	CheckState("Idle");

	//KEY0 in Idle = check item stock and price
	$display("\n===== Check an item =====");
	SelectItem(0, 0);
	PressKey(0, "Check item (Idle -> CheckItem)");
	CheckState("CheckItem");
	CheckValue("Stock [0][0]", dut.StockOut, 5);
	CheckValue("Price [0][0]", dut.PriceOut, 1);

	//KEY1 in CheckItem = add item to cart
	$display("\n===== Add items to the cart =====");
	PressKey(1, "Add item [0][0] to cart");
	CheckValue("Cart count", dut.CartCount, 1);
	CheckValue("Total", dut.Total, 1);

	SelectItem(3, 3);
	PressKey(1, "Add item [3][3] to cart (corner of the 2-D array)");
	CheckValue("Price [3][3]", dut.PriceOut, 16);
	CheckValue("Cart count", dut.CartCount, 2);
	CheckValue("Total", dut.Total, 17);

	//KEY2 with SW8 = 0 = restock, then try to buy an out of stock item
	$display("\n===== Restock and out of stock =====");
	SelectItem(1, 1);
	SetSwitches(1'b0, 8'd0);
	PressKey(2, "Restock item [1][1] to 0");
	CheckValue("Stock [1][1]", dut.StockOut, 0);

	PressKey(1, "Add out of stock item [1][1] (should be rejected)");
	CheckState("Rejected");
	CheckValue("LEDR0", LEDRed0, 1);
	CheckValue("Cart count", dut.CartCount, 2);

	PressKey(0, "Any key leaves Rejected (-> Idle)");
	CheckState("Idle");

	//KEY2 with SW8 = 1 = change price
	$display("\n===== Change price =====");
	SetSwitches(1'b1, 8'd25);
	PressKey(2, "Change price of item [1][1] to $25");
	CheckValue("Price [1][1]", dut.PriceOut, 25);

	SetSwitches(1'b0, 8'd3);
	PressKey(2, "Restock item [1][1] to 3");
	CheckValue("Stock [1][1]", dut.StockOut, 3);

	PressKey(0, "Back to Idle (CheckItem -> Idle)");
	CheckState("Idle");

	//KEY1 in Idle = checkout, KEY1 in Pay = insert money
	$display("\n===== Checkout and pay with change =====");
	PressKey(1, "Checkout (Idle -> Pay)");
	CheckState("Pay");
	CheckValue("Balance due", dut.Balance, 17);

	SetSwitches(1'b0, 8'd10);
	PressKey(1, "Insert $10");
	CheckValue("Balance due", dut.Balance, 7);

	SetSwitches(1'b0, 8'd20);
	PressKey(1, "Insert $20 (paid enough -> deduct stock -> Done)");
	CheckState("Done");
	CheckValue("Change due", dut.Change, 13);
	CheckValue("LEDG7", LEDGreen7, 1);

	PressKey(0, "Any key finishes the sale (Done -> Clear -> Idle)");
	CheckState("Idle");
	CheckValue("Cart count", dut.CartCount, 0);

	//Make sure stock went down by 1 for each item bought
	$display("\n===== Check stock after purchase =====");
	SelectItem(0, 0);
	PressKey(0, "Check item [0][0]");
	CheckValue("Stock [0][0]", dut.StockOut, 4);
	SelectItem(3, 3);
	ShowStatus();
	CheckValue("Stock [3][3]", dut.StockOut, 4);
	PressKey(0, "Back to Idle");

	//KEY0 in Pay = cancel
	$display("\n===== Cancel a payment =====");
	SelectItem(1, 1);
	PressKey(0, "Check item [1][1]");
	PressKey(1, "Add item [1][1] ($25) to cart");
	PressKey(0, "Back to Idle");
	PressKey(1, "Checkout");
	SetSwitches(1'b0, 8'd10);
	PressKey(1, "Insert $10");
	PressKey(0, "Cancel (refund shown, LEDR0 on)");
	CheckState("Cancel");
	CheckValue("Refund", dut.Paid, 10);
	CheckValue("LEDR0", LEDRed0, 1);
	PressKey(2, "Any key leaves Cancel (-> Clear -> Idle)");
	CheckState("Idle");
	CheckValue("Cart count", dut.CartCount, 0);
	CheckValue("Stock [1][1] (should not change)", dut.StockOut, 3);

	//Checkout with an empty cart
	$display("\n===== Checkout with empty cart =====");
	PressKey(1, "Checkout with empty cart (should be rejected)");
	CheckState("Rejected");
	PressKey(0, "Leave Rejected");

	//Fill the cart (8 max) and pay the exact amount
	$display("\n===== Full cart and exact payment =====");
	SelectItem(0, 1);
	SetSwitches(1'b0, 8'd99);
	PressKey(2, "Restock item [0][1] to 99");
	for (int i = 0; i < 9; i++)
		PressKey(1, $sformatf("Add item [0][1] to cart (try %0d)", i + 1));
	CheckState("Rejected");
	CheckValue("Cart count", dut.CartCount, 8);
	CheckValue("Total", dut.Total, 16);
	PressKey(0, "Leave Rejected");
	PressKey(1, "Checkout");
	SetSwitches(1'b0, 8'd16);
	PressKey(1, "Insert exact amount $16");
	CheckState("Done");
	CheckValue("Change due", dut.Change, 0);
	PressKey(1, "Finish sale");
	SelectItem(0, 1);
	PressKey(0, "Check item [0][1]");
	CheckValue("Stock [0][1]", dut.StockOut, 91);

	$display("\n===== Test finished with %0d errors =====\n", Errors);
	$stop;
end

endmodule