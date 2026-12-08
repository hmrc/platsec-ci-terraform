# platsec-ci-terraform

This repository has the following components:

* [bootstrap](./bootstrap): For bootstrapping Terraform state management resources (run locally only when bootstrapping new environments).

* [live](./live): To provision CI/CD pipeline resources for applying changes to Live services and tools, including:
    * AWS CodePipelines to automate the [release of Dockerised Platec tools and services](./live/pipelines.tf) triggered by a PR merge. This includes [platsec-terraform](https://github.com/hmrc/platsec-ci-terraform/blob/0c74646088c520918bcb47bd96c73e2c6266048f/live/pipelines.tf#L262) which deploys the underlying infrastructure.
    * AWS CodeBuild projects to automate [functional PR builds](./live/pull_request_builder.tf) for changes to PlatSec tools and services and [infrastructural PR builds](./live/terraform_pull_request_builder.tf) for Terraform changes within [platsec-terraform](https://github.com/hmrc/platsec-terraform), [central_audit](https://github.com/hmrc/central-audit-terraform) and [grant_user_access](https://github.com/hmrc/aws-grant-user-access.

* [ci](./ci): To provision CI/CD pipeline resources for applying changes to this repository, including:
    * A stand alone / self referential AWS CodePipeline i.e. the Terraform includes it's own [pipeline definition](./ci/pipeline.tf).
    * An AWS CodeBuild project to automate [PR builds](./ci/pull_request_builder.tf) for this repository.

* [modules](./modules): Providing reusable component definitions.

* [scripts](./scripts): Used by AWS CodeBuild projects within pipelines to facilitate bash operations like configuring pre-commit hooks (including a [baseline](./scripts/check_baseline.py) to implement tools including tflint, trivy and checkov) and installing and running Terraform etc.


## Docker deploy pipelines

### Avoiding DockerHub API limits

> If you are using Docker Hub as the source of your base image or for build purpose, 
> it may hit API limits. To avoid this please use our
> Artifactory proxy eg. instead of Docker image `python` you can use
> `dockerhub.tax.service.gov.uk/python` in your Dockerfile `FROM` directive.

### CodeBuild Buildspec Requirement

In order for a service to be deployed using these pipelines the functional source must include an AWS CodeBuild `buildspec.yml` in the root specifying that the image is:

1. tagged as `container-release:local`
2. saved as `docker.tar` in the root of the repo and reference it as an artifact

Example:
```yaml
version: 0.2
phases:
  build:
    commands:
      - make test
      - make container-release
      - docker save -o docker.tar container-release:local
artifacts:
  files:
    - docker.tar
```

This buildspec will use `Makefile` to run all tests, then build Docker image and
finally save it `docker.tar`.

### Stand Alone Projects

If your service includes Terraform definitions for it's won deployment it can be added as a `stand alone project` (i.e. provision pipeline resources to build and update the Lambda package only). However the `image_uri` reference in your Terraform must be configured to ignore changes since it will now be managed by this pipeline. Otherwise a deployment from this pipeline will be reverted next time your Terraform is executed.

Example:
```hcl
resource "aws_lambda_function" "docker" {
    package_type  = "Image"
    image_uri     = "${aws_ecr_repository.example.repository_url}:placeholder"
    function_name = "${module.label.id}-example-docker-lambda"
    role          = aws_iam_role.iam_for_lambda.arn

    lifecycle {
      ignore_changes = [image_uri]
    }
}
```

## Running locally

Install the shared commit/push checks using the
[pre-commit setup and rollout guide](docs/pre-commit.md). This validates PR builds including IaC checks and image scans that will block deployments for HIGH/CRITICAL vulnerabilities.

### Plan

```
make plan-${component}
```

### Apply

```
make apply-${component}
```

## CI/CD pipeline

### Where can I find a CI/CD pipeline for this code base?

* [PR build job](https://eu-west-2.console.aws.amazon.com/codesuite/codebuild/987972305662/projects/platsec-ci-terraform-pr-builder/history?region=eu-west-2)
* [Deployment pipeline](https://eu-west-2.console.aws.amazon.com/codesuite/codepipeline/pipelines/platsec-ci-terraform-pipeline/view?region=eu-west-2)

### How is the CI/CD pipeline configured?

* PR build job is an [AWS CodeBuild](https://eu-west-2.console.aws.amazon.com/codesuite/codebuild/987972305662/projects/platsec-ci-terraform-pr-builder/history?region=eu-west-2) project
* Deployment pipeline and PR build job are managed in code [here](https://github.com/hmrc/platsec-ci-terraform/tree/main/ci)

## License

This code is open source software licensed under the [Apache 2.0 License]("http://www.apache.org/licenses/LICENSE-2.0.html").
