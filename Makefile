.PHONY: setup test smoke demo clean

PYTHON ?= python3
VENV ?= .venv
BIN := $(VENV)/bin

setup:
	$(PYTHON) -m venv $(VENV)
	$(BIN)/python -m pip install --upgrade pip
	$(BIN)/python -m pip install -e ".[test]"

test:
	python -m unittest discover -s tests
	python -m py_compile sqs_dlq_alarm_check.py tests/test_sqs_dlq_alarm_check.py

smoke:
	python -m sqs_dlq_alarm_check samples/safe_inventory.json
	@python -m sqs_dlq_alarm_check samples/risky_inventory.json; rc=$$?; \
	if [ "$$rc" -ne 1 ]; then \
		echo "Expected risky sample to exit 1, got $$rc"; \
		exit 1; \
	fi

demo:
	python -m sqs_dlq_alarm_check samples/safe_inventory.json
	- python -m sqs_dlq_alarm_check samples/risky_inventory.json

clean:
	rm -rf $(VENV) __pycache__ tests/__pycache__ .pytest_cache build dist *.egg-info
