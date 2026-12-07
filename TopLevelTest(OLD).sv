module TopLevelTest();

logic clk;
logic [3:0] Buttons;
logic [1:0] SwitchRow;
logic [1:0] SwitchCol;
logic SwitchMode;
logic [7:0] SwitchKeypad;
logic [6:0] SevSegStockA;
logic [6:0] SevSegStockB;
logic [6:0] SevSegCount;
logic [6:0] SevSegMoneyA;
logic [6:0] SevSegMoneyB;
logic [6:0] SevSegMoneyC;
logic LEDRed0;
logic LEDGreen7;

int Errors;

TopLevel dut(.clk(clk), .Buttons(Buttons), .SwitchRow(SwitchRow), .SwitchCol(SwitchCol),
.SwitchMode(SwitchMode), .SwitchKeypad(SwitchKeypad), .SevSegStockA(SevSegStockA),
.SevSegStockB(SevSegStockB), .SevSegCount(SevSegCount), .SevSegMoneyA(SevSegMoneyA),
.SevSegMoneyB(SevSegMoneyB), .SevSegMoneyC(SevSegMoneyC), .LEDRed0(LEDRed0), .LEDGreen7(LEDGreen7)
);

always #50 clk = ~clk;

function string DigitChar(input logic [3:0] d);
	if (d == 4'd15)
		return " ";
	else if (d == 4'd10)
		return "-";
	else
		return $sformatf("%0d", d);
endfunction

task ShowStatus();
begin
	$display("     State: %-11s | HEX Stock: [%s%s]  Cart: [%s]  Money: [%s%s%s] | LEDG7=%b LEDR0=%b",
	dut.Moores.presentState.name(),
	DigitChar(dut.DigitStockA), DigitChar(dut.DigitStockB), DigitChar(dut.DigitCount),
	DigitChar(dut.DigitMoneyA), DigitChar(dut.DigitMoneyB), DigitChar(dut.DigitMoneyC),
	LEDGreen7, LEDRed0);
end
endtask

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

task SelectItem(input logic [1:0] row, input logic [1:0] col);
begin
	SwitchRow = row;
	SwitchCol = col;
	repeat(3)
	@(negedge clk);
	$display("Switches: selected item [%0d][%0d]", row, col);
end
endtask

task SetSwitches(input logic mode, input logic [7:0] value);
begin
	SwitchMode = mode;
	SwitchKeypad = value;
	@(negedge clk);
	$display("Switches: SW8 = %0d (%s), SW7-0 = %0d", mode, mode ? "change price" : "restock", value);
end
endtask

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

	$display("\n===== KEY3: Reset =====");
	@(negedge clk)
	Buttons[3] = 1'b0;
	repeat(3)
	@(negedge clk);
	Buttons[3] = 1'b1;
	repeat(5)
	@(negedge clk);
	ShowStatus();
	CheckState("Idle");

	$display("\n===== Check an item =====");
	SelectItem(0, 0);
	PressKey(0, "Check item (Idle -> CheckItem)");
	CheckState("CheckItem");
	CheckValue("Stock [0][0]", dut.StockOut, 5);
	CheckValue("Price [0][0]", dut.PriceOut, 1);

	$display("\n===== Add items to the cart =====");
	PressKey(1, "Add item [0][0] to cart");
	CheckValue("Cart count", dut.CartCount, 1);
	CheckValue("Total", dut.Total, 1);

	SelectItem(3, 3);
	PressKey(1, "Add item [3][3] to cart (corner of the 2-D array)");
	CheckValue("Price [3][3]", dut.PriceOut, 16);
	CheckValue("Cart count", dut.CartCount, 2);
	CheckValue("Total", dut.Total, 17);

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

	$display("\n===== Change price =====");
	SetSwitches(1'b1, 8'd25);
	PressKey(2, "Change price of item [1][1] to $25");
	CheckValue("Price [1][1]", dut.PriceOut, 25);

	SetSwitches(1'b0, 8'd3);
	PressKey(2, "Restock item [1][1] to 3");
	CheckValue("Stock [1][1]", dut.StockOut, 3);

	PressKey(0, "Back to Idle (CheckItem -> Idle)");
	CheckState("Idle");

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

	$display("\n===== Check stock after purchase =====");
	SelectItem(0, 0);
	PressKey(0, "Check item [0][0]");
	CheckValue("Stock [0][0]", dut.StockOut, 4);
	SelectItem(3, 3);
	ShowStatus();
	CheckValue("Stock [3][3]", dut.StockOut, 4);
	PressKey(0, "Back to Idle");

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

	$display("\n===== Checkout with empty cart =====");
	PressKey(1, "Checkout with empty cart (should be rejected)");
	CheckState("Rejected");
	PressKey(0, "Leave Rejected");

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
