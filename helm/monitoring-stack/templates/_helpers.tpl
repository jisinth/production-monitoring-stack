{{/*
Common labels applied to any resource templated directly by this umbrella
chart (sub-charts manage their own labels independently).
*/}}
{{- define "monitoring-stack.labels" -}}
app.kubernetes.io/part-of: production-monitoring-stack
app.kubernetes.io/managed-by: {{ .Release.Service }}
helm.sh/chart: {{ .Chart.Name }}-{{ .Chart.Version }}
{{- end -}}
