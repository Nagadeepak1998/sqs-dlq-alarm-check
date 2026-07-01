# Case Study: SQS DLQ Alarm Readiness Gate

## Context

Asynchronous systems often look healthy until a downstream worker starts failing and messages pile up in a dead-letter queue. The operational risk is rarely just the missing DLQ. The larger support gap is weak ownership, missing CloudWatch alarms, missing runbooks, and stale messages that nobody is watching.

This project models a production-readiness gate for SQS-backed workloads using a safe static inventory. It does not call AWS or require credentials, but it mirrors the questions a platform engineer should ask before a queue path is promoted.

## Design

- A shared evaluator checks queue ownership, redrive policies, DLQ existence, receive counts, visible-message alarms, alarm thresholds, alarm periods, runbooks, and existing DLQ backlog.
- The CLI supports terminal output, JSON artifacts for CI, and Markdown reports for release reviews.
- The FastAPI service exposes `/review`, `/health`, and `/metrics` so the same checks can run as a small internal readiness service.
- Prometheus-style metrics summarize the latest review decision and finding counts by severity.

## Example Workflow

1. Export or assemble a safe queue inventory JSON without secrets.
2. Run the CLI during release review:

   ```bash
   python -m sqs_dlq_alarm_check samples/risky_inventory.json \
     --format json \
     --output reports/risky_inventory_report.json \
     --report-md reports/risky_inventory_review.md
   ```

3. Attach the Markdown report to a handoff, release ticket, or production-readiness review.
4. Run the API when a team wants this gate behind a service endpoint:

   ```bash
   python -m uvicorn sqs_dlq_alarm_api:app --reload
   ```

## What This Demonstrates

- Cloud platform reliability judgment for AWS SQS workloads.
- CI/CD gate design with deterministic pass/review decisions.
- SRE-friendly evidence artifacts for handoffs and release reviews.
- API and CLI parity through one shared evaluator.
- Honest local verification without claiming live AWS or CloudWatch access.

## Limitations

- The project reviews static inventory data only.
- It does not prove CloudWatch alarm actions notify the correct on-call route.
- It does not call AWS APIs, inspect IAM permissions, or mutate infrastructure.
- It should complement, not replace, live infrastructure validation.
