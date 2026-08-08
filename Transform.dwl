%dw 2.0
output application/json
import try from dw::Runtime

// Reference date
var referenceDate = now() as Date

// Helper: safely parse date across common formats
fun parseDate(d) =
  if (d == null)
    null
  else
    do {
      var attempts = [
        try (() -> (d as String) as Date {format: "yyyy-MM-dd"}),
        try (() -> (d as String) as Date {format: "dd/MM/yyyy"}),
        try (() -> (d as String) as Date {format: "MM-dd-yyyy"}),
        try (() -> (d as String) as Date)
      ]
      ---
      ((attempts filter ($.success == true))[0].result) default null
    }

// Exact age computation in years
fun ageFrom(d) =
  if (d == null)
    null
  else
    do {
      var years =
        referenceDate.year
        - d.year
        - (
          if (
            (referenceDate.month < d.month)
            or (
              (referenceDate.month == d.month)
              and (referenceDate.day < d.day)
            )
          )
            1
          else
            0
        )
      ---
      years
    }

// String normalizers
fun trimLower(s) =
  if (s == null)
    null
  else
    lower(trim(s as String))

fun trimCap(s) =
  if (s == null)
    null
  else
    trim(s as String)

// Root source extractor (Handles JSON as well as XML root wrappers like <Customer>)
var src = payload.Customer default payload.customer default payload

// Extract flexible fields safely across varying System API schemas
var customerId = src.customerId default src.id default src.externalId default (src.customer.id default null)
var externalId = src.externalId default null
var firstName  = src.firstName default (src.name.first default null) default (src.name.given default null)
var lastName   = src.lastName default (src.name.last default null) default (src.name.family default null)
var emailRaw   = src.email default (src.contact.email default null)
var dobRaw     = src.dateOfBirth default src.dob default src.birthDate
var addressSrc = src.address default (src.contact.address default null) default (src.addresses[0] default null) default {}

// Required field validation
var missingErrors = [
  if (isEmpty(customerId)) "customerId or externalId is required" else null,
  if (isEmpty(firstName))  "firstName is required" else null,
  if (isEmpty(lastName))   "lastName is required" else null,
  if (isEmpty(emailRaw))   "email is required" else null
] filter ($ != null)

// Date validation
var parsedDob = parseDate(dobRaw)
var dobErrors =
  if (dobRaw != null and parsedDob == null)
    ["dateOfBirth could not be parsed"]
  else
    []

var errors = missingErrors ++ dobErrors
---
if (sizeOf(errors) > 0)
  {
    error: "Validation failed",
    details: errors
  }
else
  {
    customer: {
      customerId: trimCap(customerId),
      externalId: if (externalId != null) trimCap(externalId) else null,
      firstName: trimCap(firstName),
      lastName: trimCap(lastName),
      fullName: (trimCap(firstName) default "") ++ " " ++ (trimCap(lastName) default ""),
      email: trimLower(emailRaw),
      dateOfBirth: parsedDob as String {format: "yyyy-MM-dd"},
      age: ageFrom(parsedDob),
      address: {
        street: addressSrc.line1 default addressSrc.street default addressSrc.streetLine default null,
        city: addressSrc.city default null,
        state: addressSrc.state default addressSrc.region default null,
        postalCode: addressSrc.postalCode default addressSrc.zip default null,
        country: addressSrc.country default "US"
      },
      sourceMeta: {
        sourceSystem: src.sourceSystem default null,
        receivedAt: now() as String {format: "yyyy-MM-dd'T'HH:mm:ss'Z'"}
      }
    }
  }