# Allow API Gateway to invoke the intake Lambda.
resource "aws_lambda_permission" "api_gateway_to_intake" {

  statement_id  = "AllowAPIGatewayInvokeIntake"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.intake_lambda.arn
  principal     = "apigateway.amazonaws.com"

  # Restrict invocation to the order submission route.
  source_arn = "${aws_apigatewayv2_api.orders_api.execution_arn}/*/POST/orders"
}


# ==========================================
# INTAKE LAMBDA EXECUTION ROLE
# ==========================================

# Create the execution role for the intake Lambda.
resource "aws_iam_role" "intake_lambda_role" {

  name = "cloud-project-intake-lambda-role"

  # Trust policy: allow Lambda to assume this role.
  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Effect = "Allow"

        Principal = {
          Service = "lambda.amazonaws.com"
        }

        Action = "sts:AssumeRole"
      }
    ]
  })
}


# Define permissions directly within the intake role.
resource "aws_iam_role_policy" "intake_lambda_policy" {

  name = "intake-lambda-policy"

  # Associate the inline policy with the execution role.
  role = aws_iam_role.intake_lambda_role.name

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [

      # Allow the intake Lambda to write CloudWatch logs.
      {
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]

        Effect   = "Allow"
        Resource = "*"
      },

      # Allow the intake Lambda to submit orders to SQS.
      {
        Action = [
          "sqs:SendMessage"
        ]

        Effect   = "Allow"
        Resource = aws_sqs_queue.order_queue.arn
      }
    ]
  })
}


# ==========================================
# WORKER LAMBDA EXECUTION ROLE
# ==========================================

# Create the execution role for the worker Lambda.
resource "aws_iam_role" "worker_lambda_role" {

  name = "cloud-project-worker-lambda-role"

  # Trust policy: allow Lambda to assume this role.
  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Effect = "Allow"

        Principal = {
          Service = "lambda.amazonaws.com"
        }

        Action = "sts:AssumeRole"
      }
    ]
  })
}


# Define permissions directly within the worker role.
resource "aws_iam_role_policy" "worker_lambda_policy" {

  name = "worker-lambda-policy"

  # Associate the inline policy with the execution role.
  role = aws_iam_role.worker_lambda_role.name

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [

      # Allow the worker Lambda to write CloudWatch logs.
      {
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]

        Effect   = "Allow"
        Resource = "*"
      },

      # Allow Lambda's event source mapping to consume
      # and remove successfully processed SQS messages.
      {
        Action = [
          "sqs:ReceiveMessage",
          "sqs:DeleteMessage",
          "sqs:GetQueueAttributes"
        ]

        Effect   = "Allow"
        Resource = aws_sqs_queue.order_queue.arn
      },

      # Allow the worker to persist processed orders.
      {
        Action = [
          "dynamodb:PutItem"
        ]

        Effect   = "Allow"
        Resource = aws_dynamodb_table.orders.arn
      }
    ]
  })
}
