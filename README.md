# SQS DLQ Alarm Check

SQS DLQ Alarm Check is a production-shaped cloud reliability gate for reviewing Amazon SQS queue inventories before an asynchronous service path is treated as production-ready.

It focuses on the support gaps that usually matter during an incident: important queues need DLQs, DLQs need visible-message alarms, alarms need useful thresholds and runbooks, and production queues need clear owners.

## Problem

Dead-letter queues are only useful when somebody can see and respond to them. A queue can have a DLQ configured but still be risky if the redrive target is missing, the alarm threshold is too high, the alarm has no runbook, or the DLQ already contains old messages.

This project turns a static SQS inventory export into a deterministic readiness check that can run locally, in CI, or as part of a release review.

## Features

- Flags production queues without owners.
- Flags production or critical queues without DLQ redrive policies.
- Detects redrive policies that point to missing DLQs.
- Flags low `max_receive_count` values.
- Checks DLQs for `ApproximateNumberOfMessagesVisible` alarms.
- Flags weak DLQ alarm thresholds, long alarm periods, and missing runbooks.
- Flags DLQs that already contain visible or old messages.
- Writes JSON reports for CI artifacts and Markdown reports for release reviews.
- Exposes a FastAPI `/review` endpoint and Prometheus-style `/metrics` endpoint using the same evaluator as the CLI.
- Returns useful exit codes for release gates: `0` pass, `1` findings, `2` invalid input.

## Tech Stack

- Python 3.10+
- FastAPI for the service wrapper
- `unittest` for tests
- Optional Docker image for isolated CLI runs

## Architecture

```text
SQS inventory JSON
        |
        v
load_inventory()
        |
        v
build_review_report()
   |              |
   v              v
CLI reports      FastAPI /review
   |              |
   v              v
JSON/Markdown    Prometheus metrics
        |
        v
release-gate decision + evidence artifacts
```

## Repository Structure

```text
.
|-- Dockerfile
|-- Makefile
|-- README.md
|-- docs
|   |-- CASE_STUDY.md
|   `-- github-actions
|       `-- ci.yml
|-- pyproject.toml
|-- samples
|   |-- risky_inventory.json
|   `-- safe_inventory.json
|-- sqs_dlq_alarm_api.py
|-- sqs_dlq_alarm_check.py
`-- tests
    `-- test_sqs_dlq_alarm_check.py
```

## Setup

```bash
python3 -m venv .venv
. .venv/bin/activate
python -m pip install --upgrade pip
python -m pip install -e ".[test]"
```

## How To Run

Check a ready inventory:

```bash
python -m sqs_dlq_alarm_check samples/safe_inventory.json
```

Expected output:

```text
PASS: SQS DLQ alarm coverage looks ready
```

Check a risky inventory:

```bash
python -m sqs_dlq_alarm_check samples/risky_inventory.json
```

Expected output starts with:

```text
FLAGGED: 12 SQS DLQ alarm issue(s) detected
```

Use the installed command:

```bash
sqs-dlq-alarm-check samples/risky_inventory.json
```

Tune the maximum acceptable DLQ visible-message alarm threshold:

```bash
sqs-dlq-alarm-check samples/risky_inventory.json --max-dlq-alarm-threshold 5
```

Write JSON and Markdown artifacts for a release review:

```bash
python -m sqs_dlq_alarm_check samples/risky_inventory.json \
  --format json \
  --output reports/risky_inventory_report.json \
  --report-md reports/risky_inventory_review.md
```

Generate the bundled sample artifacts:

```bash
make sample-json
make sample-report
```

The risky sample exits with `1` by design because findings were detected, while still writing the requested artifacts.

## Run The API

Install the API extra if you want `uvicorn`:

```bash
python -m pip install -e ".[api,test]"
```

Start the service:

```bash
python -m uvicorn sqs_dlq_alarm_api:app --reload
```

Review an inventory:

```bash
curl -s -X POST http://127.0.0.1:8000/review \
  -H "Content-Type: application/json" \
  --data @samples/risky_inventory.json
```

Check metrics:

```bash
curl -s http://127.0.0.1:8000/metrics
```

## Input Shape

```json
{
  "queues": [
    {
      "name": "payments-events",
      "environment": "prod",
      "owner": "payments-platform",
      "critical": true,
      "redrive_policy": {
        "dead_letter_queue": "payments-events-dlq",
        "max_receive_count": 5
      }
    },
    {
      "name": "payments-events-dlq",
      "environment": "prod",
      "owner": "payments-platform",
      "is_dead_letter_queue": true,
      "approximate_messages_visible": 0,
      "oldest_message_age_seconds": 0,
      "alarms": [
        {
          "metric_name": "ApproximateNumberOfMessagesVisible",
          "threshold": 1,
          "period_minutes": 5,
          "runbook": "https://runbooks.example/sqs/payments-events-dlq"
        }
      ]
    }
  ]
}
```

## Tests

```bash
make test
make smoke
```

Equivalent raw commands:

```bash
python -m unittest discover -s tests
python -m py_compile sqs_dlq_alarm_check.py sqs_dlq_alarm_api.py tests/test_sqs_dlq_alarm_check.py
python -m sqs_dlq_alarm_check samples/safe_inventory.json
python -m sqs_dlq_alarm_check samples/risky_inventory.json
```

The risky sample exits with `1` by design because findings were detected.

## Docker

Build:

```bash
docker build -t sqs-dlq-alarm-check .
```

Run:

```bash
docker run --rm -v "$PWD/samples:/data:ro" sqs-dlq-alarm-check /data/safe_inventory.json
```

## Demo

```bash
make demo
```

The demo runs both bundled samples and prints the pass and flagged outputs.

## GitHub Actions

The CI workflow template is stored at `docs/github-actions/ci.yml`.

It is not installed under `.github/workflows/` in this repo because the current GitHub token used for this automation does not have `workflow` scope. Copy it into `.github/workflows/ci.yml` after authenticating with workflow permission.

## What This Demonstrates

- Practical cloud reliability review for AWS SQS workloads.
- Deterministic release-gate style CLI design.
- API and CLI parity from one shared evaluator.
- JSON, Markdown, and metrics outputs for CI/CD and handoff workflows.
- Clear incident-support signals: ownership, runbooks, alarm quality, and queue health.
- Recruiter-readable platform engineering work without private production data or credentials.

## Future Improvements

- Support inventory exported from AWS CLI responses directly.
- Add SNS topic or paging-route checks for DLQ alarms.
- Add severity threshold flags such as `--fail-on high`.

## Notes

This tool does not call AWS and does not prove CloudWatch alarms are connected to the correct paging route. It reviews a static inventory for readiness signals that are useful before a release, support handoff, or production-readiness review.
