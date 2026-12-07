# Import the required modules.
import json
import os
import uuid
import logging
import base64

from datetime import datetime, timezone

import boto3
from botocore.exceptions import ClientError


# Configure application logging.
logger = logging.getLogger()
logger.setLevel(logging.INFO)


# Initialize the SQS client.
sqs = boto3.client("sqs")


# Retrieve the queue URL configured by Terraform.
QUEUE_URL = os.environ["QUEUE_URL"]


# Construct a standardized HTTP response.
def respond(status_code, body):

    return {
        "statusCode": status_code,
        "headers": {
            "Content-Type": "application/json"
        },
        "body": json.dumps(body)
    }


# Validate incoming order information.
def validate_order(event):

    raw_body = event.get("body") or "{}"

    # Decode Base64-encoded API Gateway requests.
    if event.get("isBase64Encoded"):
        raw_body = base64.b64decode(raw_body).decode("utf-8")

    # Convert JSON into a Python dictionary.
    body = json.loads(raw_body)

    if not isinstance(body, dict):
        raise ValueError("Request body must be a JSON object.")

    # Validate the required fields.
    required_fields = [
        "customer_id",
        "product_id",
        "quantity"
    ]

    for field in required_fields:
        if field not in body:
            raise ValueError(f"{field} is required.")

    # Validate customer and product identifiers.
    for field in ["customer_id", "product_id"]:

        if not isinstance(body[field], str):
            raise ValueError(f"{field} must be text.")

        if not body[field].strip():
            raise ValueError(f"{field} cannot be empty.")

        if len(body[field]) > 100:
            raise ValueError(f"{field} is too long.")

    # Validate the requested quantity.
    quantity = body["quantity"]

    if type(quantity) is not int or quantity <= 0:
        raise ValueError("Quantity must be a positive integer.")

    if quantity > 10000:
        raise ValueError("Quantity exceeds the permitted maximum.")

    # Construct the validated order.
    return {
        "order_id": str(uuid.uuid4()),
        "customer_id": body["customer_id"].strip(),
        "product_id": body["product_id"].strip(),
        "quantity": quantity,
        "status": "PENDING",
        "created_at": datetime.now(timezone.utc).isoformat()
    }


# Main Lambda entry point.
def lambda_handler(event, context):

    try:

        # Validate and construct the order.
        order = validate_order(event)

        # Send the order to the SQS queue.
        response = sqs.send_message(
            QueueUrl=QUEUE_URL,
            MessageBody=json.dumps(order)
        )

        # Record the successful submission.
        logger.info(
            "Order %s submitted to SQS. Message ID: %s",
            order["order_id"],
            response["MessageId"]
        )

        # Confirm that the order was accepted.
        return respond(202, {
            "message": "Order accepted for processing.",
            "order_id": order["order_id"],
            "message_id": response["MessageId"],
            "status": "PENDING"
        })

    # Handle invalid client requests.
    except ValueError as error:

        return respond(400, {
            "message": str(error)
        })

    # Handle AWS service failures.
    except ClientError:

        logger.exception("Failed to submit order to SQS.")

        return respond(500, {
            "message": "Internal server error."
        })

    # Handle unexpected application failures.
    except Exception:

        logger.exception("Unexpected application error.")

        return respond(500, {
            "message": "Internal server error."
        })
