output "nat_instance_id" {
  value = aws_instance.nat.id
}

output "private_ip" {
  value = aws_instance.nat.private_ip
}

output "public_ip" {
  value = aws_eip.nat_eip.public_ip
}

output "primary_network_interface_id" {
  value = aws_instance.nat.primary_network_interface_id
}
