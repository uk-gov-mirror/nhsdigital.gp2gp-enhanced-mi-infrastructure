resource "aws_dynamodb_table" "mi_api_icb_ods" {
  name                        = "${var.environment}_mi_enrichment_icb_ods"
  billing_mode                = "PAY_PER_REQUEST"
  deletion_protection_enabled = true
  hash_key                    = "IcbOdsCode"

  attribute {
    name = "IcbOdsCode"
    type = "S"
  }


  import_table {
    input_format           = "CSV"
    input_compression_type = "NONE"
    s3_bucket_source {
      bucket     = aws_s3_bucket.ods_csv_files.id
      key_prefix = aws_s3_object.initial_icb_ods_csv.key
    }

    input_format_options {
      csv {
        delimiter = ","
      }
    }
  }

  tags = {
    Name        = "mi_enrichment_icb_ods"
    Environment = var.environment
  }
}

resource "aws_iam_policy" "dynamodb_policy_icb_ods_enrichment_lambda" {
  name = "dynamodb_${aws_dynamodb_table.mi_api_icb_ods.name}_enrichment_lambda_policy"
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
          aws_dynamodb_table.mi_api_icb_ods.arn
        ]
      }
    ]
  })
}

resource "aws_iam_policy" "dynamodb_policy_bulk_icb_ods_data_lambda" {
  name = "dynamodb_${aws_dynamodb_table.mi_api_icb_ods.name}_bulk_update_lambda_policy"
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
          aws_dynamodb_table.mi_api_icb_ods.arn
        ]
      }
    ]
  })
}

resource "aws_dynamodb_table_item" "dev_requesting_icb_ods_test_data" {
  count = var.environment == "dev" ? 1 : 0

  table_name = aws_dynamodb_table.mi_api_icb_ods.name
  hash_key   = aws_dynamodb_table.mi_api_icb_ods.hash_keyF

  item = <<ITEM
{
  "IcbOdsCode": {"S": "123ABC"},
  "IcbName": {"S": "REQUESTING TEST ICB NAME"},
  "IcbStatus": {"S": "Active"},
  "LastUpdated": {"S": "2026-03-18T04:00:12.660197+0000"},
}
ITEM
}

resource "aws_dynamodb_table_item" "dev_sending_icb_ods_test_data" {
  count = var.environment == "dev" ? 1 : 0

  table_name = aws_dynamodb_table.mi_api_icb_ods.name
  hash_key   = aws_dynamodb_table.mi_api_icb_ods.hash_key

  item = <<ITEM
{
  "IcbOdsCode": {"S": "123XYZ"},
  "IcbName": {"S": "SENDING TEST ICB NAME"},
  "IcbStatus": {"S": "Active"},
  "LastUpdated": {"S": "2026-03-18T04:00:12.660197+0000"},
}
ITEM
}
