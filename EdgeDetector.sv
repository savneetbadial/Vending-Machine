module EdgeDetector(
input logic clk,
input logic rstSync,
input logic signal,
output logic RisingEdge
);

logic sig_FF1 = 1'b0;

always_ff @(posedge clk or negedge rstSync)
begin
	if (!rstSync)
		sig_FF1 <= 1'b0;
	else
		sig_FF1 <= signal;
end

assign RisingEdge = signal & ~sig_FF1;
endmodule
