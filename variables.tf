variable "project_name" {
  description = "Name of the project"
  type        = string
}

variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
  default     = "dev"
}

# ================================================
# GENERIC LAMBDA FUNCTION DEFINITION
# User defines their own functions
# Works for ANY project!
# ================================================

variable "lambda_functions" {
  description = "Map of Lambda functions to create"
  type = map(object({
    # Function settings
    description = optional(string, "")
    handler     = string
    runtime     = string
    timeout     = optional(number, 30)
    memory_size = optional(number, 128)

    # Code source
    source_type = string  # "zip" or "s3" or "image"
    
    # For zip deployment
    filename         = optional(string, "")
    source_code_hash = optional(string, "")
    
    # For S3 deployment
    s3_bucket         = optional(string, "")
    s3_key            = optional(string, "")
    s3_object_version = optional(string, "")
    
    # For container image
    image_uri         = optional(string, "")
    package_type      = optional(string, "Zip")  # Zip or Image
    
    # IAM role
    role_arn = string

    # Environment variables
    environment_variables = optional(map(string), {})

    # VPC configuration (optional)
    vpc_config = optional(object({
      subnet_ids         = list(string)
      security_group_ids = list(string)
    }), null)

    # Layers
    layers = optional(list(string), [])

    # Reserved concurrent executions
    reserved_concurrent_executions = optional(number, -1)

    # Dead letter queue
    dead_letter_config_target_arn = optional(string, "")

    # Tracing (X-Ray)
    tracing_mode = optional(string, "PassThrough")  # Active or PassThrough

    # CloudWatch Logs
    log_retention_days = optional(number, 7)

    # Ephemeral storage (512 MB to 10240 MB)
    ephemeral_storage_size = optional(number, 512)

    # Architecture
    architectures = optional(list(string), ["x86_64"])  # x86_64 or arm64
  }))
}

# ================================================
# EVENT SOURCE MAPPINGS
# Trigger Lambda from SQS, DynamoDB, Kinesis, etc.
# ================================================

variable "event_source_mappings" {
  description = "Map of event source mappings to create"
  type = map(object({
    function_name                      = string
    event_source_arn                   = string
    enabled                            = optional(bool, true)
    batch_size                         = optional(number, 10)
    maximum_batching_window_in_seconds = optional(number, 0)
    starting_position                  = optional(string, "LATEST")  # LATEST or TRIM_HORIZON
    
    # For SQS
    function_response_types = optional(list(string), [])
    
    # Dead letter config
    destination_config = optional(object({
      on_failure_destination_arn = string
    }), null)
  }))
  default = {}
}

# ================================================
# LAMBDA PERMISSIONS
# Allow other services to invoke Lambda
# ================================================

variable "lambda_permissions" {
  description = "Map of Lambda permissions to create"
  type = map(object({
    function_name = string
    statement_id  = string
    action        = string
    principal     = string
    source_arn    = optional(string, "")
    source_account = optional(string, "")
  }))
  default = {}
}

# ================================================
# EVENTBRIDGE RULES
# Schedule Lambda or trigger on events
# ================================================

variable "eventbridge_rules" {
  description = "Map of EventBridge rules to create"
  type = map(object({
    description         = optional(string, "")
    schedule_expression = optional(string, "")
    event_pattern       = optional(string, "")
    enabled             = optional(bool, true)
    
    # Target Lambda function
    target_function_name = string
    target_input         = optional(string, "")
  }))
  default = {}
}

# ================================================
# LAMBDA ALIASES
# Point to specific versions
# ================================================

variable "lambda_aliases" {
  description = "Map of Lambda aliases to create"
  type = map(object({
    function_name    = string
    function_version = string
    description      = optional(string, "")
  }))
  default = {}
}

variable "tags" {
  description = "Additional tags for all resources"
  type        = map(string)
  default     = {}
}