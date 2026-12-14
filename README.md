# Surge

Surge is an order-processing pipeline on AWS whose worker fleet scales with the size of the backlog. Order events go to an SNS topic, SNS fans them into an SQS queue, and a Python worker on Amazon EKS consumes the queue. KEDA reads the queue depth and adjusts the number of worker pods between 1 and 10.

It started as a graduate cloud-engineering course lab, and this repository is a from-scratch rebuild with my own scripts, manifests and worker code.

```
producer ──publish──▶ SNS topic ──subscription──▶ SQS queue ◀──long poll── worker pods (EKS)
                                                      │                         ▲
                                                      └── queue depth ──▶ KEDA ─┘ scales 1–10 replicas
```

## How the scaling works

A plain Horizontal Pod Autoscaler only sees CPU and memory, and a worker waiting on a slow downstream call can sit at low CPU while the queue grows. KEDA solves this by exposing the SQS `ApproximateNumberOfMessages` value as an external metric and creating the HPA itself (named `keda-hpa-sqs-worker-scaler`). The trigger targets 5 messages per pod, so desired replicas is `ceil(queue depth / 5)`, capped at 10.

The worker sleeps 2 seconds per message, so a single pod handles about 0.5 messages per second and a burst of 100 messages forces a scale-out. Scale-in is slow by design, because the HPA's default 5-minute stabilization window keeps pods around after the queue empties.

Permissions use IAM Roles for Service Accounts: one role, limited to `ReceiveMessage`, `DeleteMessage`, `GetQueueAttributes` and `GetQueueUrl` on this single queue, is attached to the `sqs-worker` service account. The worker uses it to consume, and KEDA uses the same role to read queue depth.

## Repository layout

| Path | Purpose |
| --- | --- |
| `scripts/` | Numbered scripts that build the whole stack, plus load generation and cleanup |
| `cluster/eksctl.yaml` | EKS cluster with a 2-node `t3.medium` managed node group and an OIDC provider |
| `iam/sqs-worker-policy.json` | Least-privilege policy for the worker role |
| `k8s/` | Namespace, worker Deployment, KEDA `TriggerAuthentication` and `ScaledObject` |
| `worker/` | Python SQS consumer and its Dockerfile |
| `docs/screenshots/` | Evidence from a deployment run |

## Prerequisites

- AWS CLI v2 signed in to an account where you can create EKS, IAM, SNS, SQS and ECR resources
- `eksctl`, `kubectl`, `helm`, Docker with `buildx`, `envsubst` (from gettext) and `python3`
- Region defaults to `us-east-1`; override with `export AWS_REGION=...` before running the scripts

## Deploy

```bash
./scripts/01-messaging.sh   # SNS topic, SQS queue, queue policy, subscription
./scripts/02-cluster.sh     # EKS cluster, about 15-20 minutes
./scripts/03-iam.sh         # namespace, IAM policy, IRSA service account
./scripts/04-keda.sh        # KEDA via Helm
./scripts/05-deploy.sh      # build and push the worker image, apply manifests
```

Resource names come from `scripts/00-env.sh`.

## Run the experiment

In one terminal, watch the autoscaler and pods:

```bash
kubectl get hpa -n orders -w
kubectl get pods -n orders -w
```

In another, send a burst and watch the queue:

```bash
./scripts/06-load.sh 100
aws sqs get-queue-attributes --queue-url "$QUEUE_URL" \
  --attribute-names ApproximateNumberOfMessages --region "$AWS_REGION"
```

What to expect: queue depth climbs, the HPA target rises above 5 per pod, replicas step up toward 10, the queue drains to zero, and replicas fall back to 1 several minutes later. CloudWatch shows the same story under `AWS/SQS` (`ApproximateNumberOfMessagesVisible`, `NumberOfMessagesDeleted`) and `AWS/SNS` (`NumberOfMessagesPublished`).

## Results

Add numbers and screenshots from your own run here.

| Measurement | Value |
| --- | --- |
| Messages published | |
| Peak queue depth | |
| Peak replicas | |
| Time from burst to queue empty | |
| Time from empty queue back to 1 replica | |

## Cost and cleanup

The EKS control plane and two `t3.medium` nodes bill by the hour, roughly a quarter of a dollar per hour at current on-demand prices, so tear everything down when you finish:

```bash
./scripts/99-cleanup.sh
```

Afterwards, confirm in the EKS, EC2 and CloudFormation consoles that nothing is left running.

## License

MIT
