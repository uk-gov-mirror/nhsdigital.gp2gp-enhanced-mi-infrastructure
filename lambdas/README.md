# EMI Lambdas

The lambdas here are grouped into two sections, those that are triggered by the API Gateway when an event is posted to the relevant endpoint, and those that are triggered by other means such as SQS or a scheduled trigger.

| Lambdas triggered by API Gateway | Lambdas triggered by other means |
| --- | --- |
| `event-enrichment-lambda`<br/>`s3-event-uploader-lambda`<br/>`splunk-cloud-event-uploader-lambda` | `ods-bulk-update-lambda`<br/>`error-alarm-alert-lambda`<br/>`degrades_message_receiver_lambda`<br/>`degrades_daily_summary_lambda` |

## Manual testing process for individual Lambdas

### `ods-bulk-update-lambda` manual testing process

This Lambda does not require any input and can be tested by manually triggering it in the test section - check its CloudWatch logs to validate success.

### `error-alarm-alert-lambda` manual testing process

> This lambda currently reports to a Microsoft Teams channel which is not in use.

### `degrades_message_receiver_lambda` manual testing process

In order to manually trigger this lambda which is normally triggered by SQS you will can provide the following test input (give a random value for the ID and replace `YYYY-MM-DD` with the current date):

```json
{
  "Records": [
    {
      "body": "{\"eventId\": \"TEST-EVENT-<ID>\", \"eventType\": \"DEGRADES\", \"eventGeneratedDateTime\": \"YYYY-MM-DDT10:00:00Z\", \"payload\": [{\"Type\": \"TEST_TYPE\", \"Reason\": \"TEST_REASON_CODE_999\"}]}"
    }
  ]
}
```

Upon the Lambda running you should head to the `degrades_message_table_{env}` DynamoDB table and verify that entry has been added.

### `degrades_daily_summary_lambda` manual testing process

This Lambda is scheduled to be triggered every day at 6am. If you wish to manually trigger it then you will need the following input e.g.:

```json
{
  "time": "2026-03-20T08:00:00Z"
}
```

### Manual testing process for lambdas triggered by API Gateway

In the process of manually testing features with Enhanced MI it is possible to test the following Lambdas in one go:

- `event-enrichment-lambda`
- `s3-event-uploader-lambda`
- `splunk-cloud-event-uploader-lambda`

This is because all three of these lambdas are triggered when an [API endpoint](https://digital.nhs.uk/developer/api-catalogue/gp-registrations-management-information) is invoked (with a valid payload).

The way to test and trigger these endpoints is via the `gp-registrations-mi-api-gateway-rest-api` API Gateway from the AWS console, which bypasses APIM.

After posting to these endpoints you will be able to follow the message and subsequent lambdas that will be triggered, firstly the `gp-registrations-mi-api-gateway-rest-api`, followed by the `s3-event-uploader-lambda` and the `splunk-cloud-event-uploader-lambda`. You will be able to identify each call via the `event-id`.

After these have been triggered an run successfully you will be able to head to Splunk to find the relevant entry. The index that you need to search for is `logs_itoc_gp2gp_dev`.

> If you do not have access to Splunk, follow [this guide](https://nhsd-confluence.digital.nhs.uk/spaces/DEMGRPH/pages/1272690425/GP2GP+-+Splunk+access+queries#GP2GPSplunkaccess/queries-SplunkAccessInfo).

Within the Test method section you will need to set the following inputs:

- Method type: `POST`
- proxy: { Route you wish to post to }
- Headers:
  - `Content-Type:application/json`
  - `Accept:application/json`
- Request body

#### Document responses

`/document-responses`

```json
{
  "conversationId": "00000000-0000-0000-0000-000000000000",
  "registrationEventDateTime": "2026-03-13T08:30:26Z",
  "reportingSystemSupplier": "SUPPLIER_ODS_CODE",
  "reportingPracticeOdsCode": "ABC1234",
  "requestingPracticeOdsCode": "ABC1234",
  "sendingPracticeOdsCode": "XYZ4567",
  "payload": {
    "attachment": {
      "clinicalType": "SCANNED_DOCUMENT",
      "mimeType": "application/pdf",
      "sizeBytes": 3084322
    },
    "documentMigration": {
      "successful": false,
      "reason": "Large file size"
    }
  }
}
```

##### Splunk query for Document responses

```spl
index="logs_itoc_gp2gp_dev"
"event.reportingPracticeOdsCode"=ABC1234
"event.conversationId"="00000000-0000-0000-0000-000000000000" 
"event.eventType"=DOCUMENT_RESPONSES
"event.payload.attachment.clinicalType"=SCANNED_DOCUMENT
"event.payload.attachment.mimeType"="application/pdf"
"event.payload.attachment.sizeBytes"=3084322
"event.payload.documentMigration.successful"=false
"event.payload.documentMigration.reason"="Large file size"
"event.reportingSystemSupplier"=SUPPLIER_ODS_CODE
"event.registrationEventDateTime"="2026-03-13T08:30:26"
"event.requestingPracticeOdsCode"=ABC1234
"event.sendingPracticeOdsCode"=XYZ4567
"event.requestingPracticeIcbName"="REQUESTING TEST ICB NAME"
"event.requestingPracticeIcbOdsCode"=123ABC
"event.requestingPracticeName"="REQUESTING TEST MEDICAL CENTRE" 
"event.sendingPracticeIcbOdsCode"=123XYZ
"event.sendingPracticeName"="SENDING TEST MEDICAL CENTRE"
"event.sendingSupplierName"="SENDING TEST NAME"
"event.requestingSupplierName"="REQUESTING TEST NAME"
"event.sendingPracticeIcbName"="SENDING TEST ICB NAME"
```

#### EHR degrades

`/ehr-degrades`

```json
{
  "reportingSystemSupplier": "SUPPLIER_ODS_CODE",
  "payload": {
    "degrades": [
      {
        "type": "RECORD_ENTRY",
        "reason": "CODE",
        "coding": [
          {
            "code": "1676331000000110",
            "system": "http://snomed.info/sct"
          }
        ]
      }
    ]
  }
}
```

##### Splunk query for EHR degrades

```spl
index="logs_itoc_gp2gp_dev"
"event.eventType"=DEGRADES
"event.payload.degrades{}.coding{}.code"=1676331000000110
"event.payload.degrades{}.coding{}.system"="http://snomed.info/sct"
"event.payload.degrades{}.type"=RECORD_ENTRY
"event.reportingSystemSupplier"=SUPPLIER_ODS_CODE
"event.payload.degrades{}.reason"=CODE
```

#### EHR integrations

`/ehr-integrations`

```json
{
  "conversationId": "00000000-0000-0000-0000-000000000000",
  "registrationEventDateTime": "2026-03-13T08:30:26Z",
  "reportingSystemSupplier": "SUPPLIER_ODS_CODE",
  "reportingPracticeOdsCode": "ABC1234",
  "requestingPracticeOdsCode": "ABC1234",
  "sendingPracticeOdsCode": "XYZ4567",
  "payload": {
    "integration": {
      "outcome": "INTEGRATED"
    }
  }
}
```

##### Splunk query for EHR integrations

```spl
index="logs_itoc_gp2gp_dev"
"event.reportingPracticeOdsCode"=ABC1234
"event.conversationId"="00000000-0000-0000-0000-000000000000"
"event.registrationEventDateTime"="2026-03-13T08:30:26"
"event.payload.integration.outcome"=INTEGRATED
"event.reportingSystemSupplier"=SUPPLIER_ODS_CODE
"event.reportingSystemSupplier"=SUPPLIER_ODS_CODE
"event.requestingPracticeOdsCode"=ABC1234
"event.sendingPracticeOdsCode"=XYZ4567
"event.eventType"=EHR_INTEGRATIONS
"event.requestingPracticeIcbName"="REQUESTING TEST ICB NAME"
"event.requestingPracticeIcbOdsCode"=123ABC
"event.requestingPracticeName"="REQUESTING TEST MEDICAL CENTRE"
"event.sendingPracticeIcbName"="SENDING TEST ICB NAME"
"event.sendingPracticeIcbOdsCode"=123XYZ
"event.sendingPracticeName"="SENDING TEST MEDICAL CENTRE"
"event.sendingSupplierName"="SENDING TEST NAME"
"event.requestingSupplierName"="REQUESTING TEST NAME"
```

#### EHR requests

`/ehr-requests`

```json
{
  "conversationId": "00000000-0000-0000-0000-000000000000",
  "registrationEventDateTime": "2026-03-13T08:30:26Z",
  "reportingSystemSupplier": "SUPPLIER_ODS_CODE",
  "reportingPracticeOdsCode": "ABC1234",
  "requestingPracticeOdsCode": "ABC1234",
  "sendingPracticeOdsCode": "XYZ4567"
}
```

##### Splunk query for EHR requests

```spl
index="logs_itoc_gp2gp_dev"
"event.reportingPracticeOdsCode"=ABC1234
"event.conversationId"="00000000-0000-0000-0000-000000000000"
"event.registrationEventDateTime"="2026-03-13T08:30:26"
"event.eventType"=EHR_REQUESTS
"event.requestingPracticeOdsCode"=ABC1234
"event.sendingPracticeOdsCode"=XYZ4567
"event.requestingPracticeIcbName"="REQUESTING TEST ICB NAME"
"event.requestingPracticeIcbOdsCode"=123ABC
"event.requestingPracticeName"="REQUESTING TEST MEDICAL CENTRE"
"event.sendingPracticeIcbName"="SENDING TEST ICB NAME"
"event.sendingPracticeIcbOdsCode"=123XYZ
"event.sendingPracticeName"="SENDING TEST MEDICAL CENTRE"
"event.sendingSupplierName"="SENDING TEST NAME"
"event.requestingSupplierName"="REQUESTING TEST NAME"
```

#### EHR responses

`/ehr-responses`

```json
{
  "conversationId": "00000000-0000-0000-0000-000000000000",
  "registrationEventDateTime": "2026-03-13T08:30:26Z",
  "reportingSystemSupplier": "SUPPLIER_ODS_CODE",
  "reportingPracticeOdsCode": "ABC1234",
  "requestingPracticeOdsCode": "ABC1234",
  "sendingPracticeOdsCode": "XYZ4567",
  "payload": {
    "ehr": {
      "ehrStructuredSizeBytes": 4096,
      "placeholders": [
        {
          "generatedBy": "PRE_EXISTING",
          "clinicalType": "SCANNED_DOCUMENT",
          "reason": "FILE_NOT_FOUND",
          "originalMimeType": "application/pdf"
        },
        {
          "generatedBy": "SENDER",
          "clinicalType": "AUDIO_DICTATION",
          "reason": "FILE_DELETED",
          "originalMimeType": "audio/mpeg"
        }
      ]
    }
  }
}
```

##### Splunk query for EHR responses

```spl
index="logs_itoc_gp2gp_dev"
"event.reportingPracticeOdsCode"=ABC1234
"event.conversationId"="00000000-0000-0000-0000-000000000000"
"event.eventType"=EHR_RESPONSES
"event.payload.ehr.ehrStructuredSizeBytes"=4096
"event.payload.ehr.placeholders{}.clinicalType"=AUDIO_DICTATION
"event.payload.ehr.placeholders{}.clinicalType"=SCANNED_DOCUMENT
"event.payload.ehr.placeholders{}.generatedBy"=PRE_EXISTING
"event.payload.ehr.placeholders{}.generatedBy"=SENDER
"event.payload.ehr.placeholders{}.originalMimeType"="application/pdf"
"event.payload.ehr.placeholders{}.originalMimeType"="audio/mpeg"
"event.payload.ehr.placeholders{}.reason"=FILE_DELETED
"event.payload.ehr.placeholders{}.reason"=FILE_NOT_FOUND
"event.registrationEventDateTime"="2026-03-13T08:30:26"
"event.reportingSystemSupplier"=SUPPLIER_ODS_CODE
"event.requestingPracticeOdsCode"=ABC1234
"event.sendingPracticeOdsCode"=XYZ4567
"event.requestingPracticeIcbName"="REQUESTING TEST ICB NAME"
"event.requestingPracticeIcbOdsCode"=123ABC
"event.requestingPracticeName"="REQUESTING TEST MEDICAL CENTRE"
"event.sendingPracticeIcbName"="SENDING TEST ICB NAME"
"event.sendingPracticeIcbOdsCode"=123XYZ
"event.sendingPracticeName"="SENDING TEST MEDICAL CENTRE"
"event.sendingSupplierName"="SENDING TEST NAME"
"event.requestingSupplierName"="REQUESTING TEST NAME"
```

#### Errors

`/errors`

```json
{
  "conversationId": "00000000-0000-0000-0000-000000000000",
  "registrationEventDateTime": "2026-03-13T08:30:26Z",
  "reportingSystemSupplier": "SUPPLIER_ODS_CODE",
  "reportingPracticeOdsCode": "ABC1234",
  "requestingPracticeOdsCode": "ABC1234",
  "sendingPracticeOdsCode": "XYZ4567",
  "payload": {
    "error": {
      "errorCode": "99",
      "errorDescription": "unexpected error",
      "failurePoint": "EHR_RESPONSE"
    }
  }
}

```

##### Splunk query for Errors

```spl
index="logs_itoc_gp2gp_dev"
"event.reportingPracticeOdsCode"=ABC1234
"event.conversationId"="00000000-0000-0000-0000-000000000000"
"event.eventType"=ERROR "event.payload.error.errorCode"=99
"event.payload.error.errorDescription"="unexpected error"
"event.payload.error.failurePoint"=EHR_RESPONSE
"event.registrationEventDateTime"="2026-03-13T08:30:26"
"event.reportingSystemSupplier"=SUPPLIER_ODS_CODE
"event.requestingPracticeOdsCode"=ABC1234
"event.sendingPracticeOdsCode"=XYZ4567
"event.requestingPracticeIcbName"="REQUESTING TEST ICB NAME"
"event.requestingPracticeIcbOdsCode"=123ABC
"event.requestingPracticeName"="REQUESTING TEST MEDICAL CENTRE"
"event.sendingPracticeIcbName"="SENDING TEST ICB NAME"
"event.sendingPracticeIcbOdsCode"=123XYZ
"event.sendingPracticeName"="SENDING TEST MEDICAL CENTRE"
"event.sendingSupplierName"="SENDING TEST NAME"
"event.requestingSupplierName"="REQUESTING TEST NAME"
```

#### Ready to integrate statuses

`/ready-to-integrate-statuses`

```json
{
  "conversationId": "00000000-0000-0000-0000-000000000000",
  "registrationEventDateTime": "2026-03-13T08:30:26Z",
  "reportingSystemSupplier": "SUPPLIER_ODS_CODE",
  "reportingPracticeOdsCode": "ABC1234",
  "requestingPracticeOdsCode": "ABC1234",
  "sendingPracticeOdsCode": "XYZ4567"
}
```

##### Splunk query for Ready to integrate statuses

```spl
index="logs_itoc_gp2gp_dev"
"event.reportingPracticeOdsCode"=ABC1234
"event.conversationId"="00000000-0000-0000-0000-000000000000"
"event.eventType"=READY_TO_INTEGRATE_STATUSES
"event.reportingSystemSupplier"=SUPPLIER_ODS_CODE
"event.requestingPracticeOdsCode"=ABC1234
"event.sendingPracticeOdsCode"=XYZ4567
"event.requestingPracticeIcbName"="REQUESTING TEST ICB NAME"
"event.requestingPracticeIcbOdsCode"=123ABC
"event.requestingPracticeName"="REQUESTING TEST MEDICAL CENTRE"
"event.sendingPracticeIcbName"="SENDING TEST ICB NAME"
"event.sendingPracticeIcbOdsCode"=123XYZ
"event.sendingPracticeName"="SENDING TEST MEDICAL CENTRE"
"event.sendingSupplierName"="SENDING TEST NAME"
"event.requestingSupplierName"="REQUESTING TEST NAME"
```

#### Registrations

`/registrations`

```json
{
  "conversationId": "00000000-0000-0000-0000-000000000000",
  "registrationEventDateTime": "2026-03-13T08:30:26Z",
  "reportingSystemSupplier": "SUPPLIER_ODS_CODE",
  "reportingPracticeOdsCode": "ABC1234",
  "requestingPracticeOdsCode": "ABC1234",
  "sendingPracticeOdsCode": "XYZ4567",
  "payload": {
    "registration": {
      "type": "NEW_GP_REGISTRATION",
      "returningPatient": false,
      "multifactorAuthenticationPresent": true
    },
    "demographicTraceStatus": {
      "matched": false,
      "reason": "no PDS trace results returned",
      "multifactorAuthenticationPresent": true
    },
    "gpLinks": {
      "gpLinksComplete": true
    }
  }
}
```

##### Splunk query for Registrations

```spl
index="logs_itoc_gp2gp_dev"
"event.reportingPracticeOdsCode"=ABC1234
"event.conversationId"="00000000-0000-0000-0000-000000000000"
"event.eventType"=REGISTRATIONS
"event.payload.demographicTraceStatus.matched"=false
"event.payload.demographicTraceStatus.multifactorAuthenticationPresent"=true
"event.payload.demographicTraceStatus.reason"="no PDS trace results returned"
"event.payload.gpLinks.gpLinksComplete"=true
"event.payload.registration.multifactorAuthenticationPresent"=true
"event.payload.registration.returningPatient"=false
"event.payload.registration.type"=NEW_GP_REGISTRATION
"event.reportingSystemSupplier"=SUPPLIER_ODS_CODE
"event.requestingPracticeOdsCode"=ABC1234
"event.sendingPracticeOdsCode"=XYZ4567
"event.registrationEventDateTime"="2026-03-13T08:30:26"
"event.requestingPracticeIcbName"="REQUESTING TEST ICB NAME"
"event.requestingPracticeIcbOdsCode"=123ABC
"event.requestingPracticeName"="REQUESTING TEST MEDICAL CENTRE"
"event.sendingPracticeIcbName"="SENDING TEST ICB NAME"
"event.sendingPracticeIcbOdsCode"=123XYZ
"event.sendingPracticeName"="SENDING TEST MEDICAL CENTRE"
"event.sendingSupplierName"="SENDING TEST NAME"
"event.requestingSupplierName"="REQUESTING TEST NAME"
```

#### Transfer compatibility statuses

`/transfer-compatibility-statuses`

```json
{
  "conversationId": "00000000-0000-0000-0000-000000000000",
  "registrationEventDateTime": "2026-03-13T08:30:26Z",
  "reportingSystemSupplier": "SUPPLIER_ODS_CODE",
  "reportingPracticeOdsCode": "ABC1234",
  "requestingPracticeOdsCode": "ABC1234",
  "sendingPracticeOdsCode": "XYZ4567",
  "payload": {
    "transferCompatibilityStatus": {
      "internalTransfer": false,
      "transferCompatible": false,
      "reason": "Previous practice not eligible for transfer"
    }
  }
}
```

##### Splunk query for Transfer compatibility statuses

```spl
index="logs_itoc_gp2gp_dev"
"event.reportingPracticeOdsCode"=ABC1234
"event.conversationId"="00000000-0000-0000-0000-000000000000"
"event.eventType"=TRANSFER_COMPATIBILITY_STATUSES
"event.payload.transferCompatibilityStatus.internalTransfer"=false
"event.payload.transferCompatibilityStatus.reason"="Previous practice not eligible for transfer"
"event.payload.transferCompatibilityStatus.transferCompatible"=false
"event.registrationEventDateTime"="2026-03-13T08:30:26"
"event.reportingSystemSupplier"=SUPPLIER_ODS_CODE
"event.requestingPracticeOdsCode"=ABC1234
"event.sendingPracticeOdsCode"=XYZ4567
"event.requestingPracticeIcbName"="REQUESTING TEST ICB NAME"
"event.requestingPracticeIcbOdsCode"=123ABC
"event.requestingPracticeName"="REQUESTING TEST MEDICAL CENTRE"
"event.sendingPracticeIcbName"="SENDING TEST ICB NAME"
"event.sendingPracticeIcbOdsCode"=123XYZ
"event.sendingPracticeName"="SENDING TEST MEDICAL CENTRE"
"event.sendingSupplierName"="SENDING TEST NAME"
"event.requestingSupplierName"="REQUESTING TEST NAME"
```
