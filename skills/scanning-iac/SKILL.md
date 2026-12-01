---
name: scanning-iac
description: Use when writing or changing Terraform, Kubernetes manifests, Helm charts, CloudFormation, or other infrastructure-as-code, or checking cloud config for public exposure and excess permissions.
---

# Scanning Infrastructure as Code

**REQUIRED BACKGROUND:** `secure-by-default` (gate, exit codes, install policy).

## Run

`scan.sh` detects `*.tf`, Dockerfiles, compose files, Helm charts, Kustomize, Kubernetes and CloudFormation YAML, and runs Trivy's misconfiguration scanner.

```bash
trivy config --format sarif --output iac.sarif .
trivy config --tf-vars prod.tfvars .          # when variables change results
```

Optional second opinion: `pipx install checkov && checkov -d . -o sarif`.

## Defaults to write

- **Network**: no `0.0.0.0/0` on admin or database ports; private subnets for data stores.
- **Storage**: encryption at rest on, public access blocked, versioning and access logs on.
- **IAM**: no `*` actions or resources; scoped roles per workload; no long-lived keys in code.
- **Kubernetes**: `runAsNonRoot`, `readOnlyRootFilesystem`, `allowPrivilegeEscalation: false`, dropped capabilities, resource limits, no `hostNetwork`/`privileged`, no default service account token mounting.
- **State**: remote encrypted Terraform state; never commit `*.tfstate` or `*.tfvars` with secrets.

## Fix

Change the resource, not the rule. A finding that is intentional (a public website bucket) gets an inline ignore with a reason (`#trivy:ignore:<ID>` above the block) and a note to the user.
