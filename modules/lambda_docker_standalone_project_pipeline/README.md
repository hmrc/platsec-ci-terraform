# lambda\_docker\_standalone\_project\_pipeline

A single pipeline for a repo that contains both a dockerized lambda and the terraform that deploys it
(for example `aws-grant-user-access`).

It replaces running a `lambda_docker_pipeline` and a `platsec_terraform_pipeline` side by side.
A push to the branch starts one run, and development is fully deployed before anything reaches production.

| Stage | Actions |
|---|---|
| Source | Checkout from the CodeStar connection |
| Build | Run the repo's `buildspec.yml` (produces `docker.tar`), and create the build timestamp, in parallel |
| Upload\_Image | Push the image to ECR, tagged `<commit>-<timestamp>` |
| Deploy\_Development | 1. `./scripts/run.sh apply development`, 2. update the lambda code to the new image |
| Approve\_Production | Manual approval, with an SNS notification |
| Deploy\_Production | 1. `./scripts/run.sh apply production`, 2. update the lambda code to the same image |

Terraform is applied before the code is updated in each environment, so any configuration the new code needs
already exists when it starts. The image tag verified in development is the one promoted to production.

## Source repo contract

The source repo must provide:

- `buildspec.yml` producing an artefact called `docker.tar`, a docker image tagged `container-release:local` and saved.
  See `lambda_docker_pipeline` for a sample.
- `scripts/run.sh apply <development|production>`, which reads the `TERRAFORM_APPLIER_ROLE_ARN` environment variable.

The terraform in the source repo should ignore changes to the lambda `image_uri`
(`lifecycle { ignore_changes = [image_uri] }`), because this pipeline owns the deployed code.
The upload step also creates the `latest` tag the first time an image is pushed, so terraform can create the
function in a new environment.

## Accounts

`accounts.<environment>.role_arns` must contain both `terraform-applier` and `lambda-deploy`.
Pass the account that hosts production for the service, which is not always called `production`:

```hcl
accounts = {
  development = local.accounts.development
  production  = local.accounts.auth
}
```

## Pipeline names

`pipeline_name` is used to name the artifact bucket, IAM roles and CodeBuild projects, so pick a name that does not
clash with an existing pipeline.
