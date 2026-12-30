variable "pipeline_name" {
  type    = string
  default = "central-audit-terraform-pipeline"
}

variable "src_org" {
  type    = string
  default = "hmrc"
}

variable "src_repo" {
  type = string
}

variable "branch" {
  type    = string
  default = "main"
}


variable "test_timeout_in_minutes" {
  default = 30
}

variable "step_assume_roles" {
  type = list(map(map(string)))
}

variable "agent_security_group_ids" {
  description = "A map of CI agent security group ids"
  type = object({
    internet          = string
    service_endpoints = string
  })
}

variable "sns_topic_arn" {
  type    = string
  default = null
}

variable "sns_kms_key_arn" {
  type    = string
  default = null
}

variable "vpc_config" {
  type = object({
    private_subnet_ids  = list(string),
    private_subnet_arns = list(string),
    vpc_id              = string,
  })
}

variable "access_log_bucket_id" {
  type = string
}

variable "admin_roles" {
  type        = list(string)
  description = "A list of roles to allow admin access to bucket"
  default     = []
}

variable "codeconnection_arn" {
  type        = string
  description = "The codestar connection ARN."
}

variable "tags" {
  type        = map(string)
  description = "A map of key, value pairs to be added to resources as tags"
  default     = {}
}

variable "ecr_push_repository_arns" {
  type        = list(string)
  description = "ECR repository ARNs the apply step is allowed to push images to"
  default     = []
}
