# Brain Tasks – AWS DevOps Project

A containerized React application deployed on Amazon EKS using Docker, Amazon ECR, AWS CodePipeline, AWS CodeBuild, Kubernetes, and Amazon CloudWatch.

This project demonstrates an end-to-end AWS DevOps workflow, including containerization, automated build and deployment, Kubernetes orchestration, monitoring, and alert notifications.

---

## 1. Project Overview

The Brain Tasks application is packaged as a Docker image using Nginx Alpine and deployed to an Amazon EKS cluster.

The CI/CD pipeline integrates GitHub with AWS CodePipeline and CodeBuild. A GitHub webhook triggers the pipeline when changes are pushed to the configured `main` branch.

### Key Features

- React production build served through Nginx.
- Docker image creation and publishing to Amazon ECR.
- GitHub-integrated AWS CodePipeline.
- AWS CodeBuild for Docker image building and publishing.
- Amazon EKS for Kubernetes workload orchestration.
- Kubernetes Deployment with two replicas.
- Internet-facing AWS Network Load Balancer.
- CloudWatch Container Insights and centralized container logs.
- CloudWatch dashboard and CPU utilization alarm.
- SNS email notification configuration.

## 2. Technology Stack

| Category | Technology |
|---|---|
| Frontend | React |
| Web server | Nginx Alpine |
| Containerization | Docker |
| Container registry | Amazon ECR |
| CI/CD | AWS CodePipeline |
| Build service | AWS CodeBuild |
| Container orchestration | Amazon EKS |
| Container management | Kubernetes |
| Load balancing | AWS Network Load Balancer |
| Monitoring | Amazon CloudWatch |
| Notifications | Amazon SNS |
| Source control | GitHub |
| Cloud provider | Amazon Web Services |

## 3. AWS Environment

| Configuration | Value |
|---|---|
| AWS Account | 829786863239 |
| AWS region | ap-south-2 |
| EKS cluster | trend-eks |
| Kubernetes version | 1.36 |
| EKS cluster status | ACTIVE |
| EKS VPC | vpc-0d538b03dc0429906 |
| Kubernetes namespace | brain-tasks |
| ECR repository | brain-tasks-app |
| CodePipeline | BrainTasks-Pipeline |
| CodeBuild project | BrainTasks-Pipeline-Build |
| CodeBuild IAM role | BrainTasksCodeBuildRole |
| Application replicas | 2 |

**Important:** The EKS cluster is shared with another project. Brain Tasks runs in its own `brain-tasks` namespace and does not own the entire cluster.

## 4. Architecture

```mermaid
flowchart TD
    A["Developer"] --> B["GitHub Repository"]
    B --> C["GitHub Webhook"]
    C --> D["AWS CodePipeline"]
    D --> E["Source Stage"]
    E --> F["Build Stage - Commands"]
    F --> G["Test Stage - CodeBuild"]
    G --> H["Docker Build"]
    H --> I["Amazon ECR"]
    G --> J["Pipeline Artifacts"]
    J --> K["Kubernetes Manifests"]
    I --> L["EKS Deployment"]
    K --> L
    L --> M["Amazon EKS"]
    M --> N["brain-tasks Namespace"]
    N --> O["Kubernetes Deployment"]
    O --> P["Two Application Pods"]
    P --> Q["Kubernetes Service"]
    Q --> R["AWS Network Load Balancer"]
    R --> S["Users"]
    M --> T["CloudWatch Container Insights"]
    T --> U["CloudWatch Logs and Metrics"]
    U --> V["CloudWatch Dashboard and Alarm"]
    V --> W["Amazon SNS Email Notifications"]
```

## 5. Application Containerization

The application is served using Nginx Alpine.

### Dockerfile

```dockerfile
FROM nginx:alpine

RUN rm /etc/nginx/conf.d/default.conf

COPY nginx.conf /etc/nginx/conf.d/default.conf

COPY dist/ /usr/share/nginx/html/

EXPOSE 3000

CMD ["nginx", "-g", "daemon off;"]
```

### Nginx Configuration

The custom Nginx configuration listens on port `3000` and supports React single-page application routing.

```nginx
server {
    listen 3000;
    server_name _;

    root /usr/share/nginx/html;
    index index.html;

    location / {
        try_files $uri $uri/ /index.html;
    }

    location /assets/ {
        expires 1y;
        add_header Cache-Control "public, immutable";
    }
}
```

### Build and Run Locally

```bash
docker build -t brain-tasks-app .

docker run -d \
  --name brain-tasks \
  -p 3000:3000 \
  brain-tasks-app
```

Verify:

```bash
curl http://localhost:3000
```

## 6. Amazon ECR

The application image is stored in Amazon Elastic Container Registry.

**ECR repository:**

```text
829786863239.dkr.ecr.ap-south-2.amazonaws.com/brain-tasks-app
```

Images are tagged using the short Git commit ID and CodeBuild build number.

Example tag format:

```text
<commit-id>-<build-number>
```

This provides traceability between source changes and deployed container images.

## 7. CI/CD Pipeline

The pipeline is named `BrainTasks-Pipeline`.

### Pipeline Stages

| Stage | AWS provider | Responsibility |
|---|---|---|
| Source | GitHub | Retrieves source from the configured repository |
| Build | Commands | Executes the configured `ls` command |
| Test | CodeBuild | Builds and pushes the Docker image to ECR |
| Deploy | EKS | Deploys Kubernetes manifests to the EKS cluster |

### Source Configuration

| Setting | Value |
|---|---|
| Repository owner | gansan132 |
| Repository | Brain-Tasks-App |
| Branch | main |
| Webhook authentication | GitHub HMAC |
| Source polling | Disabled |

A GitHub webhook is configured to trigger the pipeline for the selected branch.

### CodeBuild Configuration

| Setting | Value |
|---|---|
| Project | BrainTasks-Pipeline-Build |
| Environment | aws/codebuild/standard:8.0 |
| Compute | BUILD_GENERAL1_SMALL |
| Privileged mode | Enabled |
| Buildspec | buildspec.yml |
| Artifacts | CodePipeline |

Privileged mode is enabled to support Docker image builds.

### Build Process

The `buildspec.yml` performs these operations:

1. Checks the required Dockerfile, Nginx configuration, and React build output.
2. Retrieves the AWS account ID.
3. Generates a unique image tag using the Git commit and CodeBuild build number.
4. Authenticates with Amazon ECR.
5. Builds the Docker image.
6. Pushes the Docker image to ECR.
7. Produces an `image.env` file and Kubernetes manifest artifacts.

### Deployment

The Deploy stage uses the AWS CodePipeline EKS deployment action.

Configured cluster:

```text
trend-eks
```

Configured namespace:

```text
brain-tasks
```

Configured manifests:

```text
k8s/deployment.yaml
k8s/service.yaml
```

## 8. Kubernetes Deployment

Brain Tasks runs in a dedicated Kubernetes namespace.

### Namespace

```yaml
apiVersion: v1
kind: Namespace
metadata:
  name: brain-tasks
  labels:
    app: brain-tasks
    environment: production
```

### Deployment Configuration

| Setting | Value |
|---|---|
| Deployment | brain-tasks-deployment |
| Namespace | brain-tasks |
| Replicas | 2 |
| Container port | 3000 |
| CPU request | 100m |
| CPU limit | 500m |
| Memory request | 128Mi |
| Memory limit | 512Mi |
| Strategy | RollingUpdate |
| Max unavailable | 0 |

Readiness and liveness probes use HTTP requests to `/` on port `3000`.

### Kubernetes Service

The service is configured as `LoadBalancer`.

- Service port: `80`
- Container target port: `3000`
- Load balancer: internet-facing AWS Network Load Balancer
- Target type: IP
- Health check path: `/`

## 9. Monitoring and Logging

Amazon CloudWatch Container Insights is configured for the EKS cluster.

### Monitoring Components

- CloudWatch Observability EKS add-on.
- EKS Pod Identity Agent.
- CloudWatch agent.
- Fluent Bit log collection.
- Container Insights metrics.
- CloudWatch dashboard.
- CloudWatch CPU utilization alarm.
- SNS email notification subscription.

### CloudWatch Log Groups

The following log groups are configured:

```text
/aws/containerinsights/trend-eks/application
/aws/containerinsights/trend-eks/dataplane
/aws/containerinsights/trend-eks/host
/aws/containerinsights/trend-eks/performance
```

These log groups collect information from the shared EKS cluster, including Brain Tasks and other workloads. They are not exclusive to Brain Tasks.

### Dashboard

Dashboard name:

```text
BrainTasks-Monitoring
```

Dashboard console:

https://ap-south-2.console.aws.amazon.com/cloudwatch/home?region=ap-south-2#dashboards:name=BrainTasks-Monitoring

The dashboard includes EKS node CPU utilization.

### CPU Alarm

| Setting | Value |
|---|---|
| Alarm | BrainTasks-EKS-Node-CPU-High |
| Metric | node_cpu_utilization |
| Namespace | ContainerInsights |
| Cluster | trend-eks |
| Statistic | Average |
| Evaluation period | 5 minutes |
| Threshold | Greater than 80% |
| Missing data | Not breaching |

The alarm was verified in the `OK` state.

### SNS Notifications

SNS topic:

```text
BrainTasks-CloudWatch-Alerts
```

The email subscription is confirmed and configured as an alarm action. An actual alarm-triggered email delivery test has not been performed.

## 10. Useful Verification Commands

### Check Kubernetes workloads

```bash
kubectl get namespaces
kubectl get deployments -n brain-tasks
kubectl get pods -n brain-tasks -o wide
kubectl get services -n brain-tasks
```

### Check deployment rollout

```bash
kubectl rollout status deployment/brain-tasks-deployment \
  -n brain-tasks
```

### View application logs

```bash
kubectl logs -n brain-tasks \
  deployment/brain-tasks-deployment \
  --all-pods=true \
  --tail=50
```

### Check the application service

```bash
kubectl get service brain-tasks-service \
  -n brain-tasks
```

### Check CodePipeline

```bash
aws codepipeline get-pipeline-state \
  --name BrainTasks-Pipeline \
  --region ap-south-2
```

### Check CodeBuild project

```bash
aws codebuild batch-get-projects \
  --names BrainTasks-Pipeline-Build \
  --region ap-south-2
```

### Check EKS cluster

```bash
aws eks describe-cluster \
  --name trend-eks \
  --region ap-south-2
```

## 11. Troubleshooting

### Pod is not starting

```bash
kubectl describe pods -n brain-tasks

kubectl get events -n brain-tasks \
  --sort-by=.metadata.creationTimestamp
```

Check image availability, container configuration, resource limits, and pod events.

### Application is not accessible

```bash
kubectl get pods -n brain-tasks
kubectl get service -n brain-tasks

kubectl logs -n brain-tasks \
  deployment/brain-tasks-deployment
```

Check pod readiness, service endpoints, load balancer provisioning, and health checks.

### Pipeline failure

```bash
aws codepipeline get-pipeline-state \
  --name BrainTasks-Pipeline \
  --region ap-south-2
```

Inspect the failed stage and review the associated CodeBuild logs or EKS deployment action details.

### EKS access issues

```bash
aws eks update-kubeconfig \
  --region ap-south-2 \
  --name trend-eks

kubectl get nodes
```

Check the IAM identity, EKS access entry, Kubernetes permissions, and namespace RoleBindings.

## 12. Security Considerations

- Use IAM roles instead of hardcoded AWS credentials.
- Apply least-privilege IAM permissions.
- Keep GitHub webhook secrets and trigger URLs private.
- Do not commit AWS access keys, passwords, or other secrets.
- Use Kubernetes namespaces to separate application workloads.
- Configure container resource requests and limits.
- Review CloudWatch log retention and access permissions.

## 13. Cost Considerations

This project uses AWS resources that can incur ongoing charges.

Review costs for:

- Amazon EKS cluster.
- EC2 worker nodes.
- Network Load Balancer.
- Amazon ECR image storage.
- CodePipeline and CodeBuild usage.
- CloudWatch metrics and log ingestion/storage.
- SNS notifications.
- Any NAT Gateway and related data transfer.

The EKS cluster is shared with another project. Do not delete the cluster or shared networking resources when cleaning up Brain Tasks.

## 14. Project Directory Structure

```text
Brain-Tasks-App/
├── Dockerfile
├── README.md
├── nginx.conf
├── buildspec.yml
├── .dockerignore
├── .gitignore
├── dist/
├── k8s/
│   ├── namespace.yaml
│   ├── deployment.yaml
│   └── service.yaml
├── brain-tasks-codepipeline-policy.json
├── brain-tasks-codepipeline-trust.json
├── brain-tasks-dashboard.json
├── brain-tasks-deployer-binding.yaml
├── brain-tasks-deployer-role.yaml
├── brain-tasks-s3-artifacts-policy.json
├── codebuild-permissions.json
└── codebuild-trust-policy.json
```

## 15. Cleanup Considerations

Brain Tasks is deployed into a shared EKS cluster. Clean up only resources dedicated to this application.

Before deleting anything, review dependencies and confirm that the resource is not shared.

For example, deleting the Brain Tasks namespace removes its Kubernetes resources:

```bash
kubectl delete namespace brain-tasks
```

**Warning:** This command is destructive. It removes all resources inside the namespace and should only be used when you intentionally want to remove the application.

Do not delete the shared EKS cluster, worker node group, VPC, shared NAT Gateway, or resources belonging to the Trend application as part of Brain Tasks cleanup.

---

## Author

AWS DevOps portfolio project demonstrating containerization, CI/CD automation, Kubernetes deployment, and cloud monitoring.
