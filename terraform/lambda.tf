# ==========================================
# INTAKE LAMBDA
# ==========================================

# Package the intake Python application into a ZIP file.
data "archive_file" "intake_lambda_code" {

  type        = "zip"
  source_file = "${path.module}/../lambda/intake/app.py"
  output_path = "${path.module}/../lambda/intake/intake_lambda.zip"
}

# Create the intake Lambda function.
resource "aws_lambda_function" "intake_lambda" {

  function_name = "order-intake-lambda"

  # Assign the intake execution role.
  role = aws_iam_role.intake_lambda_role.arn

  # Define the runtime and application entry point.
  runtime = "python3.12"
  handler = "app.lambda_handler"

  # Allocate memory and maximum execution time.
  memory_size = 256
  timeout     = 15

  # Identify the deployment package.
  filename = data.archive_file.intake_lambda_code.output_path

  # Detect changes to the application source code.
  source_code_hash = data.archive_file.intake_lambda_code.output_base64sha256

  # Pass the SQS queue URL to the Python application.
  environment {
    variables = {
      QUEUE_URL = aws_sqs_queue.order_queue.url
    }
  }

  # Ensure permissions exist before creating the function.
  depends_on = [
    aws_iam_role_policy.intake_lambda_policy
  ]
}


# ==========================================
# WORKER LAMBDA
# ==========================================

# Package the worker Python application into a ZIP file.
data "archive_file" "worker_lambda_code" {

  type        = "zip"
  source_file = "${path.module}/../lambda/worker/app.py"
  output_path = "${path.module}/../lambda/worker/worker_lambda.zip"
}

# Create the worker Lambda function.
resource "aws_lambda_function" "worker_lambda" {

  function_name = "order-worker-lambda"

  # Assign the worker execution role.
  role = aws_iam_role.worker_lambda_role.arn

  # Define the runtime and application entry point.
  runtime = "python3.12"
  handler = "app.lambda_handler"

  # Allocate memory and maximum execution time.
  memory_size = 256
  timeout     = 15

  # Identify the deployment package.
  filename = data.archive_file.worker_lambda_code.output_path

  # Detect changes to the application source code.
  source_code_hash = data.archive_file.worker_lambda_code.output_base64sha256

  # Pass the DynamoDB table name to the application.
  environment {
    variables = {
      TABLE_NAME = aws_dynamodb_table.orders.name
    }
  }

  # Ensure permissions exist before creating the function.
  depends_on = [
    aws_iam_role_policy.worker_lambda_policy
  ]
}


# ==========================================
# SQS EVENT SOURCE MAPPING
# ==========================================

# Connect the SQS queue to the worker Lambda.
resource "aws_lambda_event_source_mapping" "sqs_to_worker" {

  # Identify the queue Lambda will poll.
  event_source_arn = aws_sqs_queue.order_queue.arn

  # Identify the function that processes messages.
  function_name = aws_lambda_function.worker_lambda.arn

  # Process up to 10 messages per invocation.
  batch_size = 10

  # Do not configure an additional batching window.
  maximum_batching_window_in_seconds = 0

  # Allow individual failed messages to be retried.
  function_response_types = ["ReportBatchItemFailures"]

  # Enable automatic message consumption.
  enabled = true

  # Ensure permissions and failure handling are configured.
  depends_on = [
    aws_iam_role_policy.worker_lambda_policy,
    aws_sqs_queue_redrive_policy.order_queue_rp
  ]
}
