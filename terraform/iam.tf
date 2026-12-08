data "aws_iam_policy_document" "ec2_assume_role" {
  statement {
    effect = "Allow"

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }

    actions = ["sts:AssumeRole"]
  }
}

# web server role
resource "aws_iam_role" "web_ssm_role" {
  name               = "web-ssm-role"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume_role.json

  tags = { Name = "web-ssm-role" }
}

resource "aws_iam_role_policy_attachment" "web_ssm_core" {
  role       = aws_iam_role.web_ssm_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "web_ssm_profile" {
  name = "web-ssm-profile"
  role = aws_iam_role.web_ssm_role.name
}

resource "aws_iam_role_policy_attachment" "web_ecr_read" {
  role       = aws_iam_role.web_ssm_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
}


# controller server role
resource "aws_iam_role" "controller_ssm_role" {
  name               = "controller-ssm-role"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume_role.json

  tags = { Name = "controller-ssm-role" }
}

resource "aws_iam_role_policy_attachment" "controller_ssm_core" {
  role       = aws_iam_role.controller_ssm_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "controller_ssm_profile" {
  name = "controller-ssm-profile"
  role = aws_iam_role.controller_ssm_role.name
}

# monitoring server role
resource "aws_iam_role" "monitoring_ssm_role" {
  name               = "monitoring-ssm-role"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume_role.json

  tags = { Name = "monitoring-ssm-role" }
}

resource "aws_iam_role_policy_attachment" "monitoring_ssm_core" {
  role       = aws_iam_role.monitoring_ssm_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "monitoring_ssm_profile" {
  name = "monitoring-ssm-profile"
  role = aws_iam_role.monitoring_ssm_role.name
}

resource "aws_iam_role_policy" "controller_ssm_parameter_access" {
  name = "controller-ssm-parameter-access"
  role = aws_iam_role.controller_ssm_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = "ssm:GetParameter"
        Resource = [
          "arn:aws:ssm:ap-southeast-1:${data.aws_caller_identity.my_account.account_id}:parameter/devops-bootcamp/controller-ssh-key",
          "arn:aws:ssm:ap-southeast-1:${data.aws_caller_identity.my_account.account_id}:parameter/devops-bootcamp/tunnel-token"
        ]
      }
    ]
  })
}
