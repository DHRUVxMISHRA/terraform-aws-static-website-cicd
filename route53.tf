resource "aws_route53_zone" "website" {
  name = "dhruvmishra.co.in"
}


# Root domain - IPv4
resource "aws_route53_record" "website_a" {
  zone_id = aws_route53_zone.website.zone_id
  name    = "dhruvmishra.co.in"
  type    = "A"

  alias {
    name                   = aws_cloudfront_distribution.s3_distribution.domain_name
    zone_id                = aws_cloudfront_distribution.s3_distribution.hosted_zone_id
    evaluate_target_health = false
  }

}

# WWW domain - IPv4
resource "aws_route53_record" "www_a" {
  zone_id = aws_route53_zone.website.zone_id
  name    = "www.dhruvmishra.co.in"
  type    = "A"

  alias {
    name                   = aws_cloudfront_distribution.s3_distribution.domain_name
    zone_id                = aws_cloudfront_distribution.s3_distribution.hosted_zone_id
    evaluate_target_health = false
  }
}

# Root domain - IPv6
resource "aws_route53_record" "website_aaaa" {
  zone_id = aws_route53_zone.website.zone_id
  name    = "dhruvmishra.co.in"
  type    = "AAAA"

  alias {
    name                   = aws_cloudfront_distribution.s3_distribution.domain_name
    zone_id                = aws_cloudfront_distribution.s3_distribution.hosted_zone_id
    evaluate_target_health = false
  }

}

# WWW domain - IPv6
resource "aws_route53_record" "www_aaaa" {
  zone_id = aws_route53_zone.website.zone_id
  name    = "www.dhruvmishra.co.in"
  type    = "AAAA"

  alias {
    name                   = aws_cloudfront_distribution.s3_distribution.domain_name
    zone_id                = aws_cloudfront_distribution.s3_distribution.hosted_zone_id
    evaluate_target_health = false
  }

}