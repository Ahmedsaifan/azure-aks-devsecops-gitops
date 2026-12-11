AZURE AKS DEVSECOPS & GITOPS
============================

FIGURE 1. END-TO-END ARCHITECTURE FLOW
=====================================
Rendered banner counterpart in README.md: docs/architecture-banner.svg

  [Developer / Git push]
            |
            v
  [GitHub Actions: tests + CI]
            |
            v
  [SonarQube: Quality Gate]
            | gate passes
            v
  [Trivy: configuration + secret scan]
            |
            v
  [Docker build]
            |
            v
  [Trivy: container image scan]
            |
            v
  [Docker Hub: push commit-SHA image]
            |
            v
  [Argo CD: sync GitOps manifest]
            |
            v
  [Azure AKS: deploy application]
            |
            +---- runtime telemetry ---->
                  [Grafana Alloy: AKS metrics, events, pod logs]
                                   |
                                   v
                  [Grafana Cloud: monitoring]

AKS nodes pull the commit-SHA image from Docker Hub. Argo CD applies the desired
Kubernetes manifests from Git; Grafana Alloy sends AKS telemetry to Grafana Cloud.
This is the target architecture. Cloud resources and external services require
user account configuration and deployment.

1. PROJECT OVERVIEW
-------------------
A Python API and delivery workflow for Azure Kubernetes Service (AKS). The repository includes application code and tests, a container build, GitHub Actions CI, Kubernetes and Argo CD manifests, Terraform starter configuration, and Grafana Kubernetes Monitoring values. No Azure resources or third-party services are provisioned automatically.

2. ARCHITECTURE & DATA FLOW
---------------------------
Developer push / pull request
  -> GitHub Actions runs tests
  -> SonarQube Cloud checks code and coverage against its Quality Gate
  -> Trivy scans configuration and repository secrets (HIGH/CRITICAL findings fail)
  -> Docker builds the application image; Trivy scans it (fixable HIGH/CRITICAL findings fail; unfixed vulnerabilities are ignored)
  -> Docker Hub receives a commit-SHA-tagged image on configured main-branch pushes
  -> CI updates k8s/deployment.yaml; Argo CD reconciles the desired version on Azure AKS
  -> Grafana Alloy sends AKS metrics, events, and pod logs to Grafana Cloud

3. TECH STACK
-------------
Cloud/Kubernetes: Microsoft Azure, AKS
Application: Python 3.12, Flask, Prometheus client, Gunicorn
CI: GitHub Actions
Code quality: SonarQube Cloud / SonarCloud Quality Gate
Scanning: Trivy (container vulnerabilities, IaC/Kubernetes configuration, secrets)
Registry: Docker Hub
GitOps: Argo CD
Observability: Grafana Kubernetes Monitoring, Alloy, Grafana Cloud
Infrastructure as code: Terraform, AzureRM provider
Tests: pytest, pytest-cov

4. REPOSITORY STRUCTURE
-----------------------
.github/workflows/ci-devsecops.yml   CI, quality gate, scans, image publish, GitOps update
app/app.py                           Flask API with /health and /metrics
app/test_app.py                      API unit tests
app/requirements.txt                 Runtime packages
app/requirements-dev.txt             Test packages
app/Dockerfile                       Multi-stage non-root container
app/.dockerignore                    Container build-context exclusions
docs/architecture-banner.svg         README diagram
k8s/deployment.yaml                  AKS Deployment and ClusterIP Service
k8s/argocd-app.yaml                  Argo CD Application
k8s/grafana-cloud-values.yaml        Grafana Cloud monitoring / Alloy chart values
terraform/main.tf                    Resource group and AKS cluster
terraform/terraform.tfvars.example   Example lab settings
terraform/.gitignore                 Local Terraform state and variable exclusions
sonar-project.properties             SonarQube Cloud analysis settings
.gitignore                           Local state and secret-file exclusions
README.md                            Rendered documentation and banner
README.txt                           This plain-text companion

5. SETUP NOTES
--------------
Install Python 3.12, Docker, Azure CLI, Terraform 1.6+, kubectl, Helm 3, and Git. Run the API and tests using the commands in README.md.

GitHub Actions requires SONAR_TOKEN and variables SONAR_PROJECT_KEY and SONAR_ORGANIZATION for the SonarQube Cloud gate. Main-branch Docker publishing also needs DOCKERHUB_USERNAME and DOCKERHUB_TOKEN. Enable Actions write access to contents for the GitOps manifest update.

Before applying Terraform, check Azure pricing, quota, and regional SKU availability, set a budget alert, and inspect the plan. Grafana Cloud URLs, user IDs, and tokens are account-specific; configure the Secret described in README.md without committing credentials. Review each deployment and destroy the lab resources when finished.

Full local run, AKS, Argo CD, Grafana Cloud, and teardown instructions are in README.md.
