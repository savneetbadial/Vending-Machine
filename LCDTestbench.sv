module LCDTestbench();

logic clk;
logic rstSync;
logic [0:15][7:0] TopLine;
logic [0:15][7:0] BottomLine;
logic [7:0] LCDData;
logic LCDRegisters;
logic LCDEnable;

int Errors;
int Cycle;
int WriteCount;
int RiseCycle;
int LastFall;
logic SeenRise;
logic [7:0] DataAtRise;
logic RegistersAtRise;

logic [7:0] Data [0:79];
logic Registers [0:79];

logic [0:15][7:0] GotTop;
logic [0:15][7:0] GotBottom;

LCD dut(.clk(clk), .rstSync(rstSync), .TopLine(TopLine), .BottomLine(BottomLine),
.LCDData(LCDData), .LCDRegisters(LCDRegisters), .LCDEnable(LCDEnable)
);

always #50 clk = ~clk;

always @(posedge clk)
	Cycle = Cycle + 1;

always @(posedge LCDEnable)
begin
	SeenRise = 1;
	RiseCycle = Cycle;
	DataAtRise = LCDData;
	RegistersAtRise = LCDRegisters;
end

always @(negedge LCDEnable)
begin
	if (SeenRise == 1)
	begin
		if (Cycle - RiseCycle < 12)
		begin
			$display("     Error: write %0d enable pulse only %0d clocks", WriteCount, Cycle - RiseCycle);
			Errors = Errors + 1;
		end

		if (LCDData != DataAtRise || LCDRegisters != RegistersAtRise)
		begin
			$display("     Error: write %0d data changed while enable was high", WriteCount);
			Errors = Errors + 1;
		end

		if (WriteCount == 0 && Cycle < 1000000)
		begin
			$display("     Error: first write after only %0d clocks (needs 20 ms)", Cycle);
			Errors = Errors + 1;
		end
		else if (WriteCount > 0 && WriteCount <= 4 && Cycle - LastFall < 100000)
		begin
			$display("     Error: write %0d only %0d clocks after a setup command (needs 2 ms)", WriteCount, Cycle - LastFall);
			Errors = Errors + 1;
		end
		else if (WriteCount > 4 && Cycle - LastFall < 2500)
		begin
			$display("     Error: write %0d only %0d clocks after the last one (needs 50 us)", WriteCount, Cycle - LastFall);
			Errors = Errors + 1;
		end

		Data[WriteCount] = LCDData;
		Registers[WriteCount] = LCDRegisters;
		LastFall = Cycle;
		WriteCount = WriteCount + 1;
	end
end

task CheckCommand(input int index, input logic [7:0] expected, input string name);
begin
	if (Registers[index] != 0 || Data[index] != expected)
	begin
		$display("     Error: write %0d (%s) sent %h with LCDRegisters = %b, expected command %h",
		index, name, Data[index], Registers[index], expected);
		Errors = Errors + 1;
	end
	else
		$display("     Correct: write %0d = %h (%s)", index, Data[index], name);
end
endtask

task CheckScreen(input int topStart, input int bottomStart);
begin
	for (int i = 0; i < 16; i++)
	begin
		GotTop[i] = Data[topStart + i];
		GotBottom[i] = Data[bottomStart + i];

		if (Registers[topStart + i] != 1 || Data[topStart + i] != TopLine[i])
		begin
			$display("     Error: top character %0d is '%c', expected '%c'", i, Data[topStart + i], TopLine[i]);
			Errors = Errors + 1;
		end

		if (Registers[bottomStart + i] != 1 || Data[bottomStart + i] != BottomLine[i])
		begin
			$display("     Error: bottom character %0d is '%c', expected '%c'", i, Data[bottomStart + i], BottomLine[i]);
			Errors = Errors + 1;
		end
	end

	$display("     What the LCD received:");
	$display("     +----------------+");
	$display("     |%s|", GotTop);
	$display("     |%s|", GotBottom);
	$display("     +----------------+");
end
endtask

initial
begin
	clk = 0;
	rstSync = 0;
	Errors = 0;
	Cycle = 0;
	WriteCount = 0;
	LastFall = 0;
	SeenRise = 0;
	TopLine = "HELLO WORLD     ";
	BottomLine = " LCD TEST 1234  ";

	#200
	rstSync = 1;

	$display("\n===== First screen: setup commands then both lines =====");
	wait (WriteCount >= 38);
	CheckCommand(0, 8'h38, "8-bit mode, 2 lines");
	CheckCommand(1, 8'h0C, "display on, cursor off");
	CheckCommand(2, 8'h06, "move right after each character");
	CheckCommand(3, 8'h01, "clear screen");
	CheckCommand(4, 8'h80, "go to top line");
	CheckCommand(21, 8'hC0, "go to bottom line");
	CheckScreen(5, 22);

	$display("\n===== Change the text: screen should redraw without setup =====");
	TopLine = "SECOND SCREEN   ";
	BottomLine = "REFRESH WORKS!  ";
	wait (WriteCount >= 72);
	CheckCommand(38, 8'h80, "go to top line");
	CheckCommand(55, 8'hC0, "go to bottom line");
	CheckScreen(39, 56);

	$display("\n===== Reset in the middle: should start over with setup =====");
	SeenRise = 0;
	rstSync = 0;
	#200
	rstSync = 1;
	WriteCount = 0;
	Cycle = 0;
	wait (WriteCount >= 38);
	CheckCommand(0, 8'h38, "8-bit mode, 2 lines");
	CheckCommand(3, 8'h01, "clear screen");
	CheckScreen(5, 22);

	$display("\n===== LCD test finished with %0d errors =====\n", Errors);
	$stop;
end

endmodule
