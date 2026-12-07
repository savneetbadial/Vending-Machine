module Controls(
input logic clk,
input logic rstSync,
input logic AddToCart,
input logic AddMoney,
input logic ClearCart,
input logic Deducting,
input logic NextDeduct,
input logic [3:0] Selection,
input logic [7:0] Keypad,
input logic [6:0] StockOut,
input logic [6:0] PriceOut,
output logic [3:0] MemAddress,
output logic [6:0] MemData,
output logic [3:0] CartCount,
output logic [10:0] Total,
output logic [10:0] Paid,
output logic [10:0] Balance,
output logic [10:0] Change,
output logic InStock,
output logic CartFull,
output logic CartEmpty,
output logic PaidEnough,
output logic LastItem
);

logic [3:0] CartList [0:7];
logic [2:0] DeductIndex;
logic [3:0] CountInCart;


always_ff @(posedge clk or negedge rstSync)
begin

if (!rstSync)
begin
	CartCount <= 0;
	Total <= 0;
	Paid <= 0;
	DeductIndex <= 0;
	for(int i=0; i < 8; i++)
	CartList[i] <= 0;
end

else if (ClearCart)
begin
	CartCount <= 0;
	Total <= 0;
	Paid <= 0;
	DeductIndex <= 0;
end

else if (AddToCart)
begin
	CartList[CartCount[2:0]] <= Selection;
	CartCount <= CartCount + 1;
	Total <= Total + PriceOut;
	
end

else if (AddMoney)
	Paid <= Paid + Keypad;
	
else if (NextDeduct)
	DeductIndex <= DeductIndex + 1;
end

always_comb
begin
	CountInCart = 0;
	for(int i=0; i < 8; i++)
	if ((i < CartCount) && (CartList[i] == Selection))
	CountInCart = CountInCart + 1;
end

always_comb
begin
	if(Deducting)
		MemAddress = CartList[DeductIndex];
	else
		MemAddress = Selection;
end

always_comb
begin
if (Deducting)
begin
	if (StockOut == 0)
		MemData = 0;
	else
		MemData = StockOut - 1;
	end
	else if (Keypad > 99)
		MemData = 99;
	else
		MemData = Keypad[6:0];
end

always_comb
begin
	if (Paid >= Total)
	begin
		Balance = 0;
		Change = Paid - Total;
	end
	else
	begin
		Balance = Total - Paid;
		Change = 0;
	end
end

assign InStock = (StockOut > CountInCart);
assign CartFull = (CartCount == 8);
assign CartEmpty = (CartCount == 0);
assign PaidEnough = (Paid >= Total);
assign LastItem = (DeductIndex == (CartCount - 1));
endmodule
