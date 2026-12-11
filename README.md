<p align="center">
  <img src="docs/architecture-banner.svg" alt="Architecture diagram: GitHub Actions security pipeline and Docker Hub artifact flow into Azure AKS with Argo CD and Grafana Cloud observability" width="100%">
</p>

# Azure AKS DevSecOps & GitOps Portfolio Lab

A hands-on portfolio project for building a secure delivery workflow for a small containerized service on **Azure Kubernetes Service (AKS)**. The planned pipeline uses GitHub Actions for CI, SonarCloud for code-quality analysis, Trivy for container scanning, Docker Hub for image storage, Argo CD for GitOps delivery, and Grafana Cloud for cluster observability.

> **Project status:** Lab in progress. This repository is a project blueprint and learning workspace; Azure infrastructure, CI security gates, deployment, and dashboards are not yet represented as completed work. Add evidence and update this status as each stage is implemented and tested.

## Architecture

1. A code push starts GitHub Actions to run tests and build a container image.
2. SonarCloud analyzes code quality; Trivy scans the built image. The intended policy is to stop the pipeline when configured quality or vulnerability thresholds fail.
3. A passing image is tagged with the commit SHA and published to Docker Hub.
4. A GitOps manifest change updates the desired image version. Argo CD reconciles that state to workloads running on AKS.
5. Grafana Alloy sends cluster metrics and application logs to Grafana Cloud over HTTPS.

The diagram shows the **target design**, not a live or deployed environment.

## Planned technology

| Area | Technology |
| --- | --- |
| Cloud and Kubernetes | Microsoft Azure, AKS |
| CI | GitHub Actions |
| Code quality | SonarCloud (SonarQube Cloud) |
| Container scanning | Trivy |
| Image registry | Docker Hub |
| GitOps delivery | Argo CD |
| Observability | Grafana Alloy and Grafana Cloud |
| Infrastructure as code | Terraform (planned) |

## Lab milestones

- [ ] Build a small HTTP service with health and metrics endpoints, plus unit tests.
- [ ] Add a container build and CI test workflow.
- [ ] Configure code-quality analysis and a documented quality gate.
- [ ] Scan the image with Trivy and define the vulnerability-failure policy.
- [ ] Publish immutable commit-SHA image tags to Docker Hub.
- [ ] Provision a small AKS lab environment and deploy with Argo CD.
- [ ] Configure Grafana Cloud collection and capture dashboard evidence.
- [ ] Record validation results, costs, and teardown steps here.

## Azure lab safety and cost

AKS, networking, load balancers, registries, and monitoring may incur charges. Before provisioning, check current Azure pricing, regional SKU availability, and subscription quotas; set a budget alert; use the smallest suitable lab configuration; and delete the resource group when finished. Do not commit credentials, kubeconfig files, tokens, or subscription secrets. Use GitHub Actions secrets for CI credentials and Azure's recommended federated identity approach rather than long-lived cloud credentials where available.

No cloud resources are created by this repository. Review every Terraform plan and Azure command before applying it to your subscription.

## Repository contents

```text
.
├── docs/
│   └── architecture-banner.svg
└── README.md
```

As the lab grows, add the service, tests, container definition, GitHub Actions workflows, Kubernetes manifests, and Terraform configuration in separate, reviewable commits.

## Resume wording

**While building:** “Developing a hands-on Azure AKS portfolio lab for a DevSecOps and GitOps delivery workflow using GitHub Actions, SonarCloud, Trivy, Argo CD, and Grafana Cloud.”

After completing and validating the relevant stages, replace this with an evidence-based bullet that states what you personally implemented and measured. Do not describe planned components as deployed or claim security gates, zero-downtime releases, or coverage levels until you have verified them.
