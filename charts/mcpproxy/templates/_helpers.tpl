{{- define "mcpproxy.fullname" -}}
{{- .Values.fullnameOverride | default .Release.Name | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "mcpproxy.labels" -}}
app.kubernetes.io/name: mcpproxy
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/version: {{ .Values.image.tag | default .Chart.AppVersion | quote }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
helm.sh/chart: {{ .Chart.Name }}-{{ .Chart.Version }}
{{- end -}}

{{- define "mcpproxy.selectorLabels" -}}
app.kubernetes.io/name: mcpproxy
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end -}}

{{- define "mcpproxy.serviceAccountName" -}}
{{- if .Values.serviceAccount.create -}}
{{ .Values.serviceAccount.name | default (include "mcpproxy.fullname" .) }}
{{- else -}}
{{ .Values.serviceAccount.name | default "" }}
{{- end -}}
{{- end -}}

{{- define "mcpproxy.secretName" -}}
{{- if .Values.apiKey.existingSecret -}}
{{ .Values.apiKey.existingSecret }}
{{- else if .Values.apiKey.create -}}
{{ include "mcpproxy.fullname" . }}
{{- end -}}
{{- end -}}

{{- define "mcpproxy.kubedock.fullname" -}}
{{- printf "%s-%s" (include "mcpproxy.fullname" .) "kubedock" | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "mcpproxy.kubedock.selectorLabels" -}}
app.kubernetes.io/name: kubedock
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end -}}

{{- define "mcpproxy.kubedock.serviceAccountName" -}}
{{- if .Values.kubedock.serviceAccount.create -}}
{{ .Values.kubedock.serviceAccount.name | default (include "mcpproxy.kubedock.fullname" .) }}
{{- else -}}
{{ .Values.kubedock.serviceAccount.name | default "" }}
{{- end -}}
{{- end -}}
