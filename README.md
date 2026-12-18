# AI Demand Forecast for Business Central

A source-first developer baseline for a Business Central AI demand forecasting
feature. It uses a Microsoft-managed AI model to generate a 12-month monthly
forecast from posted item sales history. The feature is launched from an item
card; it isn't a conversational chat window.

This repository is intended for developers to study, fork, and adapt. It isn't
an AppSource submission or a supported, ready-to-install product.

> **Preview / production warning:** The capability and the Microsoft-managed
> Business Central AI resources it uses are currently Preview. Microsoft's
> current guidance says Preview features aren't intended for production use
> and are subject to supplemental terms. This project has no bring-your-own
> Azure OpenAI path for development or testing. Check current Microsoft
> availability and terms before use; don't treat this project as
> production-supported.

## Requirements

- Business Central online (SaaS), targeting application version 29.0 or later
  and AL runtime 18.0.
- The tenant must support and have the AI Demand Forecast capability enabled
  on the **Copilot & agent capabilities** page.
- Managed AI resource eligibility can differ between production and
  non-production environments. This project uses only the managed resource
  path, so AI generation might not be available in a development sandbox.
- Model availability depends on the Business Central environment, region, and
  Microsoft's current rollout.

The extension has no separate app dependencies in `app.json`; it uses
Business Central application and system APIs.

## Try the baseline

1. Build the source project as described below.
2. Deploy the generated package to an environment where you are authorized to
   test it. Confirm the current Preview terms and managed-resource eligibility
   for that environment first.
3. Verify that **AI Demand Forecast** is registered and enabled on the
   **Copilot & agent capabilities** page. Registration happens during install;
   an administrator can enable or disable the capability there.
4. Assign permissions:
   - **AI Demand Forecast** to users who generate forecasts.
   - **AI Demand Forecast Setup** to administrators who configure the setup.
5. Open **AI Demand Forecast Setup** and review the defaults:
   - Forecast name: `AI-SALES`.
   - History: 24 months by default; the date range can be changed for each run.
   - Location selection: all locations by default, with options to include or
     exclude selected locations.
   - Blank-location and sales-return handling can be configured separately.
   - Select a managed model available in the tenant.
6. From an item card, start **Generate AI Demand Forecast**, review the
   forecast and location explanations, then accept it to save.

The forecast name is created when needed. If a forecast with that name already
exists, it must be a monthly Sales Item forecast with location forecasting
enabled, variant forecasting disabled, and quantity type set to Net Change.
Saving replaces matching item/location/month entries only after confirmation.

## Fork and adapt

Before publishing an independent derivative, review and update:

- **App identity:** Use a new App ID for a separate app. Keep an existing ID
  only when continuing that app's upgrade path; changing it later can make
  existing app data unavailable. Update publisher, name, version, and the
  repository/help/privacy/license URLs for your fork.
- **AL namespace and object IDs:** The current source uses the
  `DefaultPublisher` namespace and object IDs in the `50100`–`50249` range.
  Choose values appropriate for your own extension and update references
  consistently before publishing.
- **AI provider and eligibility:** This baseline uses Business Central-managed
  AI resources only. It doesn't implement a separate Azure endpoint/key path
  for development or testing. If you change providers, use secure
  authorization, never hardcode credentials, and revise the billing and
  privacy documentation.
- **Validation:** Add tests for your changes and validate installation,
  permissions, AI response handling, and forecast writes in an environment
  where the chosen AI provider is available.

## Forecast behavior

- History is based on posted item ledger sales, aggregated to monthly
  quantities by location. The maximum history window is 24 months.
- Purchase entries are excluded. Sales returns reduce net demand by default;
  the setup option can exclude sales return receipts and sales credit memos.
- Blank locations can be included or ignored independently of the selected
  location mode.
- The model returns 12 future monthly quantities and a generated explanation
  for each supplied location. Explanations summarize the supplied history and
  forecast; they are not guaranteed facts or hidden model reasoning.
- The extension validates the response before presenting it and writes
  accepted quantities to Business Central's standard Production Forecast
  entries.

## AI use, data, and billing

The app uses Business Central-managed Azure OpenAI deployments. The model
selector chooses among managed deployment options; it is **not** a
bring-your-own Azure endpoint or key configuration. Availability and model
rates can change. Microsoft's current guidance says Microsoft bills customers
for managed-resource use based on AI Tools rates, with consumption tracking
and limits available to customers. It lists GPT-4.1 as Standard and
GPT-4.1-mini as Basic, but explicitly says those rates don't establish the
GPT-5.6-Ceres rate. Check Microsoft's [Business Central AI resources
guidance](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/ai-dev-tools-resources)
and current [AI Tools billing rates](https://learn.microsoft.com/en-us/microsoft-copilot-studio/requirements-messages-management#message-scenarios).

The request includes item number, description, base unit of measure, location
codes, date ranges, and monthly aggregated sales quantities. It does not send
customer/vendor records, prices, or individual transaction details. See
[PRIVACY.md](./PRIVACY.md) for details.

The source code is free under the MIT License; that doesn't include AI usage
charges. The capability is registered as Microsoft Billed. The token-usage
display is a Business Central server-session token counter delta; it is not a
credit balance, cost estimate, or separate input/output token breakdown.

The request/response data and Microsoft's current processing and
cross-geography information are described in [PRIVACY.md](./PRIVACY.md).
Also review Microsoft's guidance on [building an AI capability in
AL](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/ai-build-capability-in-al)
and [data movement across geographies](https://learn.microsoft.com/en-us/dynamics365/business-central/ai-copilot-data-movement).

## Build from source

1. Install Visual Studio Code and the AL Language extension.
2. Clone or download this repository and open its root folder in Visual Studio
   Code.
3. Copy `.vscode/launch.example.json` to `.vscode/launch.json` and adjust the
   sandbox name if needed. The example contains no tenant ID or credentials;
   the real `.vscode/launch.json` is intentionally gitignored. If you need to
   target a particular tenant, add its tenant ID or domain only to your local
   launch file.
4. Download symbols, then use **AL: Package** to compile or press `Ctrl+F5` to
   publish and run the extension in the sandbox. The AL extension uses VS
   Code authentication by default; sign in with an account that can access
   the sandbox. Publishing requires the appropriate extension-management
   permissions, such as **EXTEN. MGT. - ADMIN**.
5. Edit the `.al` source files locally and publish again to test changes. The
   generated `.app` is a build artifact and is intentionally excluded from
   Git.

The `.alpackages` directory, AL cache, tenant-specific launch settings, and
local screenshots are ignored by `.gitignore`. Do not commit tenant
configuration or generated dependency packages.

For general guidance on extending Copilot and AI capabilities with AL, see
[COPILOT_AL_GUIDELINES.md](./COPILOT_AL_GUIDELINES.md).

## Verification and limitations

The project builds successfully with AL code analysis enabled. The repository
does not currently contain automated AL test codeunits. Test installation,
permissions, and forecast behavior in an eligible non-production environment
where permitted. Managed AI generation may not be available there because this
project doesn't implement a separate development/test provider. Don't use the
Preview AI resources in production while Microsoft marks them as Preview.

This is a community project and is not an official Microsoft product. Forecasts
are suggestions; review them before making business decisions.

## License

MIT. See [LICENSE](./LICENSE). Microsoft copyright notices are retained in the
capability-registration source files that contain them.
