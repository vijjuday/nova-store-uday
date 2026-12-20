# Nova Store - Serverless Ecommerce Project

![Architecture](architecture.png.jpeg)

AWS Serverless Ecommerce website built using Terraform.

## AWS Services Used
- S3 - Frontend Hosting
- Lambda - Cart, Orders, Products Functions (Python)
- API Gateway - APIs for Frontend to Backend
- DynamoDB - Products & Orders Database
- SES - Order Confirmation Emails
- CloudTrail - Logging & Monitoring
- IAM - Roles & Permissions
- CloudWatch - Logs

## Project Structure
- main.tf - All AWS Infrastructure Code
- index.html - Frontend Website
- cart.py / orders.py / products.py - Lambda Functions
- output.tf - Outputs

## How to Run
```bash
terraform init
terraform apply
terraform destroy
