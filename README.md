### Mule 4 Wiring / Runtime Placement

The API can be implemented in a Mule 4 flow using an **HTTP Listener** configured for `POST /customers/process`, accepting both `application/json` and `application/xml` request payloads. Mule's HTTP Listener provides the incoming payload to the flow while preserving the request media type.

A **Transform Message** processor is placed after the listener and contains the DataWeave script. The transformation normalizes either JSON or XML input into the canonical customer response structure and performs field validation, date parsing, and other field calculation.
Validation failures can be handled using a Mule **Error Handler** or a dedicated validation/Choice step. These errors should be mapped to an HTTP `400 Bad Request` response containing the structured validation error payload. Unexpected processing or connector errors should be handled separately and returned as an appropriate `5xx` response.
The successful result is returned as `application/json` with HTTP `200 OK`. If the API later needs to persist or retrieve customer information, typical Mule connectors such as **Database, Salesforce, HTTP Request, or other System API connectors** can be placed before or after the transformation depending on the integration pattern.

Conceptually:

`HTTP Listener → Transform Message (DataWeave) → Error Handling → HTTP Response`

The OpenAPI specification defines the supported request media types, successful response, and validation-error response so that the API contract remains consistent with the Mule runtime implementation.
