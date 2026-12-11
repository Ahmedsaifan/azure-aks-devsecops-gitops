<p align="center">
  <img src="docs/architecture-banner.svg" alt="GitHub Actions security pipeline to Docker Hub, Azure AKS with Argo CD, and Grafana Cloud observability" width="100%">
</p>

# Azure AKS DevSecOps & GitOps

## 1. Project overview

A small Python API and end-to-end delivery workflow for Azure Kubernetes Service (AKS). The repository contains the service and tests, container build, GitHub Actions CI workflow, Kubernetes and Argo CD manifests, and Terraform starter configuration. Cloud infrastructure and external integrations require account setup and deployment; no Azure resources are created automatically.

## 2. Architecture & data flow

1. A pull request or push runs tests and builds the container in GitHub Actions.
2. If configured, SonarCloud analyzes code and coverage and waits for the configured quality gate.
3. Trivy scans the image and fails the workflow on unfixed HIGH or CRITICAL vulnerabilities.
4. On `main`, configured Docker Hub credentials enable publishing an image tagged with the commit SHA. The workflow updates the Kubernetes deployment manifest to that tag.
5. Argo CD watches the manifests and synchronizes the desired application version to AKS with a rolling update.
6. Grafana Alloy can collect cluster telemetry and send it to Grafana Cloud after you configure your stack.

The banner represents the target architecture. Cloud services must be configured and deployed separately.

## 3. Tech stack

| Area | Technology |
| --- | --- |
| Cloud and orchestration | Microsoft Azure, Azure Kubernetes Service |
| API and metrics | Python 3.12, Flask, Prometheus client, Gunicorn |
| CI | GitHub Actions |
| Code quality | SonarCloud (optional integration) |
| Container scanning | Trivy |
| Registry | Docker Hub |
| GitOps | Argo CD |
| Observability | Grafana Alloy, Grafana Cloud |
| Infrastructure as code | Terraform, AzureRM provider |
| Tests | pytest, pytest-cov |

## 4. Recommended GitHub repository structure

```text
azure-aks-devsecops-gitops/
├── .github/workflows/ci-devsecops.yml # Tests, quality analysis, scan, publish, GitOps update
├── app/
│   ├── app.py                         # Flask API: /health and /metrics
│   ├── test_app.py                    # API tests
│   ├── requirements.txt               # Runtime dependencies
│   ├── requirements-dev.txt           # Test dependencies
│   └── Dockerfile                     # Multi-stage non-root container
├── docs/architecture-banner.svg       # Architecture banner
├── k8s/
│   ├── deployment.yaml                # Deployment and ClusterIP Service
│   └── argocd-app.yaml                 # Argo CD Application resource
├── terraform/
│   ├── main.tf                        # Azure resource group and AKS cluster
│   ├── terraform.tfvars.example       # Example lab settings
│   └── .gitignore                     # Ignore local state and variables
├── .gitignore
├── sonar-project.properties           # SonarCloud analysis settings
└── README.md
```

## 5. Setup and execution

### Prerequisites

Python 3.12, Docker, Azure CLI, Terraform 1.6+, kubectl, and Git. Azure, Docker Hub, SonarCloud, and Grafana Cloud accounts are needed only for their integrations.

### Run locally

```bash
python -m venv .venv
source .venv/bin/activate
python -m pip install -r app/requirements-dev.txt
PYTHONPATH=app pytest app/ --cov=app --cov-report=term-missing
python app/app.py
```

The API listens on port `8080`; check `http://localhost:8080/health` and `/metrics`.

```bash
docker build -t devsecops-api:local -f app/Dockerfile app
docker run --rm -p 8080:8080 devsecops-api:local
```

### Configure GitHub Actions

In **Settings → Secrets and variables → Actions**, set secrets `DOCKERHUB_USERNAME` and `DOCKERHUB_TOKEN` to enable publishing and manifest updates. Create a Docker Hub repository named `azure-aks-devsecops-gitops`. For SonarCloud, set secret `SONAR_TOKEN` and variables `SONAR_PROJECT_KEY`, `SONAR_ORGANIZATION`; configure the quality gate in SonarCloud. Tests, build, and Trivy run without these optional credentials. Enable Actions write permission under **Settings → Actions → General → Workflow permissions** for the manifest update. Branch protection may restrict bot pushes.

### Provision AKS

> **Cost warning:** AKS, virtual machines, networking, load balancers, and monitoring can incur charges. Check current Azure pricing, quota, and regional SKU availability; set a budget alert; review the Terraform plan; and destroy the cluster when finished.

```bash
az login
az account set --subscription <your-subscription-id>
cp terraform/terraform.tfvars.example terraform/terraform.tfvars
terraform -chdir=terraform init
terraform -chdir=terraform plan -out=tfplan
terraform -chdir=terraform apply tfplan
```

The example provisions one `Standard_D2s_v5` node in `eastus2`. Confirm price and availability or adjust local `terraform/terraform.tfvars` before planning. Never apply without reviewing the plan.

```bash
az aks get-credentials --resource-group aks-devsecops-lab-rg --name aks-devsecops-lab-aks --overwrite-existing
kubectl get nodes
```

### Deploy with Argo CD

The initial deployment has a placeholder Docker Hub image. Publish an image and let CI update the manifest, or edit the image field to a valid image you control before syncing.

```bash
kubectl create namespace argocd
kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
kubectl -n argocd rollout status deployment/argocd-server --timeout=180s
kubectl apply -f k8s/argocd-app.yaml
kubectl -n devsecops-lab get deployments,pods,services
```

Argo CD is set to automated sync, pruning, and self-healing. The Service is `ClusterIP`; external access requires a separately configured ingress or load balancer and may cost extra.

### Configure Grafana Cloud

Create a Grafana Cloud stack and use its Kubernetes monitoring instructions to install and configure Alloy. Store tokens in a Kubernetes Secret or supported secret manager, never in Git. Verify data arrives before relying on dashboards or alerts.

### Tear down

```bash
terraform -chdir=terraform destroy
```

Verify the Azure resource group is removed; separately clean up registry images and paid monitoring features you no longer need.
