# Terraform AWS Lambda Module

A generic Terraform module to create Lambda functions with all features.
Works for ANY project!

## Features

- Lambda functions (Python, Node.js, Java, Go, Ruby, .NET, Custom)
- ZIP, S3, or Container Image deployment
- VPC configuration
- Environment variables
- Layers support
- Event source mappings (SQS, DynamoDB, Kinesis)
- Lambda permissions
- EventBridge scheduled triggers
- CloudWatch Logs integration
- X-Ray tracing
- Dead letter queues
- Aliases for versioning

## Usage

### Simple Lambda (Python)
```hcl
module "lambda" {
  source  = "terraform-3am-apocalypse/lambda/aws"
  version = "1.0.0"

  project_name = "my-project"
  environment  = "prod"

  lambda_functions = {
    "hello-world" = {
      handler     = "index.handler"
      runtime     = "python3.11"
      source_type = "zip"
      filename    = "lambda.zip"
      source_code_hash = filebase64sha256("lambda.zip")
      role_arn    = module.iam.role_arns["lambda-role"]
      
      environment_variables = {
        ENVIRONMENT = "prod"
      }
    }
  }
}