# Create the main SQS queue for incoming orders.
resource "aws_sqs_queue" "order_queue" {

  name = "order-processing-queue"

  # Hide received messages for 90 seconds while
  # the worker Lambda processes them.
  visibility_timeout_seconds = 90

  # Retain unprocessed messages for four days.
  message_retention_seconds = 345600

  # Enable SQS-managed server-side encryption.
  sqs_managed_sse_enabled = true
}

# Create a dead-letter queue for failed orders.
resource "aws_sqs_queue" "order_dlq" {

  name = "order-dlq-queue"

  # Retain failed messages for 14 days.
  message_retention_seconds = 1209600

  # Encrypt failed messages at rest.
  sqs_managed_sse_enabled = true
}

# Attach the redrive policy to the main queue.
resource "aws_sqs_queue_redrive_policy" "order_queue_rp" {

  # Identify the queue receiving incoming orders.
  queue_url = aws_sqs_queue.order_queue.id

  # Configure automatic failure handling.
  redrive_policy = jsonencode({

    # Identify the destination for failed messages.
    deadLetterTargetArn = aws_sqs_queue.order_dlq.arn

    # Move repeatedly unsuccessful messages to the DLQ.
    maxReceiveCount = 4
  })
}
