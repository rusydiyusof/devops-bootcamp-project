output "web_server_ip" {
  value = data.aws_eip.web_server_eip.public_ip
}

output "controller_server_private_ip" {
  value = aws_instance.controller_server_private.private_ip
}

output "monitoring_server_private_ip" {
  value = aws_instance.monitoring_server_private.private_ip
}

output "ssm_command_1" {
  value = "aws ssm start-session --target ${aws_instance.web_server.id}"
}

output "ssm_command_2" {
  value = "aws ssm start-session --target ${aws_instance.controller_server_private.id}"
}

output "ssm_command_3" {
  value = "aws ssm start-session --target ${aws_instance.monitoring_server_private.id}"
}