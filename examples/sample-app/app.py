"""Minimal instrumented service used to exercise the monitoring stack
end-to-end: emits Prometheus metrics matching the Application dashboard's
queries (job:http_requests:rate5m etc. in
monitoring/prometheus/recording-rules/http.yaml) and OpenTelemetry traces
shipped to the collector in tracing/opentelemetry/.
"""
import os
import random
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

from opentelemetry import trace
from opentelemetry.exporter.otlp.proto.grpc.trace_exporter import OTLPSpanExporter
from opentelemetry.sdk.resources import Resource
from opentelemetry.sdk.trace import TracerProvider
from opentelemetry.sdk.trace.export import BatchSpanProcessor
from prometheus_client import Counter, Histogram, generate_latest, CONTENT_TYPE_LATEST

OTEL_ENDPOINT = os.environ.get("OTEL_EXPORTER_OTLP_ENDPOINT", "http://otel-collector.monitoring.svc:4317")

trace.set_tracer_provider(
    TracerProvider(resource=Resource.create({"service.name": "sample-app"}))
)
trace.get_tracer_provider().add_span_processor(
    BatchSpanProcessor(OTLPSpanExporter(endpoint=OTEL_ENDPOINT, insecure=True))
)
tracer = trace.get_tracer(__name__)

REQUEST_COUNT = Counter(
    "http_requests_total", "Total HTTP requests", ["method", "path", "status"]
)
REQUEST_LATENCY = Histogram(
    "http_request_duration_seconds", "HTTP request latency", ["method", "path"]
)


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == "/metrics":
            body = generate_latest()
            self.send_response(200)
            self.send_header("Content-Type", CONTENT_TYPE_LATEST)
            self.end_headers()
            self.wfile.write(body)
            return

        with tracer.start_as_current_span("handle_request") as span:
            start = time.time()
            span.set_attribute("http.path", self.path)

            # Simulate variable latency and an occasional error, so the
            # Application dashboard's latency/error-rate panels have
            # something interesting to show.
            time.sleep(random.uniform(0.01, 0.2))
            status = 500 if random.random() < 0.02 else 200

            REQUEST_LATENCY.labels("GET", self.path).observe(time.time() - start)
            REQUEST_COUNT.labels("GET", self.path, str(status)).inc()

            self.send_response(status)
            self.send_header("Content-Type", "text/plain")
            self.end_headers()
            self.wfile.write(b"ok" if status == 200 else b"error")

    def log_message(self, format, *args):
        pass  # noisy per-request access logs add nothing here; Loki tails stdout for real deployments


if __name__ == "__main__":
    port = int(os.environ.get("PORT", "8080"))
    ThreadingHTTPServer(("0.0.0.0", port), Handler).serve_forever()
