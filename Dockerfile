FROM python:3.12-slim

WORKDIR /app
COPY pyproject.toml README.md sqs_dlq_alarm_check.py ./
RUN python -m pip install --no-cache-dir .

ENTRYPOINT ["sqs-dlq-alarm-check"]
