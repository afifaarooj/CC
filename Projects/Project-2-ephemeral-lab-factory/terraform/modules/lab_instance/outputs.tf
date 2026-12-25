output "instances" {
  value = {
    for key, server in aws_instance.lab : key => {
      id        = server.id
      public_ip = server.public_ip
      profile   = var.profile
      url       = var.app_port == 80 ? "http://${server.public_ip}/" : "http://${server.public_ip}:${var.app_port}/"
    }
  }
}
