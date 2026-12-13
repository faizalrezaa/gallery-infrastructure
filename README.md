# Film Gallery on AWS

An AWS Cloud Engineer portfolio project that uses a film photography gallery to demonstrate Terraform provisioning, private application networking, and a scanned container release pipeline. The gallery publishes photos by roll or collection and provides a private workspace for uploads and curation.

**Live demo URL** · [gallery.frlabs.my.id](https://gallery.frlabs.my.id) (configured domain, live availability unverified).

**Stack** · AWS in `us-east-1`, Terraform, GitHub Actions, Trivy, Docker, Next.js, Go, and PostgreSQL 16.

[Gallery frontend](https://github.com/faizalrezaa/gallery-frontend) · [Gallery backend](https://github.com/faizalrezaa/gallery-backend)

## Architecture

The diagram shows the resources defined in the working tree and the configured browser traffic path. Public, application, and database subnet tiers each span two Availability Zones.

```mermaid
flowchart TB
    Browser["Browser"]
    AppCI["Frontend and backend GitHub Actions<br/>Check, test, build, and scan"]
    InfraCI["Infrastructure GitHub Actions<br/>Validate and scan bootstrap and foundation"]
    Operator["Operator<br/>Manual Terraform apply and instance refresh"]

    subgraph AWS["AWS · us-east-1"]
        ECR["Amazon ECR"]
        State[("S3 Terraform state · AWS KMS")]
        ACM["AWS Certificate Manager"]
        Media[("Private S3 media")]
        SSM["SSM Parameter Store"]
        Logs["CloudWatch Logs"]

        subgraph VPC["Gallery VPC · two Availability Zones"]
            IGW["Internet gateway"]
            subgraph Public["Public subnets"]
                ALB["Internet-facing Application Load Balancer"]
                NAT["Single NAT gateway"]
            end
            subgraph Private["Private application subnets"]
                FE["Next.js · EC2 Auto Scaling group"]
                BE["Go API · EC2 Auto Scaling group"]
                Endpoint["S3 gateway endpoint"]
            end
            subgraph Isolated["Isolated database subnets"]
                DB[("Single-AZ RDS PostgreSQL")]
            end
        end
    end

    Browser -->|HTTP 80 / HTTPS 443| IGW --> ALB
    ACM -->|TLS certificate| ALB
    ALB -->|Default · HTTP 3000| FE
    ALB -->|"/api and /api/* · HTTP 8080"| BE
    BE -->|TLS · 5432| DB
    BE --> Endpoint --> Media
    FE & BE -->|Outbound HTTPS| NAT --> IGW
    FE & BE -->|Pull selected image tags| ECR
    BE -->|Read runtime secrets| SSM
    FE & BE -->|Container logs| Logs

    AppCI -->|GitHub OIDC · publish main SHA| ECR
    InfraCI -->|GitHub OIDC · foundation plan on main| State
    Operator -->|State and locks| State
    Operator -.->|Provision or update| VPC
```

## Infrastructure and engineering decisions

| Area | Configuration and trade-off |
| --- | --- |
| Networking and HTTPS | A public ALB redirects HTTP to HTTPS and terminates TLS with a DNS-validated ACM certificate. It forwards requests over HTTP to private EC2 targets. An S3 gateway endpoint keeps media traffic off the NAT gateway. One NAT gateway serves both application subnets, reducing fixed cost at the expense of shared egress and possible cross-AZ charges. |
| Compute and availability | Separate Amazon Linux 2023 Auto Scaling groups target 60% average CPU and can place instances across two AZs. Small burstable instances and a range of one to two instances per enabled tier limit cost. The backend starts at zero until database initialization. |
| Data and media | Encrypted, private RDS PostgreSQL 16 uses gp3 storage and seven-day backups. The Single-AZ instance trades standby capacity for lower cost. The API enforces photo visibility and serves approved variants from a private, encrypted S3 bucket with Block Public Access. The AWS deployment uses multipart uploads through Go. |
| Observability | ALB target groups feed EC2 Auto Scaling health checks. Docker sends frontend and backend logs to separate CloudWatch log groups with seven-day retention. The Go API exposes `/api/health` for liveness and `/api/ready` for database readiness. |

## Security

- **Scoped IAM and GitHub OIDC.** Repository and branch restrictions govern short-lived AWS access. Application CI roles publish to their own ECR repositories. The infrastructure CI role is scoped to planning, including remote state reads and lockfile writes. EC2 roles pull their own images and write to their own log groups. The backend role also accesses media objects and its two runtime parameters.
- **Private hosts.** Application instances have no public IPs or inbound SSH rules. Security groups limit app ingress to the ALB and database ingress to the backend and optional admin host. Launch templates require IMDSv2 and use encrypted EBS volumes. SSM Session Manager provides shell access, including to a temporary private database administration instance.
- **Secrets and state.** SSM Parameter Store holds the database passwords and JWT key as `SecureString` parameters. Backend startup reads the application database password and JWT key and writes a restricted runtime environment file. PostgreSQL connections verify the RDS hostname and CA. Foundation and application state use a private, versioned, KMS-encrypted S3 bucket with native lockfiles. Bootstrap starts with local state.
- **Container hardening.** Both Dockerfiles pin base image digests and use non-root distroless runtimes. EC2 starts containers with read-only root filesystems, writable temporary space, all Linux capabilities dropped, and privilege escalation disabled.

## CI and manual deployment

1. **Application CI** runs on pull requests to `main` and pushes to `main`. The frontend runs TypeScript checks and tests. The backend runs `go vet` and `go test`. Each builds its Docker image and uses Trivy to block high and critical findings. Passing push workflows publish commit-SHA tags to ECR through OIDC and skip tags already present. ECR uses immutable tags and scan-on-push.
2. **Infrastructure CI** checks Terraform formatting, initialization, validation, and Trivy misconfigurations for `bootstrap/` and `foundation/`. A push to `main` also runs a credentialed `foundation/` plan and reports its result without publishing the raw plan.
3. **Manual deployment** uses Terraform for provisioning and image selection. Each EC2 host pulls its selected ECR tag at launch. For an update, apply the new image tags, manually refresh the affected Auto Scaling groups, then check target health and the gallery.

## Deployment status and evidence

- **Implemented in source** · The resources and workflows above are defined in the inspected files. The `application/` stack is local work in progress and is outside the current infrastructure CI matrix.
- **Open deployment checks** · The backend ALB target group probes `/health`, while Go registers `/api/health`. The frontend launch script omits `API_URL`, so Next.js server-side requests fall back to container loopback. The default security groups permit backend ingress from the ALB. Server rendering needs a reachable API origin through a permitted path.
- **Verified deployment evidence** · Pending capture. The public URL, AWS resource health, workflow runs, and end-to-end behavior remain unverified for this showcase.
- **Deferred** · CloudFront and automated continuous deployment.

| Evidence placeholder | Status |
| --- | --- |
| Live application screenshot | Pending capture |
| End-to-end demo GIF or video | Pending capture |
| CI runs, healthy targets and Auto Scaling groups, Terraform apply, and CloudWatch logs | Pending capture |

Use the [evidence checklist](docs/evidence/README.md) for capture and redaction.

## Quick start

Prerequisites are Terraform 1.11+, authorized AWS access in `us-east-1`, GitHub Actions access, and control of the demo domain's DNS.

1. Apply `bootstrap/` to create the state bucket and KMS key. For a different account or fork, adapt the account-specific backend and IAM references and the GitHub OIDC trust settings before initializing the other stacks.
2. Apply `foundation/`, configure each repository's `AWS_ROLE_ARN` Actions variable with its assigned role, and publish the frontend and backend images from `main`.
3. Apply `application/` with those image tags, the domain and origin, and private inputs for the database passwords and JWT key. Add the ACM validation record in DNS while validation is pending, then point the application hostname at the ALB. Keep the backend disabled until PostgreSQL is initialized. Use the optional admin host over Session Manager to create the application database role and give it the rights needed to run migrations.
4. Address the open deployment checks above before bringing the backend into service. Enable the backend and remove the temporary admin host. Once the backend starts and applies migrations, run its `bootstrap-admin` command in a private session and verify the gallery.

**Cost and cleanup.** NAT, ALB, EC2, RDS, and storage incur charges. When retiring the environment, remove the application stack before the foundation. Plan for RDS deletion protection and its final snapshot, nonempty S3 buckets and ECR repositories, and retained snapshots or objects. Keep the protected state bucket and KMS key until dependent stacks are removed and their state is no longer needed.

## Provenance and license

Separated from [Film Gallery](https://github.com/NeoRecasata/film-gallery) at commit `d7b59e84b874d1e7c9305056662ee3948212bbfb`. Git history retains upstream attribution. The source README declares MIT. See [LICENSE](LICENSE) for the outstanding license notice verification.
