# Terraform AWS Static Website CI/CD

A secure and automated static website hosting solution built using **Terraform, AWS, and GitHub Actions**. The infrastructure is provisioned through Infrastructure as Code, while website deployments are automated using GitHub Actions with AWS OIDC authentication.


## Architecture

```mermaid
flowchart TB
    subgraph Provisioning["Infrastructure Provisioning - Terraform"]
        Dev["Developer"]
        TF["Terraform CLI"]
        State[("S3 Terraform State Backend")]
        AWS["AWS Infrastructure"]

        Dev --> TF
        TF <--> State
        TF --> AWS
    end

    subgraph Deployment["Website Deployment - GitHub Actions"]
        Repo["GitHub Repository"]
        Actions["GitHub Actions"]
        OIDC["GitHub OIDC"]
        IAM["AWS IAM Deployment Role"]
        STS["Temporary AWS Credentials"]
        Sync["S3 Sync"]
        Invalidation["CloudFront Invalidation"]

        Repo -->|"Push to main: www/**"| Actions
        Actions --> OIDC
        OIDC --> IAM
        IAM --> STS
        STS --> Sync
        STS --> Invalidation
    end

    subgraph Hosting["Website Hosting and Delivery"]
        DNS["Route 53"]
        CF["CloudFront Distribution"]
        OAC["Origin Access Control"]
        Bucket[("Private S3 Website Bucket")]
        ACM["ACM TLS Certificate"]
        Users["Website Visitors"]

        DNS -->|"DNS resolution"| CF
        Users -->|"HTTPS request"| CF
        CF -->|"Private origin access"| OAC
        OAC --> Bucket
        ACM -.->|"TLS certificate attached"| CF
    end

    AWS -.->|"Creates and configures"| Hosting
    AWS -.->|"Creates IAM OIDC resources"| IAM
    Sync -->|"Uploads website files"| Bucket
    Invalidation -->|"Clears cached content"| CF
```


## Key Features

- **Infrastructure as Code:** AWS infrastructure provisioned and managed using Terraform.
- **Private S3 Hosting:** Website files are stored in a private S3 bucket with public access blocked.
- **CloudFront CDN:** Global content delivery with HTTPS support.
- **Origin Access Control (OAC):** Secure communication between CloudFront and the private S3 bucket.
- **Custom Domain:** Root and `www` domain configuration using Route 53.
- **SSL/TLS:** HTTPS certificates managed through AWS Certificate Manager (ACM).
- **Automated CI/CD:** GitHub Actions automatically deploys website changes to S3.
- **Keyless AWS Authentication:** GitHub Actions authenticates through OIDC and assumes an IAM role using temporary credentials.
- **Cache Invalidation:** CloudFront cache invalidation is triggered after website deployment.
- **Security Headers:** CloudFront response headers policy adds browser security headers.

## Technology Stack

| Category | Technology |
|---|---|
| Infrastructure as Code | Terraform |
| Cloud Provider | AWS |
| Object Storage | Amazon S3 |
| Content Delivery | Amazon CloudFront |
| DNS Management | Amazon Route 53 |
| SSL/TLS | AWS Certificate Manager |
| Identity & Access | AWS IAM |
| CI/CD | GitHub Actions |
| Authentication | GitHub OIDC |
| Frontend | HTML, CSS, JavaScript |

## Infrastructure Components

### 1. Amazon S3

- Stores static website assets.
- Blocks all public access.
- Does not expose the S3 bucket directly to the internet.
- Allows CloudFront to retrieve objects through OAC.

### 2. Amazon CloudFront

- Acts as the content delivery network.
- Uses the S3 regional endpoint as its origin.
- Enforces HTTPS through the viewer protocol policy.
- Uses the AWS-managed `Managed-CachingOptimized` cache policy.
- Supports custom error responses for HTTP 403 and 404.
- Uses a security response headers policy.

### 3. Origin Access Control (OAC)

CloudFront uses OAC with AWS Signature Version 4 signing to access the private S3 origin.

The S3 bucket policy grants `s3:GetObject` access to the CloudFront service principal, restricted to the intended distribution ARN.

This prevents direct public access to website objects.

### 4. Route 53

- Hosts the DNS zone for the custom domain.
- Configures IPv4 (A) and IPv6 (AAAA) alias records.
- Routes both the root domain and `www` subdomain to CloudFront.

### 5. AWS Certificate Manager

- Provisions a DNS-validated SSL/TLS certificate.
- Covers the root domain and `www` subdomain.
- Uses the `us-east-1` region, as required for CloudFront viewer certificates.

### 6. GitHub Actions and AWS OIDC

GitHub Actions uses OpenID Connect to authenticate with AWS.

Instead of storing long-lived AWS access keys in GitHub Secrets:

1. GitHub Actions requests an OIDC token.
2. AWS IAM validates the token against the configured GitHub identity provider and trust policy.
3. AWS STS issues temporary credentials.
4. GitHub Actions assumes the deployment role.
5. The role grants only the permissions required for S3 deployment and CloudFront invalidation.

The IAM trust policy restricts access to the intended GitHub repository and `main` branch.

## Repository Structure

```text
terraform-aws-static-website-cicd/
│
├── .github/
│   └── workflows/
│       └── deploy.yml
│
├── www/
│   ├── index.html
│   ├── style.css
│   ├── script.js
│   └── error.html
│
├── acm.tf
├── backend.tf
├── cache.tf
├── iam-policy.tf
├── local.tf
├── main.tf
├── oidc.tf
├── output.tf
├── provider.tf
├── route53.tf
├── security.tf
├── variable.tf
├── .gitignore
├── .terraform.lock.hcl
├── LICENSE
└── README.md
```

## Getting Started

### Prerequisites

Before provisioning the infrastructure, ensure you have:

- An AWS account.
- AWS CLI installed and configured.
- Terraform >= 1.10.0.
- Git installed.
- A GitHub repository.
- A registered domain name with access to its DNS settings.
- An AWS IAM identity with permissions to provision and manage the required infrastructure.
- An existing S3 bucket for Terraform remote state storage.

### 1. Clone the Repository

```bash
git clone https://github.com/DHRUVxMISHRA/terraform-aws-static-website-cicd.git

cd terraform-aws-static-website-cicd
```

### 2. Configure AWS Credentials

Configure your local AWS CLI credentials for Terraform operations.

```bash
aws configure
```

Verify the authenticated AWS identity:

```bash
aws sts get-caller-identity
```

The configured AWS identity is used by the local Terraform CLI
to authenticate with AWS.

This authentication is separate from GitHub Actions, which uses
OpenID Connect (OIDC) to assume a dedicated IAM deployment role
and obtain temporary AWS credentials.

Avoid committing AWS credentials or secrets to the repository.

### 3. Configure the Terraform Backend

The project uses an S3 backend with state locking.

The backend configuration is defined in `backend.tf`.

```hcl
terraform {
  backend "s3" {
    bucket       = "my-terraform-state-bucket-dhruv"
    key          = "dev/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}
```

**Important:**

- The backend bucket is dedicated to storing Terraform state and is separate from the S3 bucket used to host the website.
- Terraform does not create this backend bucket automatically. It must be provisioned before running `terraform init`.
- The AWS identity must have the required permissions to read and write the state file and manage the S3 lockfile.

### 4. Initialize Terraform

```bash
terraform init
```

### 5. Format and Validate

```bash
terraform fmt -recursive
terraform validate
```

### 6. Review the Execution Plan

```bash
terraform plan
```

Review the proposed infrastructure changes before applying them.

### 7. Create the Hosted Zone and ACM Validation Records

The domain must be delegated to Route 53 before ACM can complete DNS validation.

First, create the Route 53 hosted zone, ACM certificate, and DNS validation records:

```bash
terraform apply \
  -target=aws_route53_zone.website \
  -target=aws_acm_certificate.website \
  -target=aws_route53_record.cert_validation
```

This is an initial targeted apply used to prepare the DNS validation process. It does not provision the complete infrastructure.

### 8. Configure Domain DNS Delegation

After the Route 53 hosted zone and validation records have been created:

1. Retrieve the assigned Route 53 nameservers.
2. Review existing DNS records at Hostinger.
3. Preserve any required existing records.
4. Update the domain's nameserver delegation at Hostinger to use the Route 53 nameservers.
5. Allow DNS propagation and ACM certificate validation to complete.

### 9. Provision the Remaining Infrastructure

Once DNS delegation is complete, run a normal Terraform plan:

```bash
terraform plan
```

Review the proposed changes. Then provision the remaining infrastructure:

```bash
terraform apply
```

Confirm the operation when prompted.

## CI/CD Pipeline

The deployment workflow is located at:

`.github/workflows/deploy.yml`

The workflow supports two deployment triggers:

- **Automatic deployment:** Runs when changes are pushed to the `main` branch and affect files inside the `www/` directory.
- **Manual deployment:** Can be triggered manually using GitHub Actions through the `workflow_dispatch` event.

### Deployment Process

1. GitHub Actions checks out the repository.
2. GitHub Actions requests an OIDC token.
3. AWS STS evaluates the token against the IAM identity provider and role trust policy.
4. AWS STS returns temporary credentials for the assumed deployment role.
5. AWS CLI synchronizes the `www/` directory with the S3 website bucket.
6. CloudFront cache invalidation is triggered.

### Deployment Commands

The workflow uses:

```bash
aws s3 sync ./www s3://YOUR_BUCKET_NAME/ --delete
```

**Note:** The website S3 bucket should be dedicated to this website.
The `--delete` option removes objects that are not present in the
local `www/` directory.

After synchronization:

```bash
aws cloudfront create-invalidation \
  --distribution-id YOUR_DISTRIBUTION_ID \
  --paths "/*"
```

This ensures that CloudFront retrieves updated content instead of serving outdated cached objects.

### GitHub Repository Variables

Configure the following repository-level Actions variables:

| Variable | Description |
|---|---|
| `AWS_ROLE_ARN` | ARN of the GitHub Actions IAM deployment role |
| `S3_BUCKET_NAME` | Name of the website S3 bucket |
| `CLOUDFRONT_DISTRIBUTION_ID` | CloudFront distribution ID |

To configure these variables:

1. Open the GitHub repository.
2. Navigate to **Settings → Secrets and variables → Actions**.
3. Select the **Variables** tab.
4. Add all three variables with their corresponding AWS resource values.

Obtain the variable values using Terraform outputs:

- `AWS_ROLE_ARN`: `terraform output github_actions_role_arn`
- `S3_BUCKET_NAME`: `terraform output s3_bucket_name`
- `CLOUDFRONT_DISTRIBUTION_ID`: `terraform output cloudfront_distribution_id`

The workflow uses these variables to identify the AWS resources it deploys to.

## Security Considerations

The project follows several security-focused design principles:

- **Private S3 origin:** S3 Block Public Access prevents direct public access to the website bucket.
- **Origin Access Control:** CloudFront OAC grants the distribution controlled access to private S3 objects.
- **Least-privilege IAM:** The GitHub Actions deployment role receives only the permissions required for S3 synchronization and CloudFront invalidation.
- **OIDC authentication:** GitHub Actions obtains temporary AWS credentials through OpenID Connect instead of storing long-lived AWS access keys.
- **Restricted trust policy:** The IAM role trust policy limits access to the designated GitHub repository and `main` branch.
- **HTTPS enforcement:** CloudFront redirects HTTP requests to HTTPS.
- **Browser security headers:** CloudFront applies security headers to website responses.
- **Remote Terraform state:** Terraform state is stored in a dedicated S3 backend with encryption and state locking enabled.

## Terraform Outputs

The configuration exposes useful infrastructure information:

| Output | Description |
|---|---|
| `website_url` | CloudFront distribution URL |
| `cloudfront_distribution_id` | CloudFront distribution ID |
| `s3_bucket_name` | Website S3 bucket name |
| `github_actions_role_arn` | GitHub Actions IAM deployment role ARN |
| `route53_nameservers` | Route 53 hosted zone nameservers |


Retrieve outputs using:

```bash
terraform output
```

## Cleanup

Before destroying the infrastructure, remove the website objects from the S3 bucket.

Before destroying the Route 53 hosted zone, restore DNS delegation to Hostinger or another DNS provider if you want the domain to continue resolving. Otherwise, deleting the hosted zone while the domain still points to its nameservers can cause a DNS outage.

The GitHub OIDC provider is account-level and may be shared by other IAM roles. Before removing it, verify that no other roles or projects depend on it. Do not delete it if it is shared.

**1. Empty the website S3 bucket**

Retrieve the bucket name:

```bash
terraform output s3_bucket_name
```

After verifying that it is the correct website bucket, remove its objects:

```bash
aws s3 rm s3://YOUR_WEBSITE_BUCKET_NAME --recursive
```

**Warning:** This permanently deletes all objects in the specified bucket.

**2. Destroy the infrastructure**

```bash
terraform destroy
```

Review the destruction plan and confirm before proceeding.

**Important:**

- The Terraform backend bucket is separate from the website infrastructure. Keep it while the Terraform state is still needed.
- Review DNS delegation and remaining domain records before removing the Route 53 hosted zone.
- The domain registration at Hostinger is not automatically cancelled when Terraform destroys the Route 53 hosted zone.
- Review any remaining AWS resources and associated costs after cleanup.

## Design Decisions

| Decision | Reason |
|---|---|
| Private S3 bucket | Avoids exposing website content through direct public bucket access. |
| CloudFront OAC | Provides secure access to private S3 content. |
| GitHub OIDC | Eliminates the need for long-lived AWS access keys. |
| Terraform | Enables repeatable and version-controlled infrastructure provisioning. |
| Remote state | Centralizes Terraform state and supports state locking. |
| Managed cache policy | Uses AWS-managed CloudFront caching configuration. |
| GitHub Actions | Automates website deployment on repository changes. |
| Separate deployment workflow | Keeps infrastructure provisioning independent from website content deployment. |

## Project Status

**Infrastructure configuration and CI/CD workflow implemented.**

End-to-end AWS provisioning, DNS delegation, certificate validation,
and live website deployment are pending.

---

## Author

**Dhruv Mishra**

GitHub: [DHRUVxMISHRA](https://github.com/DHRUVxMISHRA)

Repository: [terraform-aws-static-website-cicd](https://github.com/DHRUVxMISHRA/terraform-aws-static-website-cicd)

---

*Built with Terraform, AWS, and GitHub Actions.*
