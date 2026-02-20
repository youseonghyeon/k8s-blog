{{/*
Thanos objstore Secret 이름 반환
- objstoreSecret.existingSecret 이 지정되면 그것을 사용
- 그렇지 않으면 이 차트가 생성하는 Secret 이름 반환
*/}}
{{- define "monitoring-stack.objstoreSecretName" -}}
{{- if .Values.objstoreSecret.existingSecret -}}
  {{- .Values.objstoreSecret.existingSecret -}}
{{- else -}}
  {{- printf "%s-thanos-objstore" .Release.Name -}}
{{- end -}}
{{- end }}

{{/*
PostgreSQL 호스트 (bitnami postgresql Service 이름)
*/}}
{{- define "monitoring-stack.postgresqlHost" -}}
{{- printf "%s-postgresql" .Release.Name -}}
{{- end }}

{{/*
Thanos Query 호스트
*/}}
{{- define "monitoring-stack.thanosQueryHost" -}}
{{- printf "%s-thanos-query" .Release.Name -}}
{{- end }}
