## Runtime Placement

The API can be implemented in a Mule 4 flow using an **HTTP Listener** configured for `POST /customers/process`, accepting both `application/json` and `application/xml` request payloads. The HTTP Listener provides the incoming payload to the flow while preserving the request media type.

A **Transform Message** processor is placed after the listener and contains the DataWeave 2.0 script. The transformation:

* Normalizes both JSON and XML inputs into a canonical customer structure.
* Performs required-field validation.
* Parses and normalizes the date of birth.
* Calculates the customer's age.
* Maps source-specific fields into the canonical response.

### Error Handling

Validation failures can be handled using a Mule **Error Handler** or a dedicated **Choice** step. Validation errors should be mapped to an HTTP `400 Bad Request` response containing the structured validation error payload.

Unexpected processing or connector errors should be handled separately and returned as an appropriate `5xx` response.

### Response

Successful requests return:

* **HTTP Status:** `200 OK`
* **Content-Type:** `application/json`

If the API later needs to persist or retrieve customer information, typical Mule connectors such as **Database**, **Salesforce**, or **HTTP Request** can be placed before or after the transformation depending on the integration pattern.

### Mule 4 Flow

```text
HTTP Listener
      │
      ▼
Transform Message
   (DataWeave 2.0)
      │
      ▼
Error Handling
      │
      ▼
HTTP Response
(application/json)
```

The **OpenAPI specification** defines the supported request media types, successful response, and validation-error response so that the API contract remains consistent with the Mule runtime implementation.

---

## Validation Failure Example

### Input

```json
{
  "name": {
    "first": "NoLast"
  },
  "contact": {
    "address": {
      "city": "Nowhere"
    }
  }
}
```

### Expected Output

**HTTP 400 Bad Request**

```json
{
  "error": "Validation failed",
  "details": [
    "customerId or externalId is required",
    "lastName is required",
    "email is required"
  ]
}
```
