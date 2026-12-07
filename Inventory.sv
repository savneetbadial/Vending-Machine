module Inventory(
input logic clk,
input logic WriteStock,
input logic WritePrice,
input logic [3:0] Address,
input logic [6:0] DataIn,
output logic [6:0] StockOut,
output logic [6:0] PriceOut
);

reg [6:0] Stock [0:15];
reg [6:0] Price [0:15];

initial
begin
	for(int i=0; i < 16; i++)
	begin
		Stock[i] = 7'd5;
		Price[i] = i + 1;
	end
end

always @(posedge clk)
begin
	if (WriteStock == 1'b1)
		Stock[Address] <= DataIn;
	if (WritePrice == 1'b1)
		Price[Address] <= DataIn;
	StockOut <= Stock[Address];
	PriceOut <= Price[Address];
end
endmodule
