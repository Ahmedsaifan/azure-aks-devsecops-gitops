<p align="center">
  <img src="docs/architecture-banner.svg" alt="GitHub Actions security pipeline to Docker Hub, Azure AKS with Argo CD, and Grafana Cloud observability" width="100%">
</p>

# Azure AKS DevSecOps & GitOps

## 1. Project overview

A small Python API and end-to-end delivery workflow for Azure Kubernetes Service (AKS). The repository includes application code and tests, a container build, GitHub Actions CI, Kubernetes and Argo CD manifests, Terraform starter configuration, and Grafana Kubernetes Monitoring values. No Azure resources or third-party integrations are created automatically; configure your accounts and review all cloud changes before deployment.

## 2. Architecture & data flow

1. A pull request or push runs unit tests and Trivy configuration/secret scanning in GitHub Actions; HIGH/CRITICAL findings fail the scan.
2. SonarQube Cloud (formerly SonarCloud) analyzes the code and coverage. CI waits for its configured Quality Gate and fails if required Sonar settings are missing or the gate does not pass.
3. GitHub Actions builds the container image. Trivy scans the image and fails on fixable HIGH or CRITICAL vulnerabilities; unfixed vulnerabilities are ignored.
4. On pushes to `main`, configured Docker Hub credentials allow CI to publish the tested image with an immutable commit-SHA tag and update the Kubernetes deployment manifest.
5. Argo CD watches the manifests and synchronizes the desired image version to AKS using a rolling update.
6. Grafana Kubernetes Monitoring deploys Alloy collectors for cluster metrics, events, and pod logs. They send telemetry to Grafana Cloud using credentials stored in a Kubernetes Secret, not in Git.

The banner illustrates the target architecture. Cloud resources and external services require your own account configuration and deployment.

## 3. Tech stack

| Area | Technology |
| --- | --- |
| Cloud and orchestration | Microsoft Azure, Azure Kubernetes Service |
| API and metrics | Python 3.12, Flask, Prometheus client, Gunicorn |
| CI | GitHub Actions |
| Code quality | SonarQube Cloud / SonarCloud Quality Gate |
| Vulnerability and configuration scanning | Trivy |
| Image registry | Docker Hub |
| GitOps | Argo CD |
| Observability | Grafana Kubernetes Monitoring, Alloy, Grafana Cloud |
| Infrastructure as code | Terraform, AzureRM provider |
| Tests | pytest, pytest-cov |

## 4. Recommended GitHub repository structure

```text
azure-aks-devsecops-gitops/
├── .github/workflows/ci-devsecops.yml # Tests, Sonar gate, Trivy scans, image publish, GitOps update
├── app/
│   ├── app.py                         # Flask API: /health and /metrics
│   ├── test_app.py                    # API tests
│   ├── requirements.txt               # Runtime dependencies
│   ├── requirements-dev.txt           # Test dependencies
│   ├── Dockerfile                     # Multi-stage non-root container
│   └── .dockerignore                  # Excludes local and non-runtime files from build context
├── docs/architecture-banner.svg       # README architecture banner
├── k8s/
│   ├── deployment.yaml                # Deployment and ClusterIP Service
│   ├── argocd-app.yaml                # Argo CD Application
│   └── grafana-cloud-values.yaml      # Grafana Kubernetes Monitoring / Alloy configuration
├── terraform/
│   ├── main.tf                        # Azure resource group and AKS cluster
│   ├── terraform.tfvars.example       # Example lab settings
│   └── .gitignore                     # Ignore local state and variables
├── .gitignore
├── sonar-project.properties           # SonarQube Cloud analysis settings
├── README.md                          # Rendered README with banner
└── README.txt                         # Plain-text companion
```

## 5. Setup and execution

### Prerequisites

Python 3.12, Docker, Azure CLI, Terraform 1.6+, kubectl, Helm 3, and Git. Azure, Docker Hub, SonarQube Cloud, and Grafana Cloud accounts are needed only for their integrations.

### Run locally

```bash
python -m venv .venv
source .venv/bin/activate
python -m pip install -r app/requirements-dev.txt
PYTHONPATH=app pytest app/ --cov=app --cov-report=term-missing
python app/app.py
```

The API listens on port `8080`; check `http://localhost:8080/health` and `http://localhost:8080/metrics`.

```bash
docker build -t devsecops-api:local -f app/Dockerfile app
docker run --rm -p 8080:8080 devsecops-api:local
```

### Configure GitHub Actions

In **Settings → Secrets and variables → Actions**, add secrets `SONAR_TOKEN`, `DOCKERHUB_USERNAME`, and `DOCKERHUB_TOKEN`; add variables `SONAR_PROJECT_KEY` and `SONAR_ORGANIZATION`. Configure the SonarQube Cloud Quality Gate in that service. The workflow fails with an explicit error if Sonar settings are missing. Docker Hub credentials are required for pushes to `main`; create the `azure-aks-devsecops-gitops` image repository under your Docker Hub account.

Allow the workflow to write repository contents under **Settings → Actions → General → Workflow permissions** so the manifest update can be committed. Branch protection may prevent direct bot pushes and must be configured accordingly. Pull requests from forks do not receive repository secrets, so the required Sonar gate cannot pass for those runs without an approved secure alternative.

### Provision AKS

> **Cost warning:** AKS, virtual machines, networking, load balancers, and monitoring can incur charges. Check current Azure pricing, subscription quota, and regional SKU availability; set a budget alert; review the Terraform plan; and destroy the cluster when finished.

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

### Configure Grafana Cloud monitoring

1. In Grafana Cloud, create an access policy/token with write permissions for Prometheus metrics and Loki logs. Obtain the metrics and logs URLs and instance/user IDs for your stack.
2. Before installing the chart, create the `monitoring` namespace and a `grafana-cloud-credentials` Secret there. It must contain the keys `metricsUser`, `metricsToken`, `logsUser`, and `logsToken`. Supply values from a secure local secret manager/terminal; do not put real values in Git or shell history.
3. Replace the example metrics and logs URLs in `k8s/grafana-cloud-values.yaml` with the endpoints shown for your Grafana Cloud stack. Set the cluster label if desired.
4. Install the pinned Grafana Kubernetes Monitoring chart:

```bash
helm repo add grafana https://grafana.github.io/helm-charts
helm repo update
helm upgrade --install k8s-monitoring grafana/k8s-monitoring \
  --namespace monitoring --create-namespace --version 4.6.3 \
  --values k8s/grafana-cloud-values.yaml
```

The values enable Alloy collectors for cluster metrics, cluster events, and pod logs, plus kube-state-metrics and node-exporter. Verify telemetry in Grafana Cloud before relying on dashboards or alerts. Chart values and endpoint formats can evolve; check the current chart documentation before upgrading the pinned version.

### Tear down

```bash
helm uninstall k8s-monitoring --namespace monitoring
terraform -chdir=terraform destroy
```

Verify the Azure resource group is removed; separately clean up registry images, the monitoring namespace/Secret, and paid Grafana Cloud features you no longer need.

---

## 👨‍💻 Author & Maintainer

<table>
  <tr>
    <td align="center" width="140">
      <a href="https://github.com/Ahmedsaifan">
        <img src="https://github.com/Ahmedsaifan.png" width="100px;" alt="Ahmed Saifan"/><br />
        <sub><b>Ahmed Saifan</b></sub>
      </a>
    </td>
    <td>
      <strong>Cloud &amp; DevOps Infrastructure Engineer</strong><br />
      <sub>Specializing in Kubernetes (AKS/EKS), Terraform IaC, GitOps (Argo CD), DevSecOps CI/CD pipelines, and Cloud Observability.</sub>
      <br /><br />
      <a href="https://github.com/Ahmedsaifan">
        <img src="https://img.shields.io/badge/GitHub-@Ahmedsaifan-181717?style=flat-square&logo=github" alt="GitHub" />
      </a>
      <a href="https://github.com/Ahmedsaifan/azure-aks-devsecops-gitops">
        <img src="https://img.shields.io/badge/Project-Azure_AKS_DevSecOps-0078D4?style=flat-square&logo=microsoftazure" alt="Project" />
      </a>
    </td>
  </tr>
</table>
