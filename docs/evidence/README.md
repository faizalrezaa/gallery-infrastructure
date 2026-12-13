# Deployment evidence checklist

All placeholders are pending capture. Link each sanitized capture from the [infrastructure README](../../README.md#deployment-status-and-evidence) and include the date and, where relevant, the deployed commit SHA or image tag.

- [ ] **Live application screenshot · pending.** Capture the public HTTPS gallery with a published roll or collection visible.
- [ ] **End-to-end demo GIF or short video · pending.** Using sample photos, start in an authenticated admin session, create a roll, upload and publish a photo, then open the roll and photo in a signed-out browser. Record the steps that actually succeed.
- [ ] **Successful GitHub Actions runs · pending.** Capture the frontend and backend checks, image scans and ECR publishing, plus the infrastructure validation and foundation plan. Show the commit and relevant job results. Use public run links where available.
- [ ] **Healthy ALB target groups and EC2 Auto Scaling groups · pending.** Capture both target groups with healthy targets and both groups with their desired and in-service instance counts.
- [ ] **Successful Terraform deployment · pending.** Capture the apply completion summary and identify the stack and revision. Use a cropped summary with sensitive outputs excluded.
- [ ] **CloudWatch application logs · pending.** Capture short frontend and backend excerpts from the same verification window, with timestamps and enough context to identify each service.

Review every frame before publishing. Crop or permanently redact credentials, cookies, JWTs, signed URLs, email and client IP addresses, account and resource IDs, ARNs, private endpoints, and photo metadata that should stay private. Keep Terraform state and plans, environment dumps, and SSM parameter values out of evidence files. Use photos you can share publicly.
