output "customer_public_ip" {
  description = "Public IP of the Customer API"
  value       = aws_instance.customer.public_ip
}

output "customer_private_ip" {
  description = "Private IP of the Customer API"
  value       = aws_instance.customer.private_ip
}

output "account_private_ip" {
  description = "Private IP of the Account API"
  value       = aws_instance.account.private_ip
}

output "statement_private_ip" {
  description = "Private IP of the Statement API"
  value       = aws_instance.statement.private_ip
}
