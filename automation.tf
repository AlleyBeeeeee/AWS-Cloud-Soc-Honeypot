# ******************************************************************************
# SECTION 1: PACKAGING THE PYTHON SCRIPT
# ******************************************************************************

data "archive_file" "lambda_zip" {
  type        = "zip"
  source_file = "${path.module}/lambda_function.py"
  output_path = "${path.module}/lambda_function.zip"
}

# ******************************************************************************
# SECTION 2: ACCESS MANAGEMENT (IAM ROLE FOR LAMBDA)
# ******************************************************************************

resource "aws_iam_role" "lambda_ir_role" {
  name = "soc-lambda-incident-response-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action    = "sts:AssumeRole"
        Effect    = "Allow"
        Principal = { Service = "lambda.amazonaws.com" }
      }
    ]
  })
}

resource "aws_iam_role_policy" "lambda_ec2_policy" {
  name = "soc-lambda-ec2-modification-policy"
  role = aws_iam_role.lambda_ir_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "*"
      },
      {
        Effect   = "Allow"
        Action   = [
          "ec2:RevokeSecurityGroupIngress",
          "ec2:DescribeSecurityGroups"
        ]
        Resource = "*"
      }
    ]
  })
}

# ******************************************************************************
# SECTION 3: THE SERVERLESS FUNCTION DEPLOYMENT
# ******************************************************************************

resource "aws_lambda_function" "ir_lambda" {
  filename         = data.archive_file.lambda_zip.output_path
  function_name    = "SOC-Automated-Incident-Responder"
  role             = aws_iam_role.lambda_ir_role.arn
  handler          = "lambda_function.lambda_handler"
  runtime          = "python3.11"

  environment {
    variables = {
      VULNERABLE_SG_ID = aws_security_group.vulnerable_sg.id
    }
  }
}

# ******************************************************************************
# SECTION 4: THE ALERT CATCHER (AMAZON EVENTBRIDGE ROUTER) (TEMPORARILY DISABLED)
# ******************************************************************************

# resource "aws_cloudwatch_event_rule" "guardduty_trigger" {
#   name        = "capture-guardduty-ssh-bruteforce"
#   description = "Triggers when GuardDuty spots an SSH brute force or unauthorized penetration test attempt."
# 
#   event_pattern = jsonencode({
#     source      = ["aws.guardduty"]
#     detail-type = ["GuardDuty Finding"]
#     detail = {
#       type = [
#         "UnauthorizedAccess:EC2/SSHBruteForce",
#         "Recon:EC2/Portscan"
#       ]
#     }
#   })
# }
# 
# resource "aws_cloudwatch_event_target" "send_to_lambda" {
#   rule      = aws_cloudwatch_event_rule.guardduty_trigger.name
#   target_id = "SendToIncidentResponseLambda"
#   arn       = aws_lambda_function.ir_lambda.arn
# }

resource "aws_lambda_permission" "allow_eventbridge" {
  statement_id  = "AllowExecutionFromEventBridge"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.ir_lambda.function_name
  principal     = "events.amazonaws.com"
  # Commented out this single source tracking line since the rule doesn't exist yet
  # source_arn    = aws_cloudwatch_event_rule.guardduty_trigger.arn
}