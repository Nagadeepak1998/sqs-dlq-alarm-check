"""FastAPI wrapper for SQS DLQ alarm readiness reviews."""

from __future__ import annotations

from typing import Any

from fastapi import FastAPI, HTTPException, Response

from sqs_dlq_alarm_check import (
    DEFAULT_MAX_DLQ_ALARM_THRESHOLD,
    build_review_report,
    render_metrics,
)


app = FastAPI(
    title="SQS DLQ Alarm Check",
    version="0.2.0",
    description="Review SQS inventories for DLQ alarm, ownership, and runbook readiness gaps.",
)

_latest_report: dict[str, Any] = build_review_report([], max_threshold=DEFAULT_MAX_DLQ_ALARM_THRESHOLD)


@app.get("/health")
def health() -> dict[str, str]:
    return {"status": "ok"}


@app.post("/review")
def review_inventory(payload: dict[str, Any]) -> dict[str, Any]:
    queues = payload.get("queues")
    max_threshold = payload.get("max_dlq_alarm_threshold", DEFAULT_MAX_DLQ_ALARM_THRESHOLD)
    if not isinstance(queues, list):
        raise HTTPException(status_code=400, detail="expected payload with queues list")
    if not isinstance(max_threshold, int) or isinstance(max_threshold, bool) or max_threshold < 1:
        raise HTTPException(status_code=400, detail="max_dlq_alarm_threshold must be a positive integer")

    try:
        report = build_review_report(queues, max_threshold=max_threshold)
    except (KeyError, TypeError, ValueError) as exc:
        raise HTTPException(status_code=400, detail=f"invalid inventory: {exc}") from exc

    global _latest_report
    _latest_report = report
    return report


@app.get("/metrics")
def metrics() -> Response:
    return Response(render_metrics(_latest_report), media_type="text/plain; version=0.0.4")
