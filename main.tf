provider "aws" {
  region = "ap-south-1"
}

# 1. Products Table
resource "aws_dynamodb_table" "products" {
  name         = "nova-products"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "product_id"

  attribute {
    name = "product_id"
    type = "S"
  }
  tags = { Name = "nova-products" }
}

# 2. Cart Table
resource "aws_dynamodb_table" "cart" {
  name         = "nova-cart"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "cart_id"

  attribute {
    name = "cart_id"
    type = "S"
  }
  tags = { Name = "nova-cart" }
}

# 3. Orders Table
resource "aws_dynamodb_table" "orders" {
  name         = "nova-orders"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "order_id"

  attribute {
    name = "order_id"
    type = "S"
  }
  tags = { Name = "nova-orders" }
}

# IAM Role for Lambda
resource "aws_iam_role" "lambda_role" {
  name = "nova-lambda-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = { Service = "lambda.amazonaws.com" }
    }]
  })
}

resource "aws_iam_role_policy_attachment" "lambda_basic" {
  role       = aws_iam_role.lambda_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

resource "aws_iam_role_policy_attachment" "lambda_dynamo" {
  role       = aws_iam_role.lambda_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonDynamoDBFullAccess"
}

resource "aws_iam_role_policy_attachment" "lambda_sqs" {
  role       = aws_iam_role.lambda_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSQSFullAccess"
}

# Lambda - Products
data "archive_file" "products_zip" {
  type        = "zip"
  source_file = "products.py"
  output_path = "products.zip"
}
resource "aws_lambda_function" "nova_products" {
  function_name = "nova-products"
  role          = aws_iam_role.lambda_role.arn
  handler       = "products.lambda_handler"
  runtime       = "python3.12"
  filename      = "products.zip"
}

# Lambda - Cart
data "archive_file" "cart_zip" {
  type        = "zip"
  source_file = "cart.py"
  output_path = "cart.zip"
}
resource "aws_lambda_function" "nova_cart" {
  function_name = "nova-cart"
  role          = aws_iam_role.lambda_role.arn
  handler       = "cart.lambda_handler"
  runtime       = "python3.12"
  filename      = "cart.zip"
}

# Lambda - Orders
data "archive_file" "orders_zip" {
  type        = "zip"
  source_file = "orders.py"
  output_path = "orders.zip"
}
resource "aws_lambda_function" "nova_orders" {
  function_name = "nova-orders"
  role          = aws_iam_role.lambda_role.arn
  handler       = "orders.lambda_handler"
  runtime       = "python3.12"
  filename      = "orders.zip"
}

# API Gateway
resource "aws_api_gateway_rest_api" "nova_api" {
  name        = "nova-store-api"
  description = "Nova Store API"
}

resource "aws_api_gateway_resource" "products_res" {
  rest_api_id = aws_api_gateway_rest_api.nova_api.id
  parent_id   = aws_api_gateway_rest_api.nova_api.root_resource_id
  path_part   = "products"
}
resource "aws_api_gateway_resource" "cart_res" {
  rest_api_id = aws_api_gateway_rest_api.nova_api.id
  parent_id   = aws_api_gateway_rest_api.nova_api.root_resource_id
  path_part   = "cart"
}
resource "aws_api_gateway_resource" "orders_res" {
  rest_api_id = aws_api_gateway_rest_api.nova_api.id
  parent_id   = aws_api_gateway_rest_api.nova_api.root_resource_id
  path_part   = "orders"
}

# Methods - GET
resource "aws_api_gateway_method" "products_get" {
  rest_api_id   = aws_api_gateway_rest_api.nova_api.id
  resource_id   = aws_api_gateway_resource.products_res.id
  http_method   = "GET"
  authorization = "NONE"
}
resource "aws_api_gateway_method" "cart_get" {
  rest_api_id   = aws_api_gateway_rest_api.nova_api.id
  resource_id   = aws_api_gateway_resource.cart_res.id
  http_method   = "GET"
  authorization = "NONE"
}
resource "aws_api_gateway_method" "orders_get" {
  rest_api_id   = aws_api_gateway_rest_api.nova_api.id
  resource_id   = aws_api_gateway_resource.orders_res.id
  http_method   = "GET"
  authorization = "NONE"
}

# Integrations - Connect to Lambda
resource "aws_api_gateway_integration" "products_int" {
  rest_api_id             = aws_api_gateway_rest_api.nova_api.id
  resource_id             = aws_api_gateway_resource.products_res.id
  http_method             = aws_api_gateway_method.products_get.http_method
  integration_http_method = "POST"
  type                    = "AWS_PROXY"
  uri                     = aws_lambda_function.nova_products.invoke_arn
}
resource "aws_api_gateway_integration" "cart_int" {
  rest_api_id             = aws_api_gateway_rest_api.nova_api.id
  resource_id             = aws_api_gateway_resource.cart_res.id
  http_method             = aws_api_gateway_method.cart_get.http_method
  integration_http_method = "POST"
  type                    = "AWS_PROXY"
  uri                     = aws_lambda_function.nova_cart.invoke_arn
}
resource "aws_api_gateway_integration" "orders_int" {
  rest_api_id             = aws_api_gateway_rest_api.nova_api.id
  resource_id             = aws_api_gateway_resource.orders_res.id
  http_method             = aws_api_gateway_method.orders_get.http_method
  integration_http_method = "POST"
  type                    = "AWS_PROXY"
  uri                     = aws_lambda_function.nova_orders.invoke_arn
}

# Permission for API Gateway to call Lambda
resource "aws_lambda_permission" "products_perm" {
  statement_id  = "AllowAPIGatewayInvoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.nova_products.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_api_gateway_rest_api.nova_api.execution_arn}/*/*"
}
resource "aws_lambda_permission" "cart_perm" {
  statement_id  = "AllowAPIGatewayInvoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.nova_cart.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_api_gateway_rest_api.nova_api.execution_arn}/*/*"
}
resource "aws_lambda_permission" "orders_perm" {
  statement_id  = "AllowAPIGatewayInvoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.nova_orders.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_api_gateway_rest_api.nova_api.execution_arn}/*/*"
}

# Deployment
resource "aws_api_gateway_deployment" "nova_deploy" {
  depends_on  = [aws_api_gateway_integration.products_int, aws_api_gateway_integration.cart_int, aws_api_gateway_integration.orders_int]
  rest_api_id = aws_api_gateway_rest_api.nova_api.id
}

resource "aws_api_gateway_stage" "prod" {
  deployment_id = aws_api_gateway_deployment.nova_deploy.id
  rest_api_id   = aws_api_gateway_rest_api.nova_api.id
  stage_name    = "prod"
}

# SQS Queue for Orders
resource "aws_sqs_queue" "nova_orders_queue" {
  name = "nova-orders-queue"
}

# Lambda - Order Processor
data "archive_file" "order_processor_zip" {
  type        = "zip"
  source_file = "order_processor.py"
  output_path = "order_processor.zip"
}
resource "aws_lambda_function" "nova_order_processor" {
  function_name = "nova-order-processor"
  role          = aws_iam_role.lambda_role.arn
  handler       = "order_processor.lambda_handler"
  runtime       = "python3.12"
  filename      = "order_processor.zip"
}

# Connect SQS to Lambda
resource "aws_lambda_event_source_mapping" "sqs_to_lambda" {
  event_source_arn = aws_sqs_queue.nova_orders_queue.arn
  function_name    = aws_lambda_function.nova_order_processor.arn
}

# Cognito User Pool
resource "aws_cognito_user_pool" "nova_pool" {
  name = "nova-users"
  password_policy {
    minimum_length = 8
  }
  auto_verified_attributes = ["email"]
}

resource "aws_cognito_user_pool_client" "nova_client" {
  name         = "nova-web-client"
  user_pool_id = aws_cognito_user_pool.nova_pool.id
  explicit_auth_flows = ["ALLOW_USER_PASSWORD_AUTH", "ALLOW_REFRESH_TOKEN_AUTH"]
}

# S3 Bucket for Frontend
resource "aws_s3_bucket" "nova_frontend" {
  bucket = "nova-store-frontend-uday-207695507811"
  force_destroy = true
}

resource "aws_s3_bucket_website_configuration" "nova_website" {
  bucket = aws_s3_bucket.nova_frontend.id
  index_document {
    suffix = "index.html"
  }
}

resource "aws_s3_bucket_public_access_block" "nova_public" {
  bucket = aws_s3_bucket.nova_frontend.id
  block_public_acls       = false
  block_public_policy     = false
  ignore_public_acls      = false
  restrict_public_buckets = false
}

resource "aws_s3_bucket_policy" "nova_policy" {
  bucket = aws_s3_bucket.nova_frontend.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid       = "PublicReadGetObject"
      Effect    = "Allow"
      Principal = "*"
      Action    = "s3:GetObject"
      Resource  = "${aws_s3_bucket.nova_frontend.arn}/*"
    }]
  })
  depends_on = [aws_s3_bucket_public_access_block.nova_public]
}

# EventBridge - NOVA-Order-Events
resource "aws_cloudwatch_event_bus" "nova_events" {
  name = "NOVA-Order-Events"
}

# WAF for CloudFront
resource "aws_wafv2_web_acl" "nova_waf" {
  name  = "nova-waf"
  scope = "REGIONAL"

  default_action {
    allow {}
  }

  visibility_config {
    cloudwatch_metrics_enabled = true
    metric_name                = "nova-waf"
    sampled_requests_enabled   = true
  }

  rule {
    name     = "AWSManagedRulesCommonRuleSet"
    priority = 1

    override_action {
      none {}
    }

    statement {
      managed_rule_group_statement {
        name        = "AWSManagedRulesCommonRuleSet"
        vendor_name = "AWS"
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "nova-common"
      sampled_requests_enabled   = true
    }
  }
}

resource "aws_s3_bucket" "nova_trail_bucket" {
  bucket        = "nova-trail-logs-uday-207695507811"
  force_destroy = true
}

resource "aws_s3_bucket_policy" "nova_trail_policy" {
  bucket = aws_s3_bucket.nova_trail_bucket.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "AWSCloudTrailAclCheck"
        Effect    = "Allow"
        Principal = { Service = "cloudtrail.amazonaws.com" }
        Action    = "s3:GetBucketAcl"
        Resource  = aws_s3_bucket.nova_trail_bucket.arn
        Condition = { StringEquals = { "aws:SourceAccount" = "207695507811" } }
      },
      {
        Sid       = "AWSCloudTrailWrite"
        Effect    = "Allow"
        Principal = { Service = "cloudtrail.amazonaws.com" }
        Action    = "s3:PutObject"
        Resource  = "${aws_s3_bucket.nova_trail_bucket.arn}/AWSLogs/207695507811/*"
        Condition = {
          StringEquals = {
            "s3:x-amz-acl"      = "bucket-owner-full-control"
            "aws:SourceAccount" = "207695507811"
          }
        }
      }
    ]
  })
}

resource "aws_cloudtrail" "nova_trail" {
  name           = "nova-trail"
  s3_bucket_name = aws_s3_bucket.nova_trail_bucket.id
  depends_on     = [aws_s3_bucket_policy.nova_trail_policy]
}