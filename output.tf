output "api_id" {
  value = aws_api_gateway_rest_api.nova_api.id
}

output "api_url" {
  value = "https://${aws_api_gateway_rest_api.nova_api.id}.execute-api.ap-south-1.amazonaws.com/prod"
}

output "website_url" {
  value = aws_s3_bucket_website_configuration.nova_website.website_endpoint
}

output "cognito_pool_id" {
  value = aws_cognito_user_pool.nova_pool.id
}

output "cognito_client_id" {
  value = aws_cognito_user_pool_client.nova_client.id
}