# Import the required modules.
import json
import os
import logging

from datetime import datetime, timezone

import boto3
from botocore.exceptions import ClientError


# Configure application logging.
logger = logging.getLogger()
logger.setLevel(logging.INFO)


# Initialize the DynamoDB resource.
dynamodb = boto3.resource("dynamodb")


# Retrieve the table name configured by Terraform.
TABLE_NAME = os.environ["TABLE_NAME"]


# Connect to the orders table.
table = dynamodb.Table(TABLE_NAME)


# Validate the order received from SQS.
def validate_order(order):

    if not isinstance(order, dict):
        raise ValueError("Order must be a JSON object.")

    required_fields = [
        "order_id",
        "customer_id",
        "product_id",
        "quantity",
        "created_at"
    ]

    for field in required_fields:
        if field not in order:
            raise ValueError(f"{field} is required.")

    # Validate the order identifiers and timestamp.
    for field in [
        "order_id",
        "customer_id",
        "product_id",
        "created_at"
    ]:

        if not isinstance(order[field], str):
            raise ValueError(f"{field} must be text.")

        if not order[field].strip():
            raise ValueError(f"{field} cannot be empty.")

        if len(order[field]) > 100:
            raise ValueError(f"{field} is too long.")

    # Validate the order quantity.
    quantity = order["quantity"]

    if type(quantity) is not int or quantity <= 0:
        raise ValueError("Quantity must be a positive integer.")

    if quantity > 10000:
        raise ValueError("Quantity exceeds the permitted maximum.")


# Process an individual order.
def process_order(order):

    validate_order(order)

    # Construct the processed order record.
    item = {
        "order_id": order["order_id"],
        "customer_id": order["customer_id"],
        "product_id": order["product_id"],
        "quantity": order["quantity"],
        "created_at": order["created_at"],
        "status": "PROCESSED",
        "processed_at": datetime.now(timezone.utc).isoformat()
    }

    try:

        # Store the order only if it does not already exist.
        table.put_item(
            Item=item,
            ConditionExpression="attribute_not_exists(order_id)"
        )

        logger.info(
            "Order %s processed successfully.",
            order["order_id"]
        )

    except ClientError as error:

        # Treat duplicate message deliveries as successful.
        if (
            error.response["Error"]["Code"]
            == "ConditionalCheckFailedException"
        ):

            logger.info(
                "Duplicate order %s ignored.",
                order["order_id"]
            )

            return

        # Propagate other AWS service errors.
        raise


# Main Lambda entry point.
def lambda_handler(event, context):

    # Retrieve the batch of SQS messages.
    records = event.get("Records", [])

    # Track messages that fail processing.
    batch_item_failures = []

    logger.info(
        "Received %s SQS records.",
        len(records)
    )

    # Process each message independently.
    for record in records:

        message_id = record["messageId"]

        try:

            # Deserialize the SQS message body.
            order = json.loads(record["body"])

            # Process the individual order.
            process_order(order)

        except Exception:

            logger.exception(
                "Failed to process message %s.",
                message_id
            )

            # Identify the failed message for retry.
            batch_item_failures.append({
                "itemIdentifier": message_id
            })

    # Report only the messages that failed.
    return {
        "batchItemFailures": batch_item_failures
    }
