.PHONY: setup test smoke sample-json sample-report api demo clean

PYTHON ?= python3
VENV ?= .venv
BIN := $(VENV)/bin

setup:
	$(PYTHON) -m venv $(VENV)
	$(BIN)/python -m pip install --upgrade pip
	$(BIN)/python -m pip install -e ".[test]"

test:
	$(PYTHON) -m unittest discover -s tests
	$(PYTHON) -m py_compile sqs_dlq_alarm_check.py sqs_dlq_alarm_api.py tests/test_sqs_dlq_alarm_check.py

smoke:
	$(PYTHON) -m sqs_dlq_alarm_check samples/safe_inventory.json
	@$(PYTHON) -m sqs_dlq_alarm_check samples/risky_inventory.json; rc=$$?; \
	if [ "$$rc" -ne 1 ]; then \
		echo "Expected risky sample to exit 1, got $$rc"; \
		exit 1; \
	fi

sample-json:
	@mkdir -p reports
	@$(PYTHON) -m sqs_dlq_alarm_check samples/risky_inventory.json --format json --output reports/risky_inventory_report.json; rc=$$?; \
	if [ "$$rc" -ne 1 ]; then \
		echo "Expected risky sample to exit 1, got $$rc"; \
		exit 1; \
	fi

sample-report:
	@mkdir -p reports
	@$(PYTHON) -m sqs_dlq_alarm_check samples/risky_inventory.json --report-md reports/risky_inventory_review.md; rc=$$?; \
	if [ "$$rc" -ne 1 ]; then \
		echo "Expected risky sample to exit 1, got $$rc"; \
		exit 1; \
	fi

api:
	$(PYTHON) -m uvicorn sqs_dlq_alarm_api:app --reload

demo:
	$(PYTHON) -m sqs_dlq_alarm_check samples/safe_inventory.json
	- $(PYTHON) -m sqs_dlq_alarm_check samples/risky_inventory.json

clean:
	rm -rf $(VENV) __pycache__ tests/__pycache__ .pytest_cache build dist *.egg-info reports
