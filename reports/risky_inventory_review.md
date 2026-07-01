# SQS DLQ Alarm Readiness Review

- Decision: `review`
- Queues reviewed: `4`
- Source queues: `2`
- Dead-letter queues: `2`
- Findings: `12`
- Max DLQ alarm threshold: `10`

## Severity Summary

| Severity | Count |
| --- | ---: |
| HIGH | 7 |
| MEDIUM | 5 |
| LOW | 0 |

## Findings

- **HIGH** `audit-dlq` - missing DLQ visible-messages alarm
- **HIGH** `billing-events` - production queue is missing an owner
- **HIGH** `billing-events` - redrive policy points to unknown DLQ 'billing-events-missing-dlq'
- **MEDIUM** `billing-events` - max_receive_count should be at least 3 before sending to DLQ
- **HIGH** `orders-dlq` - production DLQ is missing an owner
- **MEDIUM** `orders-dlq` - DLQ alarm threshold 25 is above 10
- **MEDIUM** `orders-dlq` - DLQ alarm period should be 5 minutes or less
- **MEDIUM** `orders-dlq` - DLQ alarm is missing a runbook link
- **HIGH** `orders-dlq` - DLQ currently has 7 visible message(s)
- **MEDIUM** `orders-dlq` - oldest DLQ message is older than 1 hour
- **HIGH** `support-notifications` - production queue is missing an owner
- **HIGH** `support-notifications` - missing dead-letter queue redrive policy

## Operational Notes

- This report is generated from a static inventory export.
- It does not call AWS or verify live CloudWatch alarm actions.
- Review owners, runbooks, and paging routes before treating a queue path as production-ready.
