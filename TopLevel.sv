module TopLevel(
input logic clk,
input logic [3:0] Buttons,
input logic [1:0] SwitchRow,
input logic [1:0] SwitchCol,
input logic SwitchMode,
input logic [7:0] SwitchKeypad,
output logic [7:0] LCDData,
output logic LCDRegisters,
output logic LCDEnable,
output logic LCDOn,
output logic LCDReadWrite,
output logic LEDRed0,
output logic LEDGreen7
);

logic Rst;
logic Synced0; 
logic Synced1; 
logic Synced2;
logic Press0;
logic Press1; 
logic Press2;

logic WriteStock; 
logic WritePrice; 
logic AddToCart;
logic AddMoney;
logic ClearCart; 
logic Deducting; 
logic NextDeduct;
logic [3:0] DisplayMode;

logic InStock;
logic CartFull; 
logic CartEmpty;
logic PaidEnough; 
logic LastItem;
logic [3:0] MemAddress;
logic [6:0] MemData;
logic [6:0] StockOut;
logic [6:0] PriceOut;
logic [3:0] CartCount;
logic [10:0] Total;
logic [10:0] Paid;
logic [10:0] Balance; 
logic [10:0] Change;

logic [0:15][7:0] TopLine;
logic [0:15][7:0] BottomLine;

Reset ResetSig(.clk(clk), .RstIn(Buttons[3]), .RstOut(Rst));

InputSynchronizer Sync0(.clk(clk), .signal_in(Buttons[0]), .signalSynced(Synced0));
InputSynchronizer Sync1(.clk(clk), .signal_in(Buttons[1]), .signalSynced(Synced1));
InputSynchronizer Sync2(.clk(clk), .signal_in(Buttons[2]), .signalSynced(Synced2));

EdgeDetector Edge0(.clk(clk), .rstSync(Rst), .signal(Synced0), .RisingEdge(Press0));
EdgeDetector Edge1(.clk(clk), .rstSync(Rst), .signal(Synced1), .RisingEdge(Press1));
EdgeDetector Edge2(.clk(clk), .rstSync(Rst), .signal(Synced2), .RisingEdge(Press2));

MooresFSM Moores(.clk(clk), .Reset(Rst), .Press0(Press0), .Press1(Press1), .Press2(Press2),
.ModeSel(SwitchMode), .InStock(InStock), .CartFull(CartFull), .CartEmpty(CartEmpty),
.PaidEnough(PaidEnough), .LastItem(LastItem), .WriteStock(WriteStock), .WritePrice(WritePrice),
.AddToCart(AddToCart), .AddMoney(AddMoney), .ClearCart(ClearCart), .Deducting(Deducting),
.NextDeduct(NextDeduct), .PaidLED(LEDGreen7), .FailLED(LEDRed0), .DisplayMode(DisplayMode)
);

Controls cont(.clk(clk), .rstSync(Rst), .AddToCart(AddToCart), .AddMoney(AddMoney),
.ClearCart(ClearCart), .Deducting(Deducting), .NextDeduct(NextDeduct),
.Selection({SwitchRow, SwitchCol}), .Keypad(SwitchKeypad), .StockOut(StockOut), .PriceOut(PriceOut),
.MemAddress(MemAddress), .MemData(MemData), .CartCount(CartCount), .Total(Total), .Paid(Paid),
.Balance(Balance), .Change(Change), .InStock(InStock), .CartFull(CartFull),
.CartEmpty(CartEmpty), .PaidEnough(PaidEnough), .LastItem(LastItem)
);

Inventory inv(.clk(clk), .WriteStock(WriteStock), .WritePrice(WritePrice), .Address(MemAddress),
.DataIn(MemData), .StockOut(StockOut), .PriceOut(PriceOut)
);

Screen OutputScreen(.DisplayMode(DisplayMode), .Selection({SwitchRow, SwitchCol}), .SwitchMode(SwitchMode), .Keypad(SwitchKeypad), .ItemStock(StockOut),
.ItemPrice(PriceOut), .CartCount(CartCount), .Total(Total), .Balance(Balance), .Change(Change),
.Paid(Paid), .TopLine(TopLine), .BottomLine(BottomLine)
);

LCD LCDOutput(.clk(clk), .rstSync(Rst), .TopLine(TopLine), .BottomLine(BottomLine), .LCDData(LCDData),
.LCDRegisters(LCDRegisters), .LCDEnable(LCDEnable)
);

assign LCDReadWrite = 0;
assign LCDOn = 1;
endmodule
