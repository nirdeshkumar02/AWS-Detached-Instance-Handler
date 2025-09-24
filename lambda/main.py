import boto3
import json
import os

def lambda_handler(event, context):
    """
    Publishes a notification with instance details and terminates an EC2 instance.
    """
    try:
        # The Step Functions state machine passes the instance_id in its payload
        instance_id = event['instance_id']
        ec2 = boto3.client('ec2')
        sns = boto3.client('sns')
        
        # Get detailed instance information
        print(f"Describing instance: {instance_id}")
        instance_info = ec2.describe_instances(InstanceIds=[instance_id])
        
        # Check if the instance was found before proceeding
        if not instance_info['Reservations']:
            print(f"Instance {instance_id} not found. It may have been terminated already.")
            return {
                'statusCode': 200,
                'body': json.dumps(f"Instance {instance_id} not found.")
            }
        
        instance = instance_info['Reservations'][0]['Instances'][0]
        
        public_ip = instance.get('PublicIpAddress', 'N/A')
        instance_type = instance.get('InstanceType', 'N/A')
        launch_time = instance.get('LaunchTime', 'N/A')
        tags = {tag['Key']: tag['Value'] for tag in instance.get('Tags', [])}
        
        message_subject = f"Scheduled EC2 Termination: {instance_id}"
        message_body = f"""
        Dear AWS User,

        This is an automated alert. The following EC2 instance, which was detached
        from its Auto Scaling Group, is now being terminated after a 7-day grace period.

        Instance Details:
        - Instance ID: {instance_id}
        - Public IP: {public_ip}
        - Instance Type: {instance_type}
        - Launch Time: {launch_time}
        - Tags: {json.dumps(tags, indent=2)}

        Termination will now proceed.

        Thank you,
        AWS Automation
        """
        
        # Publish the notification using the SNS_TOPIC_ARN environment variable
        sns_topic_arn = os.environ['SNS_TOPIC_ARN']
        sns.publish(
            TopicArn=sns_topic_arn,
            Message=message_body,
            Subject=message_subject
        )
        
        print(f"Notification sent for instance: {instance_id}")

        # Terminate the instance
        print(f"Initiating termination for instance: {instance_id}")
        ec2.terminate_instances(InstanceIds=[instance_id])
        
        print(f"Successfully initiated termination for instance: {instance_id}")
        return {
            'statusCode': 200,
            'body': json.dumps('Instance termination initiated and notification sent!')
        }
    except Exception as e:
        print(f"Error terminating instance or sending notification: {e}")
        return {
            'statusCode': 500,
            'body': json.dumps(f"Error: {e}")
        }