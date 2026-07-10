import os
import boto3
# 'os' allows Python to read environment variables set outside the code.
# 'boto3' is the official AWS SDK (Software Development Kit) for Python.
# It lets Python scripts talk directly to the AWS API to create, modify, or delete resources.

# This is the "entry point" function that AWS Lambda automatically runs whenever a new event triggers it.
def lambda_handler(event, context):
    # Initialize the EC2 client connection
    
    ec2_client = boto3.client('ec2')

    # Attempt to extract the compromised instance ID from the alert data
    try:
        instance_id = event['detail']['resource']['instanceDetails']['instanceId']
        print(f"ALERT: Malicious activity detected on EC2 Instance: {instance_id}")
    except KeyError:
        print("ERROR: Could not find an EC2 Instance ID inside the incoming alert event structure.")
        return

    # Grab the Security Group target ID from the environment configurations
    security_group_id = os.environ['VULNERABLE_SG_ID']
    print(f"CONTAINMENT INITIATED: Locking down Security Group {security_group_id}")
    
    # Revoke the wide-open inbound firewall rule
    try:
        response = ec2_client.revoke_security_group_ingress(
            GroupId=security_group_id,
            IpPermissions=[
                {
                    'IpProtocol': 'tcp',
                    'FromPort': 22,
                    'ToPort': 22,
                    'IpRanges': [{'CidrIp': '0.0.0.0/0'}]
                }
            ]
        )
        print("CONTAINMENT SUCCESSFUL: Port 22 has been blocked globally.")
    except Exception as e:
        print(f"CONTAINMENT FAILED: Error executing firewall rule revocation: {str(e)}")
        
    return {
        'statusCode': 200,
        'body': 'Incident Response workflow completed.'
    }