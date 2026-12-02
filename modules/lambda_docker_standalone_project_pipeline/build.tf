module "build_artifact_step" {
  source = "../build_artifact_step"

  docker_required = true
  step_name       = "${module.common.pipeline_name}-build"

  s3_bucket_arn            = module.common.bucket_arn
  vpc_config               = var.vpc_config
  agent_security_group_ids = values(var.agent_security_group_ids)
  policy_arns              = [module.common.policy_build_core_arn]
  timeout_in_minutes       = var.build_timeout_in_minutes

  tags = var.tags
}

module "build_timestamp_step" {
  source      = "../build_timestamp_step"
  step_name   = "${module.common.pipeline_name}-timestamp"
  policy_arns = [module.common.policy_build_core_arn]

  tags = var.tags
}

module "upload_to_ecr_step" {
  source = "../upload_to_ci_ecr_step"

  step_name             = "${module.common.pipeline_name}-ecr"
  build_core_policy_arn = module.common.policy_build_core_arn
  ecr_url               = var.ecr_url
  ecr_arn               = var.ecr_arn

  vpc_config                      = var.vpc_config
  agent_security_group_ids        = [var.agent_security_group_ids.service_endpoints]
  upload_image_timeout_in_minutes = var.upload_image_timeout_in_minutes

  tags = var.tags
}

module "terraform_apply_step" {
  for_each = local.environments
  source   = "../terraform_step"

  docker_required    = true
  step_name          = "${module.common.pipeline_name}-apply-${each.key}"
  timeout_in_minutes = var.terraform_apply_timeout_in_minutes

  s3_bucket_arn = module.common.bucket_arn
  policy_arns   = [module.common.policy_build_core_arn]
  step_assume_roles = {
    TERRAFORM_APPLIER_ROLE_ARN = var.accounts[each.key].role_arns["terraform-applier"]
  }
  build_spec_contents = templatefile("${path.module}/buildspecs/apply.yaml.tpl", { target = each.key })

  environment_compute_type = "BUILD_GENERAL1_LARGE"
  environment_type         = "LINUX_CONTAINER"

  vpc_config               = var.vpc_config
  agent_security_group_ids = values(var.agent_security_group_ids)

  tags = var.tags
}

module "lambda_deploy_step" {
  for_each = local.environments
  source   = "../docker_deployment_step"

  step_name             = "${module.common.pipeline_name}-deploy-${each.key}"
  build_core_policy_arn = module.common.policy_build_core_arn
  lambda_arn            = "arn:aws:lambda:${var.target_region}:${var.accounts[each.key].id}:function:${var.lambda_function_name}"
  ecr_url               = var.ecr_url
  deployment_role_arn   = var.accounts[each.key].role_arns["lambda-deploy"]

  vpc_config               = var.vpc_config
  agent_security_group_ids = [var.agent_security_group_ids.service_endpoints]

  tags = var.tags
}
