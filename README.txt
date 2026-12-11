AZURE AKS DEVSECOPS & GITOPS
============================

Architecture banner: docs/architecture-banner.svg
The rendered banner appears at the top of README.md (GitHub does not render images in plain-text README.txt).

1. PROJECT OVERVIEW
-------------------
A Python API and delivery workflow for Azure Kubernetes Service (AKS). The repository includes application code and tests, a container build, GitHub Actions CI, Kubernetes and Argo CD manifests, Terraform starter configuration, and Grafana Kubernetes Monitoring values. No Azure resources or third-party services are provisioned automatically.

2. ARCHITECTURE & DATA FLOW
---------------------------
Developer push / pull request
  -> GitHub Actions runs tests and Trivy configuration/secret scanning (HIGH/CRITICAL findings fail)
  -> SonarQube Cloud (formerly SonarCloud) checks code and coverage against its Quality Gate
  -> Docker build and Trivy image vulnerability scan (fixable HIGH/CRITICAL fails; unfixed findings are ignored)
  -> Docker Hub receives a commit-SHA-tagged image on configured main-branch pushes
  -> CI updates k8s/deployment.yaml; Argo CD reconciles the desired version on Azure AKS
  -> Grafana Alloy sends AKS metrics, events, and pod logs to Grafana Cloud

The diagram is a target architecture. Service credentials and cloud resources require user configuration and deployment.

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
