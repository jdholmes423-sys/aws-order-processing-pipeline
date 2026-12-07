
# AWS Serverless Order Processing Pipeline

## Overview

A serverless, event-driven order processing pipeline built on AWS using Python and Terraform.

The architecture decouples order submission from backend processing through Amazon SQS, allowing orders to be accepted asynchronously while supporting duplicate-message protection, failure isolation, and centralized logging.

## Architecture

```mermaid
flowchart TD
    A[Client] --> B[Amazon API Gateway]
    B --> C[Order Intake Lambda]
    C --> D[Amazon SQS Order Queue]
    D --> E[Order Worker Lambda]
    E --> F[Amazon DynamoDB]
    D -->|Receive limit exceeded| G[Dead-Letter Queue]
    C --> H[Amazon CloudWatch]
    E --> H
    I[AWS IAM] -. Permissions .-> C
    I -. Permissions .-> E
```

## Technologies

| Technology | Purpose |
|---|---|
| Amazon API Gateway | HTTP API entry point |
| AWS Lambda | Serverless application processing |
| Amazon SQS | Asynchronous message delivery |
| Amazon DynamoDB | Persistent order storage |
| Amazon CloudWatch | Application logging |
| AWS IAM | Access control |
| Terraform | Infrastructure as Code |
| Python 3.12 | Application development |
| AWS CLI | Deployment verification and testing |
| Git and GitHub | Version control |

## Key Features

- Event-driven serverless architecture
- Asynchronous order processing
- Request and message validation
- Automatically generated UUID order identifiers
- UTC creation and processing timestamps
- Worker-level idempotency
- Duplicate-message protection
- Dead-letter queue failure isolation
- Centralized application logging
- IAM execution roles
- Reproducible infrastructure deployment

## Processing Workflow

1. A client submits an order.
2. The intake Lambda validates the request.
3. A unique order identifier is generated.
4. The order is submitted to Amazon SQS.
5. The intake function returns a 202 Accepted response.
6. The worker Lambda consumes the queued message.
7. The order is stored in DynamoDB with a PROCESSED status.
8. Duplicate order messages are ignored.
9. Repeatedly failing messages are isolated in the dead-letter queue.

## Example Order Request

```json
{
  "customer_id": "customer-001",
  "product_id": "laptop-001",
  "quantity": 2
}
```

## Reliability and Fault Tolerance

### Idempotency

Amazon SQS standard queues support at-least-once delivery.

The worker implements duplicate-message protection to prevent an existing order from being overwritten when the same order message is delivered again.

This behavior was verified by comparing the original DynamoDB record against the record retrieved after duplicate-message processing.

### Dead-Letter Queue

The primary SQS queue uses the following configuration:

| Configuration | Value |
|---|---|
| Visibility timeout | 90 seconds |
| Maximum receive count | 4 |
| Queue type | Standard |
| Failure destination | Dead-letter queue |

A malformed message was intentionally submitted to the primary queue to verify validation, failure logging, and dead-letter queue isolation.

## Repository Structure

```text
aws-order-processing-pipeline/
├── .gitignore
├── README.md
├── images/
├── lambda/
│   ├── intake/
│   │   └── app.py
│   └── worker/
│       └── app.py
└── terraform/
    ├── .terraform.lock.hcl
    ├── api_gateway.tf
    ├── dynamodb.tf
    ├── iam.tf
    ├── lambda.tf
    ├── outputs.tf
    ├── provider.tf
    ├── sqs.tf
    └── versions.tf
```

## Deployment

### Prerequisites

- AWS account
- AWS CLI
- Terraform
- Appropriate AWS IAM permissions
- Python 3.12

### Provision Infrastructure

```bash
cd terraform

terraform init
terraform fmt -check
terraform validate
terraform plan
terraform apply
```

## Testing and Validation

Testing was performed against live AWS infrastructure in the us-east-1 region on December 7, 2026.

| Test | Result |
|---|---|
| Terraform deployment | PASS |
| Missing required request fields | PASS |
| Direct intake Lambda invocation | PASS |
| SQS message submission | PASS |
| Asynchronous worker processing | PASS |
| DynamoDB order persistence | PASS |
| Duplicate-message detection | PASS |
| Original record preservation | PASS |
| Worker failure logging | PASS |
| Dead-letter queue isolation | PASS |
| Authenticated API Gateway invocation | Not verified |

## Performance Observation

A successfully processed test order produced the following timestamps:

- Created: 16:42:14.088438 UTC
- Processed: 16:42:14.951980 UTC
- Observed processing interval: approximately 864 milliseconds

This represents a single test observation rather than a formal performance benchmark.

## Deployment Evidence

### Terraform Outputs

![Terraform outputs](images/Terraform-outputs.png)

### Order Acceptance

![Order accepted](images/order-accepted.png)

### Processed DynamoDB Order

![Processed order](images/dynamodb-processed-order.png)

### CloudWatch Worker Logs

![Worker logs](images/cloudwatch-worker-logs.png)

### Duplicate Message Detection

![Duplicate message logs](images/duplicate-order-logs.png)

### Idempotency Verification

![Idempotency test](images/idempotency-test.png)

### Worker Failure Logging

![Worker failure logs](images/worker-failure-logs.png)

### Dead-Letter Queue Verification

![Dead-letter queue](images/dead-letter-queue.png)

## Security Considerations

- IAM execution roles separate application permissions.
- Incoming order data is validated before processing.
- Terraform state and generated deployment artifacts are excluded from version control.
- Unexpected application errors return generic error responses.
- Application failures are recorded in CloudWatch.

## Known Limitations

API Gateway infrastructure was provisioned, but authenticated HTTP endpoint invocation could not be verified due to limitations in the available AWS sandbox permissions.

The intake Lambda was instead invoked directly through the AWS CLI, successfully validating the downstream Lambda, SQS, DynamoDB, and CloudWatch processing workflow.

Worker idempotency protects against repeated delivery of the same order identifier. Client-side request idempotency is outside the current implementation.

## Future Enhancements

- Authenticated API Gateway integration testing
- Automated unit and integration tests
- Client-provided idempotency keys
- CloudWatch alarms and SNS notifications
- CI/CD deployment automation
- Load testing
- Distributed tracing
- Reusable Terraform modules

## Infrastructure Cleanup

To remove the deployed infrastructure:

```bash
cd terraform
terraform destroy
```

Review any remaining CloudWatch log groups after infrastructure destruction.

## Project Status

- Infrastructure implemented and deployed
- Core asynchronous processing workflow validated
- Duplicate-message protection verified
- Automatic retry behavior verified
- Dead-letter queue behavior verified
- Authenticated HTTP endpoint testing not performed
- All 16 Terraform-managed resources destroyed
- Remaining CloudWatch log groups removed
- Post-destruction AWS cleanup verified

**Final Status:** Successfully deployed, functionally tested, and decommissioned.

## Author

AWS Certified Solutions Architect – Associate

Cloud Engineering Portfolio | Project 3
