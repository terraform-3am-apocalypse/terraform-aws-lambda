terraform {
  required_version = ">= 1.0.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 4.0"
    }
  }
}

# ================================================
# CLOUDWATCH LOG GROUPS
# Create log groups before Lambda function
# ================================================

resource "aws_cloudwatch_log_group" "lambda" {
  for_each = var.lambda_functions

  name              = "/aws/lambda/${var.project_name}-${each.key}"
  retention_in_days = each.value.log_retention_days

  tags = merge(
    {
      Name        = "${var.project_name}-${each.key}-logs"
      Environment = var.environment
      ManagedBy   = "Terraform"
    },
    var.tags
  )
}

# ================================================
# LAMBDA FUNCTIONS
# Generic - creates whatever user defines
# Supports: Python, Node.js, Java, Go, Ruby, .NET, Custom Runtime
# ================================================

resource "aws_lambda_function" "this" {
  for_each = var.lambda_functions

  function_name = "${var.project_name}-${each.key}"
  description   = each.value.description != "" ? each.value.description : "${var.project_name} ${each.key} function"
  role          = each.value.role_arn
  handler       = each.value.handler
  runtime       = each.value.runtime
  timeout       = each.value.timeout
  memory_size   = each.value.memory_size
  architectures = each.value.architectures
  package_type  = each.value.package_type

  # Code source - ZIP file
  filename         = each.value.source_type == "zip" ? each.value.filename : null
  source_code_hash = each.value.source_type == "zip" ? each.value.source_code_hash : null

  # Code source - S3
  s3_bucket         = each.value.source_type == "s3" ? each.value.s3_bucket : null
  s3_key            = each.value.source_type == "s3" ? each.value.s3_key : null
  s3_object_version = each.value.source_type == "s3" ? each.value.s3_object_version : null

  # Code source - Container Image
  image_uri = each.value.source_type == "image" ? each.value.image_uri : null

  # Layers
  layers = each.value.layers

  # Environment variables
  dynamic "environment" {
    for_each = length(each.value.environment_variables) > 0 ? [1] : []
    content {
      variables = each.value.environment_variables
    }
  }

  # VPC configuration
  dynamic "vpc_config" {
    for_each = each.value.vpc_config != null ? [1] : []
    content {
      subnet_ids         = each.value.vpc_config.subnet_ids
      security_group_ids = each.value.vpc_config.security_group_ids
    }
  }

  # Reserved concurrent executions
  reserved_concurrent_executions = each.value.reserved_concurrent_executions

  # Dead letter queue
  dynamic "dead_letter_config" {
    for_each = each.value.dead_letter_config_target_arn != "" ? [1] : []
    content {
      target_arn = each.value.dead_letter_config_target_arn
    }
  }

  # X-Ray tracing
  tracing_config {
    mode = each.value.tracing_mode
  }

  # Ephemeral storage
  ephemeral_storage {
    size = each.value.ephemeral_storage_size
  }

  depends_on = [aws_cloudwatch_log_group.lambda]

  tags = merge(
    {
      Name        = "${var.project_name}-${each.key}"
      Environment = var.environment
      ManagedBy   = "Terraform"
    },
    var.tags
  )
}

# ================================================
# EVENT SOURCE MAPPINGS
# Trigger Lambda from SQS, DynamoDB, Kinesis
# ================================================

resource "aws_lambda_event_source_mapping" "this" {
  for_each = var.event_source_mappings

  function_name     = aws_lambda_function.this[each.value.function_name].arn
  event_source_arn  = each.value.event_source_arn
  enabled           = each.value.enabled
  batch_size        = each.value.batch_size
  maximum_batching_window_in_seconds = each.value.maximum_batching_window_in_seconds
  starting_position = each.value.starting_position
  
  function_response_types = each.value.function_response_types

  dynamic "destination_config" {
    for_each = each.value.destination_config != null ? [1] : []
    content {
      on_failure {
        destination_arn = each.value.destination_config.on_failure_destination_arn
      }
    }
  }
}

# ================================================
# LAMBDA PERMISSIONS
# Allow other services to invoke Lambda
# ================================================

resource "aws_lambda_permission" "this" {
  for_each = var.lambda_permissions

  statement_id   = each.value.statement_id
  action         = each.value.action
  function_name  = aws_lambda_function.this[each.value.function_name].function_name
  principal      = each.value.principal
  source_arn     = each.value.source_arn != "" ? each.value.source_arn : null
  source_account = each.value.source_account != "" ? each.value.source_account : null
}

# ================================================
# EVENTBRIDGE RULES
# Schedule or event-driven Lambda triggers
# ================================================

resource "aws_cloudwatch_event_rule" "this" {
  for_each = var.eventbridge_rules

  name                = "${var.project_name}-${each.key}-rule"
  description         = each.value.description
  schedule_expression = each.value.schedule_expression != "" ? each.value.schedule_expression : null
  event_pattern       = each.value.event_pattern != "" ? each.value.event_pattern : null
  is_enabled          = each.value.enabled

  tags = merge(
    {
      Name        = "${var.project_name}-${each.key}-rule"
      Environment = var.environment
      ManagedBy   = "Terraform"
    },
    var.tags
  )
}

resource "aws_cloudwatch_event_target" "lambda" {
  for_each = var.eventbridge_rules

  rule      = aws_cloudwatch_event_rule.this[each.key].name
  target_id = "lambda"
  arn       = aws_lambda_function.this[each.value.target_function_name].arn
  input     = each.value.target_input != "" ? each.value.target_input : null
}

resource "aws_lambda_permission" "eventbridge" {
  for_each = var.eventbridge_rules

  statement_id  = "AllowExecutionFromEventBridge-${each.key}"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.this[each.value.target_function_name].function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.this[each.key].arn
}

# ================================================
# LAMBDA ALIASES
# Point to specific versions (blue/green deployments)
# ================================================

resource "aws_lambda_alias" "this" {
  for_each = var.lambda_aliases

  name             = each.key
  description      = each.value.description
  function_name    = aws_lambda_function.this[each.value.function_name].function_name
  function_version = each.value.function_version
}