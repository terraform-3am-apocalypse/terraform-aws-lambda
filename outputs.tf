output "function_names" {
  description = "Map of Lambda function names"
  value = {
    for name, fn in aws_lambda_function.this :
    name => fn.function_name
  }
}

output "function_arns" {
  description = "Map of Lambda function ARNs"
  value = {
    for name, fn in aws_lambda_function.this :
    name => fn.arn
  }
}

output "function_invoke_arns" {
  description = "Map of Lambda function invoke ARNs (for API Gateway)"
  value = {
    for name, fn in aws_lambda_function.this :
    name => fn.invoke_arn
  }
}

output "function_qualified_arns" {
  description = "Map of Lambda function qualified ARNs (with version)"
  value = {
    for name, fn in aws_lambda_function.this :
    name => fn.qualified_arn
  }
}

output "log_group_names" {
  description = "Map of CloudWatch Log Group names"
  value = {
    for name, lg in aws_cloudwatch_log_group.lambda :
    name => lg.name
  }
}

output "eventbridge_rule_arns" {
  description = "Map of EventBridge rule ARNs"
  value = {
    for name, rule in aws_cloudwatch_event_rule.this :
    name => rule.arn
  }
}

output "alias_arns" {
  description = "Map of Lambda alias ARNs"
  value = {
    for name, alias in aws_lambda_alias.this :
    name => alias.arn
  }
}