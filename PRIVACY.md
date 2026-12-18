# Privacy and AI data handling

AI Demand Forecast for BC sends a structured request to Business Central's
Microsoft-managed AI resources when a user generates a forecast. The request
contains:

- Item number, description, and base unit of measure.
- Location codes selected for the forecast.
- The requested history and forecast date ranges.
- Monthly sales quantities aggregated by location, including period dates and
  indicators for partial months.
- Fixed system instructions that describe the expected forecast JSON and
  explanation format.

The request does not include customer or vendor records, prices, or individual
sales transaction details. Item and location identifiers may still be
commercially sensitive. The response contains forecast quantities and
generated location explanations.

The extension uses Business Central-managed model deployments; it does not ask
the user to supply an Azure OpenAI endpoint or key. Microsoft's current
[data-movement guidance](https://learn.microsoft.com/en-us/dynamics365/business-central/ai-copilot-data-movement)
says prompts and outputs, which can include personal data, might be processed
outside the Business Central environment's geography. Administrators manage
consent for applicable cross-geography processing through **Allow data
movement** on the **Copilot & agent capabilities** page. Availability and
routing depend on the environment's Azure region and Microsoft's current
service configuration.

The same Microsoft guidance says prompt and output data might be stored for
up to 24 hours for abuse monitoring, isn't reviewed unless automated systems
flag it, and isn't used to train, retrain, or improve Azure OpenAI foundation
models. Review the current guidance, supplemental terms for Preview features,
tenant settings, and your organization's data policies before enabling the
capability. Business Central's AI request/response diagnostics may also make
prompt and response content available to authorized administrators.

The extension does not send forecast inputs to the repository owner. Forecast
explanations are generated text and can be inaccurate; validate results before
using them for purchasing, inventory, or other business decisions.

The Microsoft-managed AI resources are currently Preview; Microsoft's
[AI-resources guidance](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/ai-dev-tools-resources)
describes their status, eligible environments, models, and billing. This
notice describes the current implementation and should be reviewed if the
request payload, provider, Microsoft guidance, or service terms change.
