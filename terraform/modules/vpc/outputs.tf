output "vpc_id" {
  value = aws_vpc.this.id
}

output "vpc_cidr" {
  value = aws_vpc.this.cidr_block
}

output "igw_id" {
  value = aws_internet_gateway.this.id
}

output "public_subnet_ids_by_az_key" {
  value = { for k, s in aws_subnet.public : k => s.id }
}

output "public_subnet_ids" {
  value = [for k in sort(keys(aws_subnet.public)) : aws_subnet.public[k].id]
}

output "private_subnet_ids_by_az_key" {
  value = { for k, s in aws_subnet.private : k => s.id }
}

output "private_subnet_ids" {
  value = [for k in sort(keys(aws_subnet.private)) : aws_subnet.private[k].id]
}

output "private_subnet_cidrs" {
  value = [for k in sort(keys(aws_subnet.private)) : aws_subnet.private[k].cidr_block]
}

output "private_route_table_ids_by_az_key" {
  value = { for k, rt in aws_route_table.private : k => rt.id }
}

output "private_route_table_arns_by_az_key" {
  value = { for k, rt in aws_route_table.private : k => rt.arn }
}
