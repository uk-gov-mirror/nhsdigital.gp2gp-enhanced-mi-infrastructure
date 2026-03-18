resource "aws_dynamodb_table" "mi_api_gp_ods" {
  name                        = "${var.environment}_mi_enrichment_practice_ods"
  billing_mode                = "PAY_PER_REQUEST"
  deletion_protection_enabled = true

  hash_key = "PracticeOdsCode"

  attribute {
    name = "PracticeOdsCode"
    type = "S"
  }

  tags = {
    Name        = "mi_enrichment_practice_ods"
    Environment = var.environment
  }

  import_table {
    input_format           = "CSV"
    input_compression_type = "NONE"
    s3_bucket_source {
      bucket     = aws_s3_bucket.ods_csv_files.id
      key_prefix = aws_s3_object.initial_gp_ods_csv.key
    }
    input_format_options {
      csv {
        delimiter = ","
      }
    }
  }
}

resource "aws_iam_policy" "dynamodb_policy_ods_enrichment_lambda" {
  name = "dynamodb_${aws_dynamodb_table.mi_api_gp_ods.name}_enrichment_lambda_policy"
  path = "/"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        "Effect" : "Allow",
        "Action" : [
          "dynamodb:GetItem",
          "dynamodb:UpdateItem",
          "dynamodb:PutItem",
        ],
        "Resource" : [
          aws_dynamodb_table.mi_api_gp_ods.arn
        ]
      }
    ]
  })
}


resource "aws_iam_policy" "dynamodb_policy_bulk_ods_data_lambda" {
  name = "dynamodb_${aws_dynamodb_table.mi_api_gp_ods.name}_bulk_update_lambda_policy"
  path = "/"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        "Effect" : "Allow",
        "Action" : [
          "dynamodb:UpdateItem",
          "dynamodb:GetItem",
          "dynamodb:PutItem",
        ],
        "Resource" : [
          aws_dynamodb_table.mi_api_gp_ods.arn
        ]
      }
    ]
  })
}

resource "aws_dynamodb_table_item" "dev_requesting_gp_ods_test_data" {
  count      = var.environment == "dev" ? 1 : 0

  table_name = aws_dynamodb_table.mi_api_gp_ods.name
  hash_key   = aws_dynamodb_table.mi_api_gp_ods.hash_key

  item = <<ITEM
{
  "PracticeOdsCode": {"S": "ABC1234"},
  "IcbOdsCode": {"S": "123ABC"},
  "LastUpdated": {"S": "2026-03-18T04:00:12.660197+0000"},
  "PracticeName": {"S": "REQUESTING TEST MEDICAL CENTRE"},
  "PracticeStatus": {"S": "Active"},
  "SupplierLastUpdated": {"S": "2026-03-18T04:00:12.660197+0000"},
  "SupplierName": {"S": "REQUESTING TEST NAME"}
}
ITEM
}

resource "aws_dynamodb_table_item" "dev_sending_gp_ods_test_data" {
  count      = var.environment == "dev" ? 1 : 0

  table_name = aws_dynamodb_table.mi_api_gp_ods.name
  hash_key   = aws_dynamodb_table.mi_api_gp_ods.hash_key

  item = <<ITEM
{
  "PracticeOdsCode": {"S": "XYZ4567"},
  "IcbOdsCode": {"S": "123XYZ"},
  "LastUpdated": {"S": "2026-03-18T04:00:12.660197+0000"},
  "PracticeName": {"S": "SENDING TEST MEDICAL CENTRE"},
  "PracticeStatus": {"S": "Active"},
  "SupplierLastUpdated": {"S": "2026-03-18T04:00:12.660197+0000"},
  "SupplierName": {"S": "SENDING TEST NAME"}
}
ITEM
}