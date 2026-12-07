module Reset(
input logic clk,
input logic RstIn,
output logic RstOut
);

logic Rst;

always_ff @(posedge clk or negedge RstIn)
begin
	if(RstIn == 1'b0)
	begin
		Rst <= 1'b0;
		RstOut <= 1'b0;
	end
	else
	begin
		Rst <= 1'b1;
		RstOut <= Rst;
	end
end
endmodule
