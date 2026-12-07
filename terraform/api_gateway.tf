# Create the HTTP API for order submission.
resource "aws_apigatewayv2_api" "orders_api" {

  name          = "order-processing-api"
  protocol_type = "HTTP"
}


# Connect API Gateway to the intake Lambda.
resource "aws_apigatewayv2_integration" "intake_lambda_integration" {

  # Identify the API associated with this integration.
  api_id = aws_apigatewayv2_api.orders_api.id

  # Forward requests directly to the Lambda function.
  integration_type = "AWS_PROXY"

  description = "Intake Lambda integration"

  # Identify the Lambda invocation endpoint.
  integration_uri = aws_lambda_function.intake_lambda.invoke_arn

  # Use POST to invoke the Lambda service.
  integration_method = "POST"

  # Use the HTTP API version 2.0 event structure.
  payload_format_version = "2.0"
}


# Route incoming order submissions to the intake Lambda.
resource "aws_apigatewayv2_route" "example" {

  api_id = aws_apigatewayv2_api.orders_api.id

  # Accept POST requests at the /orders endpoint.
  route_key = "POST /orders"

  # Forward requests to the Lambda integration.
  target = "integrations/${aws_apigatewayv2_integration.intake_lambda_integration.id}"

  # Require authenticated and authorized AWS callers.
  authorization_type = "AWS_IAM"
}


# Deploy the HTTP API using the default stage.
resource "aws_apigatewayv2_stage" "api_stage" {

  api_id = aws_apigatewayv2_api.orders_api.id

  # Use the default stage without a URL stage prefix.
  name = "$default"

  # Automatically deploy API configuration changes.
  auto_deploy = true

  # Configure request throttling.
  default_route_settings {

    # Allow short bursts of up to five requests.
    throttling_burst_limit = 5

    # Set a sustained rate of two requests per second.
    throttling_rate_limit = 2
  }
}
