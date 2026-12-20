resource "aws_acm_certificate" "website"{
    provider = aws.us-east-1

    domain_name = "dhruvmishra.co.in"

    subject_alternative_names = [
        "www.dhruvmishra.co.in"
    ]

    validation_method = "DNS"

    lifecycle {
      create_before_destroy = true
    }

}

resource "aws_route53_record" "cert_validation" {

 for_each = {
    for dvo in aws_acm_certificate.website.domain_validation_options :
    dvo.domain_name => {
        name = dvo.resource_record_name
        type = dvo.resource_record_type
        record = dvo.resource_record_value

    }
 }

 zone_id = aws_route53_zone.website.zone_id

 name = each.value.name
 type = each.value.type
 records = [each.value.record]
 ttl = 60
}

resource "aws_acm_certificate_validation" "website" {
  
  provider = aws.us-east-1

  certificate_arn = aws_acm_certificate.website.arn

  validation_record_fqdns = [
    for record in aws_route53_record.cert_validation :
    record.fqdn
  ]
}