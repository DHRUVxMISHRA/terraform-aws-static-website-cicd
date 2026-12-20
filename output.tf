output "website_url" {
  description = "The URL of the static website"
  value       = "https://${aws_cloudfront_distribution.s3_distribution.domain_name}"
}

output "cloudfront_distribution_id" {
  description = "The ID of the cloudfront distribution"
  value       = aws_cloudfront_distribution.s3_distribution.id
}

output "s3_bucket_name" {
  description = "the name of the S3 bucket"
  value       = aws_s3_bucket.website.bucket

}

output "route53_nameservers" {
  description = "Route 53 nameservers for the domain"
  value       = aws_route53_zone.website.name_servers
}