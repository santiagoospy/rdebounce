BIN = rdebounce

all: $(BIN)

$(BIN): src/rdebounce.swift
	swiftc -O src/rdebounce.swift -o $(BIN)

run: $(BIN)
	./$(BIN) --verbose

clean:
	rm -f $(BIN)
