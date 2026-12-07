# Display the API Gateway endpoint after deployment.
output "api_endpoint" {
  description = "Base URL for the order processing API"
  value       = aws_apigatewayv2_api.orders_api.api_endpoint
}

# Display the intake Lambda function name.
output "intake_lambda_name" {
  description = "Name of the intake Lambda function"
  value       = aws_lambda_function.intake_lambda.function_name
}

# Display the worker Lambda function name.
output "worker_lambda_name" {
  description = "Name of the worker Lambda function"
  value       = aws_lambda_function.worker_lambda.function_name
}

# Display the main SQS queue URL.
output "order_queue_url" {
  description = "URL of the order processing queue"
  value       = aws_sqs_queue.order_queue.url
}

# Display the dead-letter queue URL.
output "dead_letter_queue_url" {
  description = "URL of the dead-letter queue"
  value       = aws_sqs_queue.order_dlq.url
}

# Display the DynamoDB table name.
output "orders_table_name" {
  description = "Name of the DynamoDB orders table"
  value       = aws_dynamodb_table.orders.name
}
