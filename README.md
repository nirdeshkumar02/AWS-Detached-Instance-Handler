# AWS Detached Instance Handler

## 📝 Problem Statement

In dynamic cloud environments, instances are often detached from their Auto Scaling Groups (ASGs) for maintenance, troubleshooting, or manual testing. A common issue arises when these detached instances are forgotten, leading to **resource sprawl**, increased **operational overhead**, and **unnecessary costs**. The lack of a built-in, automated cleanup mechanism for such instances often results in them running indefinitely, consuming resources without a purpose.

## ✅ Solution

The **AWS Detached Instance Handler** is a cloud automation solution designed to manage the lifecycle of Amazon EC2 instances that have been manually or programmatically detached from their Auto Scaling Groups (ASGs). This Project is a robust, serverless, and event-driven automation designed to solve this exact problem. It provides a structured and transparent workflow to manage the entire lifecycle of detached instances, ensuring they are safely and automatically decommissioned.

The solution addresses the problem by:

  * **Preventing Cost Leakage:** It automates the termination of forgotten instances, directly reducing cloud costs associated with idle resources.
  * **Maintaining Cloud Hygiene:** It enforces a policy that prevents resource sprawl, keeping the AWS environment clean and well-managed.
  * **Ensuring Transparency:** By incorporating a delayed termination and email notification system, it provides a grace period for teams to perform any final checks on an instance before it's deleted, preventing accidental data loss.

## 🚀 How It Works

The automation follows a well-defined workflow, orchestrated by AWS Step Functions, that provides a grace period before instance termination and sends a final notification.

1.  **Event-Driven Triggering:** The automation is initiated by a generic **Amazon EventBridge** rule that listens for `EC2_INSTANCE_TERMINATING` events with a `DETACHED` status from any Auto Scaling Group in the AWS account.

2.  **Delayed Decommissioning:** When an event is detected, an **AWS Step Functions** state machine is triggered. The workflow begins with a configurable `Wait` state, providing a grace period (default: 7 days) before proceeding with the termination. This delay allows for any necessary manual intervention or data retrieval.

3.  **Notified Termination:** After the wait period, the Step Functions workflow invokes an **AWS Lambda function**. This function first uses the EC2 API to gather instance details (like public IP and tags) and then sends a detailed notification to a designated email address via an **Amazon SNS Topic**. Finally, it issues the termination command for the instance.

This structured approach ensures that all instance cleanups are transparent, controlled, and auditable.

## 📦 Project Structure

The project uses a modular Terraform structure for a professional and scalable deployment.

```
.
├── modules/
│   └── delayed_terminator/ # Core logic (Lambda, SFN, SNS, IAM)
├── lambda/                 # Lambda function code
│   └── main.py
├── main.tf                 # Main Terraform file
├── variables.tf            # Root-level variables
└── outputs.tf              # Root-level outputs
```

## 📋 Prerequisites

  * **Terraform:** Ensure Terraform is installed and configured for your AWS account.
  * **AWS CLI:** The AWS CLI should be configured with credentials that have permissions to create and manage the necessary AWS services (IAM, Lambda, Step Functions, EventBridge, SNS, EC2).
  * **Email Confirmation:** After applying the Terraform plan, you must confirm the SNS email subscription to receive notifications.

## 🛠️ Usage

1.  **Clone the Repository:**

    ```sh
    git clone <repository_url>
    cd <repository_name>
    ```

2.  **Customize Variables:**
    Open `variables.tf` and provide a value for `notification_email`. You can also customize `wait_seconds` or `project_name` as needed.

3.  **Initialize Terraform:**

    ```sh
    terraform init
    ```

    This command downloads the required provider plugins and module.

4.  **Review the Plan:**

    ```sh
    terraform plan
    ```

    This shows a preview of the resources that will be created.

5.  **Apply the Configuration:**

    ```sh
    terraform apply
    ```

    Type `yes` to confirm the deployment. After the deployment is complete, you will receive a subscription confirmation email from AWS SNS.

## 🧹 Cleanup

To remove all the resources created by this project, run the following command:

```sh
terraform destroy
```