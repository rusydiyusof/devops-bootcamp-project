data "aws_ami" "my_ami" {
  most_recent = true
  owners      = ["099720109477"]

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }
}

data "aws_iam_instance_profile" "my_ssm_profile" {
  name = "EC2-SSM-Role"
}

resource "aws_instance" "web_server" {
  ami                    = data.aws_ami.my_ami.id
  instance_type          = "t3.micro"
  subnet_id              = aws_subnet.devops_public_subnet.id
  private_ip             = "10.0.0.5"

  vpc_security_group_ids = [aws_security_group.devops_public_sg.id]
  iam_instance_profile   = data.aws_iam_instance_profile.my_ssm_profile.name

  tags = {
    Name = "web-server"
  }
}

resource "aws_instance" "controller_server_private" {
  ami                         = data.aws_ami.my_ami.id
  instance_type               = "t3.micro"
  subnet_id                   = aws_subnet.devops_private_subnet.id
  private_ip                  = "10.0.0.135"

  vpc_security_group_ids      = [aws_security_group.devops_private_sg.id]
  iam_instance_profile        = data.aws_iam_instance_profile.my_ssm_profile.name
  associate_public_ip_address = false

  tags = {
    Name = "controller-server-private"
  }
}

resource "aws_instance" "monitoring_server_private" {
  ami                         = data.aws_ami.my_ami.id
  instance_type               = "t3.micro"
  subnet_id                   = aws_subnet.devops_private_subnet.id
  private_ip                  = "10.0.0.136"

  vpc_security_group_ids      = [aws_security_group.devops_private_sg.id]
  iam_instance_profile        = data.aws_iam_instance_profile.my_ssm_profile.name
  associate_public_ip_address = false

  tags = {
    Name = "monitoring-server-private"
  }
}