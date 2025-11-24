.PHONY: all compile shell clean test examples integration load benchmark distributed help

all: compile

compile:
	rebar3 compile

shell: compile
	rebar3 shell

clean:
	rebar3 clean
	rm -rf _build

# Run integration tests
test: compile
	escript tests/integration_test.erl

# Run all examples
examples: compile
	@echo "Running basic rate limiting example..."
	escript examples/basic_rate_limiting.erl
	@echo ""
	@echo "Running fault tolerance example..."
	escript examples/fault_tolerance_demo.erl
	@echo ""
	@echo "Running hot reload example..."
	escript examples/hot_reload_demo.erl

# Individual examples
basic: compile
	escript examples/basic_rate_limiting.erl

fault-tolerance: compile
	escript examples/fault_tolerance_demo.erl

hot-reload: compile
	escript examples/hot_reload_demo.erl

# Load testing
load: compile
	escript tests/load_test.erl

benchmark: compile
	escript tests/integration_test.erl

# Distributed node
distributed: compile
	escript examples/distributed_node.erl

# Integration test
integration: test

help:
	@echo "Available targets:"
	@echo ""
	@echo "Build & Run:"
	@echo "  make compile       - Compile the project"
	@echo "  make shell         - Start interactive Erlang shell"
	@echo "  make test          - Run integration tests"
	@echo "  make examples      - Run all examples"
	@echo ""
	@echo "Examples:"
	@echo "  make basic         - Basic rate limiting example"
	@echo "  make fault-tolerance - Fault tolerance & crash recovery"
	@echo "  make hot-reload    - Hot code reloading demo"
	@echo "  make distributed   - Distributed Erlang node"
	@echo ""
	@echo "Testing:"
	@echo "  make load          - Run load test"
	@echo "  make benchmark     - Run performance benchmarks"
	@echo "  make integration   - Run integration tests"
	@echo ""
	@echo "Maintenance:"
	@echo "  make clean         - Clean build artifacts"
