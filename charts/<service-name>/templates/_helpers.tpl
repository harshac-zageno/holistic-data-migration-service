{{/*
Expand the name of the chart.
*/}}
{{- define "<service-name>.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
We truncate at 63 chars because some Kubernetes name fields are limited to this (by the DNS naming spec).
If release name contains chart name it will be used as a full name.
*/}}
{{- define "<service-name>.fullname" -}}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- $name := default .Chart.Name .Values.nameOverride }}
{{- if contains $name .Release.Name }}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Create chart name and version as used by the chart label.
*/}}
{{- define "<service-name>.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "<service-name>.labels" -}}
{{ include "<service-name>.selectorLabels" . }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "<service-name>.selectorLabels" -}}
app.kubernetes.io/component: {{ include "<service-name>.name" . }}
{{- end }}

{{/*
Pod annotations
*/}}
{{- define "<service-name>.podAnnotations" -}}
cluster-autoscaler.kubernetes.io/safe-to-evict: "true"
{{- end }}

{{/*
Create the name of the service account to use
*/}}
{{- define "<service-name>.serviceAccountName" -}}
{{- if .Values.serviceAccount.create }}
{{- default (include "<service-name>.fullname" .) .Values.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.serviceAccount.name }}
{{- end }}
{{- end }}

{{/*
Create service account workload identity annotation to use
*/}}
{{- define "<service-name>.gcpServiceAccountAnnotation" -}}
{{ include "<service-name>.serviceAccountName" . }}@{{ .Values.gcp.projectId }}.iam.gserviceaccount.com
{{- end -}}
