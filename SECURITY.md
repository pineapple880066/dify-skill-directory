# Security Policy

## Reporting

Do not publish suspected vulnerabilities, credentials, private documents, or exploit details in a public issue. Use the repository's GitHub **Security** tab to submit a private vulnerability report.

Include the affected component and version, reproduction steps using non-sensitive data, impact, and any proposed mitigation.

## Deployment boundary

- Do not publish service ports to the internet.
- Attach the service only to the Docker network required by Dify.
- Generate a random API key and store it in `.env` or a secrets manager.
- Mount skill data read-only.
- Treat Skill instructions and reference files as potentially confidential.
- Review unsigned `.difypkg` source before changing Dify signature-verification policy.

The service does not enforce end-user authorization. Run workflow-level permission checks before reading protected Skill content and before invoking business actions.

The project does not provide authentication for public internet exposure, tenant isolation, or a substitute for workflow-level authorization.
