resource aws_s3_bucket "first_bucket" {
bucket = var.bucket_name
}

resource "aws_s3_bucket_public_access_block" "block" {
  bucket = aws_s3_bucket.first_bucket.id

# making the bucket private but by default it can be private also
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_cloudfront_origin_access_control" "oac" {
  name                              = "project-oac"
  description                       = "Example Policy"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}



resource "aws_s3_bucket_policy" "allow_cf" {
#implicit dependency
  bucket = aws_s3_bucket.first_bucket.id

#explicit dependency
  depends_on = [ aws_s3_bucket_public_access_block.block ]

  policy = jsonencode({
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "AllowCloudFront",
      "Effect": "Allow",
      "Principal": {
        "AWS": "cloudfront.amazonaws.com"
      },
      "Action": [
        "s3:GetObject",
        "s3:ListBucket",
      ],
      "Resource": "${aws_s3_bucket.first_bucket.arn}/*"
      Condition = {
        StringEquals = {
            "AWS:SourceArn" = aws_cloudfront_distribution.s3_distribution.arn
        }
      }
    }
  ]
})
}

