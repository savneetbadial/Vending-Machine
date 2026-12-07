module InputSynchronizer(
input logic clk,
input logic signal_in,
output logic signalSynced
);


logic sigFF1 = 1'b1;
logic sigFF2 = 1'b1;

always_ff @(posedge clk)
begin
	sigFF1 <= signal_in;
	sigFF2 <= sigFF1;
end

assign signalSynced = ~sigFF2;
endmodule
