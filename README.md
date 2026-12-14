# Film Gallery on AWS

## Project overview

This project uses Terraform to deploy a film photography gallery in `us-east-1`. A public load balancer routes requests to private Next.js and Go containers. Separate EC2 Auto Scaling groups let the gallery and its API scale independently while PostgreSQL and S3 keep data outside replaceable instances.

**Deployment status** — The environment was torn down to limit costs. During validation, the backend scaled from **one to two instances and back to one** under a controlled CPU stress test.

## Architecture diagram

![AWS architecture showing HTTPS routing, six subnets across two Availability Zones, private EC2 groups, PostgreSQL, S3 and GitHub Actions integration](docs/images/architecture.png)

Generated with [TerraVision](https://github.com/patrickchugh/terravision) from a graph of the Terraform resources, with the layout adjusted for readability. AZ 1 and AZ 2 represent the first two available zones. Each group can use either zone.

## AWS infrastructure and networking

| Traffic path | Design decision |
| --- | --- |
| Browser → Application Load Balancer | The ALB redirects HTTP to HTTPS and terminates TLS with an ACM certificate. Path routing keeps both services on one origin. |
| ALB → private EC2 | The default route serves Next.js on HTTP port 3000. `/api` and `/api/*` reach Go on HTTP port 8080. Security groups accept these connections only from the ALB. |
| API → data | The API verifies the RDS certificate and hostname on port 5432. Isolated database subnets have no internet route. Encrypted, Single-AZ PostgreSQL 16 keeps seven days of backups but has no standby. |
| Private subnets → AWS services | An S3 gateway endpoint keeps media transfers off the NAT gateway. The API handles uploads to a private, encrypted bucket. Both application subnets share one NAT gateway for other outbound HTTPS traffic, reducing fixed costs at the expense of a shared failure point and possible cross-zone charges. |

## Infrastructure as Code and Terraform state management

[Bootstrap](bootstrap/) uses local state to create a private, versioned S3 bucket and a rotating KMS key. Both have Terraform destruction protection. [Foundation](foundation/) manages GitHub trust, CI roles and ECR. [Application](application/) owns the network and gallery runtime.

Foundation and application use separate S3 state keys with KMS encryption and native S3 lockfiles. This lets an operator rebuild the gallery without replacing the image repositories or CI roles.

## CI pipeline and GitHub OIDC authentication

- [Infrastructure CI](.github/workflows/ci.yml) runs manually via `workflow_dispatch` because the AWS foundation was intentionally removed. It checks formatting, initializes without a backend, validates Terraform and runs Trivy on **bootstrap and foundation**. Application is outside this matrix. Only runs on `main` proceed to the foundation plan after validation. The workflow reports the result without publishing the plan.
- Frontend CI checks TypeScript and runs tests. Backend CI runs `go vet` and `go test`. Both build Docker images and block high or critical Trivy findings. Successful pushes to `main` publish immutable commit-SHA tags to ECR, which also scans on push.
- GitHub OIDC supplies short-lived AWS credentials. Trust policies check the audience, repository identity and branch. Each application role publishes only to its own repository. The infrastructure role can read state and manage locks. **Deployment is manual.**

**Run infrastructure CI after redeployment**

1. Restore the bootstrap state backend and redeploy foundation. Set this repository’s Actions variable `AWS_ROLE_ARN` to the new `infrastructure_plan_role_arn` output.
2. Once the manual workflow is on the default branch, open **Actions → Infrastructure CI → Run workflow**. Select `main` and click **Run workflow**.
3. Check both **Validate Terraform** jobs, then **Terraform Plan**. Other branches run validation only.

## Security and IAM

Instances have no public IPs or inbound SSH rules. Session Manager provides administrative access. Launch templates require IMDSv2 and encrypt root volumes. Containers run with read-only root filesystems and all Linux capabilities dropped.

Each EC2 role pulls its own image and writes to its own CloudWatch log group with seven-day retention. The backend also accesses media objects and reads only the application database password and JWT key from Parameter Store. Terraform uses ephemeral inputs and write-only arguments for secrets. The database master password stays outside the API runtime.

<a id="deployment-status-and-evidence"></a>

## Auto Scaling and validation

Both groups target **60% average CPU** and allow one to two instances per enabled tier. The backend starts at zero for database setup. ELB health checks use `/` and `/api/ready`. Because readiness depends on PostgreSQL, a database outage can trigger backend replacements.

The CPU stress test verified the backend target tracking policy. It did not measure application throughput, latency or concurrent user capacity.

| CPU utilization | Scaling activity |
| --- | --- |
| [![Backend CPU spikes near 100% and returns to baseline](docs/images/asg-in-out.png)](docs/images/asg-in-out.png) | [![Backend scaling activity with successful launch and termination events](docs/images/asg-activity.png)](docs/images/asg-activity.png) |
| CPU rose to nearly 100% and fell after the stress ended. | The top two events show target tracking raising capacity from 1 to 2, then lowering it to 1. Earlier health replacements are separate events. |

## Application preview

![Dark gallery page with a cat photograph and navigation for Rolls, Browse, Collections and About](docs/images/web-preview.png)

The public gallery during the deployment, with a featured photograph and links to rolls and collections.

## Deployment instructions

<details>
<summary>Manual deployment — bootstrap → foundation → application</summary>

Use Terraform 1.11+, authorized AWS credentials for `us-east-1`, DNS control, GitHub Actions access to all three repositories and Session Manager access. Start in the repository root. Review each plan before approving changes. Keep state, plans and private inputs out of Git.

### 1. Bootstrap the state backend

```sh
terraform -chdir=bootstrap init
terraform -chdir=bootstrap apply
```

Securely back up local state. Use `state_bucket_name` and `terraform_state_kms_key_arn` to match both downstream `backend.tf` files and the state permissions in `foundation/iam_infrastructure.tf` to your account. Check the GitHub owner, repository IDs and branch against the OIDC subjects, including the hardcoded infrastructure repository ID.

### 2. Create CI roles and publish images

```sh
terraform -chdir=foundation init
terraform -chdir=foundation apply
```

Set the GitHub Actions variable `AWS_ROLE_ARN` in each application repository from its entry in `ci_role_arns`. Use `infrastructure_plan_role_arn` in this repository. Run both application workflows by pushing to `main` and confirm both SHA tags exist in ECR.

### 3. Deploy the application with the backend disabled

Supply these Terraform inputs privately and keep them available for subsequent runs.

- Set `frontend_image_tag` and `backend_image_tag` to the published SHAs. Match `domain_name` and `frontend_origin` to the hostname and HTTPS origin. For another domain, also update the fixed `API_URL` in the [frontend launch script](application/scripts/frontend.sh.tftpl).
- Provide distinct `db_password` and `db_app_password` values. Generate a stable `jwt_secret` privately with `openssl rand -hex 32`.
- Set `enable_db_admin = true`, `enable_backend = false` and leave `enable_nat_gateway` enabled for instance startup.

```sh
terraform -chdir=application init
terraform -chdir=application apply
```

While Terraform waits for certificate validation, publish the DNS validation CNAME shown in ACM. Point the gallery hostname at the `alb_dns_name` output.

### 4. Initialize PostgreSQL and create the first administrator

Connect to the temporary admin instance through Session Manager. Install a PostgreSQL client and obtain the trusted RDS CA bundle. Use `psql` with `sslmode=verify-full` and the bundle as `sslrootcert` to connect to `rds_endpoint` on port 5432 as `gallery_admin` in database `gallery`. Use the master password supplied at deployment.

On a fresh database, install the extension required by the first migration and grant the application role permission to create schema objects. At the password prompt enter the same value supplied for `db_app_password`.

```sql
CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA public;
CREATE ROLE gallery_app LOGIN;
\password gallery_app
GRANT CONNECT ON DATABASE gallery TO gallery_app;
GRANT USAGE, CREATE ON SCHEMA public TO gallery_app;
```

Set `enable_db_admin = false` and `enable_backend = true`, then repeat `terraform -chdir=application apply`. The [backend launch script](application/scripts/backend.sh.tftpl) starts the container and the server runs migrations. Confirm both target groups are healthy.

In an interactive Session Manager shell on a backend instance, set `ADMIN_EMAIL` to the intended address and run once while the users table is empty.

```sh
sudo docker exec -it gallery-backend /app/server bootstrap-admin --email="${ADMIN_EMAIL}"
```

Enter the administrator password at the prompt (at least 15 characters, at most 72 bytes). Verify sign-in and gallery access. For later releases, apply the new image tags and manually refresh the affected Auto Scaling groups so existing hosts pick up the new launch templates.

</details>

## Infrastructure teardown and cost considerations

Retire stacks in reverse order, **application → foundation → bootstrap**. Review each destroy plan and preserve any required data first.

1. Empty the media bucket and disable RDS deletion protection before `terraform -chdir=application destroy`. Ensure the final snapshot name `gallery-postgres-final` is available.
2. Archive any required images and empty both ECR repositories before `terraform -chdir=foundation destroy`.
3. Retain bootstrap until no stack needs its state. Full retirement requires a recoverable state archive, deliberate removal of both `prevent_destroy` guards and emptying all bucket versions and delete markers before `terraform -chdir=bootstrap destroy`. KMS deletion has a 30-day waiting period.

NAT, ALB, EC2 and RDS incur charges while deployed. Check retained snapshots, S3 versions and the KMS key for ongoing costs after teardown.

## Related repositories

[Next.js frontend](https://github.com/faizalrezaa/gallery-frontend) · [Go backend](https://github.com/faizalrezaa/gallery-backend) · [Terraform infrastructure](https://github.com/faizalrezaa/gallery-infrastructure)

See [LICENSE](LICENSE) for upstream attribution and the outstanding license notice review.
