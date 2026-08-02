# Examples

- `sample-app/` — a minimal Python service instrumented with the Prometheus
  client library and the OpenTelemetry SDK, emitting exactly the metrics
  (`http_requests_total`, `http_request_duration_seconds`) and traces the
  `Application` dashboard and `tracing/` stack expect. Use it to see the
  whole platform work end-to-end without needing a real production
  workload.
- `argocd/application.yaml` — an Argo CD `Application` pointed at
  `helm/monitoring-stack`, referenced from
  [`../docs/getting-started.md#gitops`](../docs/getting-started.md#gitops).

Deploy the sample app:
```bash
kubectl apply -f examples/sample-app/deployment.yaml
kubectl apply -f examples/sample-app/service.yaml
kubectl apply -f ../monitoring/prometheus/servicemonitors/sample-app.yaml
```
Then open the `Application` dashboard in Grafana and generate some traffic:
```bash
kubectl -n default run load --image=busybox --rm -it --restart=Never -- \
  sh -c "while true; do wget -qO- http://sample-app; sleep 0.2; done"
```
