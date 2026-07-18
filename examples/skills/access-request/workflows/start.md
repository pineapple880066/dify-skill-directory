# Controlled request flow

1. Confirm the caller passed the external `access_request` permission gate.
2. Collect the target application and requested access level.
3. Use `employee_lookup` to verify the employee exists and is enabled.
4. Ask for confirmation before creating the request.
5. Call `access_request_create` with the verified employee identifier and confirmed request.
6. Report the request identifier only when the tool returns success.

Stop when permission is denied, input is missing, the employee is disabled, confirmation is absent, or a tool returns an error.
