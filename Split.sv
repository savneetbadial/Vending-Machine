module Split(
	input logic [10:0] Magnitude,
	output logic [3:0] OnesPlace,
	output logic [3:0] TensPlace,
	output logic [3:0] HundredsPlace
);

	assign OnesPlace = Magnitude % 10;
	assign TensPlace = (Magnitude / 10) % 10;
	assign HundredsPlace = (Magnitude / 100) % 10;

endmodule
