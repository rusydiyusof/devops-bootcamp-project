resource "aws_eip" "web_server_eip" {
  domain = "vpc"
  tags = {
    Name = "web-server-eip"
  }
}
