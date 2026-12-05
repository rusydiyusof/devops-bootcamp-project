resource "local_file" "inventory" {
  filename        = "${path.module}/../ansible/inventory.ini"
  file_permission = "0644"
  content = templatefile("${path.module}/inventory.ini.tftpl", {
    web_ip        = aws_instance.web_server.private_ip
    monitoring_ip = aws_instance.monitoring_server_private.private_ip
  })
}
