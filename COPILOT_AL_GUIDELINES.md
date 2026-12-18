# Copilot in Business Central: AL Development Playbook

A project-independent guide for designing, building, testing, and operating
Copilot capabilities in Business Central extensions. Apply the relevant parts
to any module or feature; verify API signatures and model availability against
the Business Central runtime targeted by your app.

## Practical starting path

1. Read [Integrating AI using Developer Tools for Copilot](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/ai-integration-landing-page)
   for the overview and links to current implementation guidance.
2. Browse Microsoft's [BCTech AzureOpenAI samples](https://github.com/microsoft/BCTech/tree/master/samples/AzureOpenAI):
   - [1-GetStarted](https://github.com/microsoft/BCTech/tree/master/samples/AzureOpenAI/1-GetStarted)
     for a small capability-registration and chat-completion example.
   - [4-SuggestJob with Tools](https://github.com/microsoft/BCTech/tree/master/samples/AzureOpenAI/4-SuggestJob%20with%20Tools)
     for tool calling and implementations of the `AOAI Function` interface.
3. Use the focused Microsoft Learn references:
   - [Build the Copilot capability in AL](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/ai-build-capability-in-al)
   - [Function calling in AI](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/ai-system-app-function-calling)
   - [Build Copilot user experience](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/ai-build-experience)
   - [PromptDialog page type](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-page-type-promptdialog)
   - [Business Central AI resources](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/ai-dev-tools-resources)
   - [Token counting in AI](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/ai-system-app-token-counting)
   - [Test the Copilot capability in AL](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/ai-test-copilot)

The samples are demonstrations, not production-ready solutions. Their README
also warns that model changes can require prompt updates. Prefer current
documentation and target-runtime symbols over copying an older sample
verbatim.

## 1. Specify the feature before coding

Write a short feature design that answers:

- **User goal:** What task does the user want help with?
- **Starting point:** Which page/action or workflow starts Copilot?
- **Inputs:** Which user instructions and authorized Business Central data are
  needed? Which data must not be sent?
- **Output:** Is the model drafting text, returning structured data, or
  selecting a bounded tool?
- **User control:** What can the user review or edit? What action accepts or
  discards the proposal?
- **Persistence:** Which AL business rules run before changes are saved?
- **Limits:** What are the input, output, token, latency, and usage limits?
- **Availability:** Which Business Central versions, environments, and
  languages are supported?
- **Failure behavior:** What does the user see if the capability is disabled,
  the model fails, or the result is invalid?

Keep the model responsible for suggestions and language understanding. Keep
authorization, business rules, record access, validation, and consequential
writes in AL.

## 2. Choose the simplest AI interaction

### Structured chat completion

Choose chat completion when one response can express a proposal that AL can
validate and apply. Use JSON mode when a machine-readable response is useful.

- Specify an exact response contract: property names, types, units, allowed
  values, limits, and expected cardinality.
- Use a clear system/metaprompt and keep business data in user/context
  messages.
- Parse and validate every required value in AL. JSON mode does not guarantee
  that values are complete, unique, grounded, or business-valid.
- Reject malformed, missing, duplicate, out-of-scope, or inconsistent data with
  an actionable error. Never treat an empty response as success.

For a normal request, keep this sequence explicit in the feature's AL
orchestration:

1. Check that the capability is enabled.
2. Configure managed or BYO authorization for the target environment.
3. Associate the request with its registered capability.
4. Build the system/user messages and chat parameters.
5. Generate the completion and check `AOAI Operation Response.IsSuccess()`.
6. Parse and validate the full response contract before showing or saving it.

### Function/tool calling

Choose tool calling when the model must request bounded, deterministic
operations such as looking up a record or preparing a typed proposal from
Business Central data. Don't add it merely because an example uses it.

- Implement `AOAI Function` with a stable function name, a JSON parameter
  definition, and an AL `Execute` method.
- Add only the tools needed for the current task. Prefer read-only or
  proposal-building tools over tools that directly commit business changes.
- Validate all model-selected arguments in AL: types, identifiers, lengths,
  ranges, permissions, and business rules.
- Handle a regular chat response as well as a tool call when tool choice is
  automatic. A forced tool choice still does not make its arguments valid.
- Keep authorization and final persistence under AL and user control.

See Microsoft's
[`AOAI Function` sample implementation](https://github.com/microsoft/BCTech/blob/master/samples/AzureOpenAI/4-SuggestJob%20with%20Tools/src/ToolsFunctions/SuggestJobCreateJob.Codeunit.al)
and the [function-calling documentation](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/ai-system-app-function-calling).

## 3. Register and govern the capability

Each independently administered Copilot feature should have a capability
identity and lifecycle.

- Allocate unique AL object IDs and enum value IDs within the extension's
  reserved ID range. Never reuse IDs that have shipped.
- Extend the `Copilot Capability` enum with a stable capability name.
- Register the capability idempotently from an internal Install codeunit. Add
  an Upgrade codeunit when existing installations need a new registration or
  migration.
- Register only in supported environments. Choose Preview or Generally
  Available, supply an accurate Learn more link, and set a billing type
  consistent with the resource path and target runtime.
- Before generation, check that the capability is enabled and associate the
  request with it using the Azure OpenAI codeunit.
- Explain that administrators can activate or deactivate capabilities on the
  **Copilot & agent capabilities** page. Registration does not mean the user
  or administrator has enabled it.

Illustrative pattern (replace object IDs, names, URL, availability, billing,
and environment conditions for the app):

```al
enumextension 50100 "Example Copilot Capability" extends "Copilot Capability"
{
    value(50100; "Example Feature")
    {
        Caption = 'Example Feature';
    }
}
```

```al
codeunit 50101 "Example Capability Install"
{
    Subtype = Install;
    Access = Internal;

    trigger OnInstallAppPerDatabase()
    var
        EnvironmentInfo: Codeunit "Environment Information";
        CopilotCapability: Codeunit "Copilot Capability";
        LearnMoreUrlTxt: Label 'https://example.com/copilot', Locked = true;
    begin
        if not EnvironmentInfo.IsSaaSInfrastructure() then
            exit;

        if not CopilotCapability.IsCapabilityRegistered(
            Enum::"Copilot Capability"::"Example Feature")
        then
            CopilotCapability.RegisterCapability(
                Enum::"Copilot Capability"::"Example Feature",
                Enum::"Copilot Availability"::Preview,
                Enum::"Copilot Billing Type"::"Microsoft Billed",
                LearnMoreUrlTxt);
    end;
}
```

The `RegisterCapability` overloads and billing options depend on the target
Business Central version. Check the target System Application symbols and
current [capability documentation](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/ai-build-capability-in-al)
before using this illustrative registration.

## 4. Configure AI resources securely

Business Central AI resources are the default recommendation for supported
Marketplace production scenarios. They provide Microsoft-managed AI
infrastructure and consumption governance. Resource availability, billing,
supported models, and deployment selectors can change; consult the current
[AI resources guidance](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/ai-dev-tools-resources).

- Don't assume Microsoft-managed AI use is unlimited or included in a flat
  subscription price. Check current consumption billing, model rates, customer
  usage tracking, and limits before exposing model choices. Use an allowlist of
  supported deployment selectors; don't accept arbitrary model names or show
  cost estimates that aren't backed by current pricing data.
- For managed resources, use the current `SetManagedResourceAuthorization`
  overload and an available deployment selector for the target runtime.
- For a justified bring-your-own (BYO) subscription, use
  `SetAuthorization` only with secure configuration and take responsibility
  for its deployment, operations, data residency, and billing.
- Keep credentials out of AL source, prompts, telemetry, and plain-text
  debugger-visible variables. Use `SecretText` and approved protected storage
  such as Isolated Storage or an app key vault.
- Align the registered billing type with the AI resource used. Test development
  and production authorization paths separately.
- Never infer that a deployment selector's name permanently identifies a
  particular model. Re-evaluate behavior after model updates.

## 5. Design a user-controlled experience

`PromptDialog` is the standard page type when the scenario benefits from a
Copilot-specific prompt, generation, and content-review flow. A full
PromptDialog experience uses `Prompt`, `Content`, and `PromptOptions` areas,
system actions for generation and acceptance/discard, and
`Extensible = false`. Use the page type's preview properties and prompt guides
when appropriate.

A regular page can still be the clearest UX for a focused proposal or a task
without free-text input. Regardless of page type:

- Explain what AI will produce and which data it will use.
- Show the generated proposal before persistence; allow useful corrections.
- Make accept, regenerate, cancel, and discard behavior explicit.
- Confirm consequential changes and make cancellation leave business data
  unchanged.
- Provide understandable progress and actionable error messages.
- Label preview features and provide help that accurately describes behavior.

See [Build Copilot user experience](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/ai-build-experience)
and [PromptDialog page type](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-page-type-promptdialog).

## 6. Bound, secure, and validate requests

- Send only the minimum authorized data needed for the current task. Exclude
  unrelated fields and avoid exposing confidential data to the model.
- Bound input rows, user text, prompt tokens, output tokens, execution time, and
  expected result cardinality. Use token counting and reserve capacity for the
  response. Define an explicit policy for oversized requests: reject clearly
  or batch safely; never silently truncate or produce a partial result.
- Distinguish input-token estimates from actual request usage and billing.
  `AOAI Token.GetTotalServerSessionTokensConsumed()` exposes a server-session
  total aggregated across models; a before/after delta can help with
  request-level diagnostics, but it isn't a monetary credit or cost report and
  can include other AI calls in that session. Microsoft documents this method
  as subject to change.
- Treat user text, retrieved records, tool arguments, and model output as
  untrusted. Prompt instructions are not a security boundary.
- Use deterministic settings where appropriate for structured results, but do
  not treat low temperature as proof of correctness.
- Check `AOAI Operation Response.IsSuccess()` and surface failures explicitly.
  Handle resource exhaustion (402), throttling (429), and temporary
  unavailability (503) with appropriate user guidance. Do not silently swallow
  failures or return success-shaped fallbacks.
- Keep generation separate from persistence. Recheck invariants and permission
  at the AL write boundary, even if a proposal was already validated.

## 7. Persist using standard Business Central rules

- Use AL permissions and standard table business logic; apply `Validate`
  methods where appropriate.
- Keep intermediate proposals in temporary records when possible.
- Validate required records, dimensions, units, dates, ranges, and relationships
  before saving.
- Make overwrite scope explicit. Confirm consequential replacement and avoid
  deleting unrelated data.
- Review transaction boundaries, locking, retries, and duplicate requests for
  concurrent users.
- Ensure rejected or cancelled AI output cannot leave partial writes behind.

## 8. Test, evaluate, and operate

Use multiple layers of testing because model output is probabilistic:

1. **AL tests:** deterministic tests for input construction, parsers,
   validators, permission checks, persistence, cancellation, and error paths.
   Include malformed and boundary inputs.
2. **AI evaluation:** representative datasets for relevance, accuracy, safety,
   consistency, and regression behavior across prompts and supported
   languages. Use Business Central Evaluation/AI testing tools where available.
3. **End-to-end sandbox tests:** actual capability state, permissions,
   authorization/billing, realistic data volumes, UI review, and target
   deployment.
4. **Operations:** monitor model/resource changes and quality over time.
   Record only necessary telemetry; never log secrets or unnecessary
   user/business prompt and response content.

See [Test the Copilot capability in AL](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/ai-test-copilot)
and [Token counting in AI](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/ai-system-app-token-counting).

## Reusable delivery checklist

- [ ] Feature scope, input data, output contract, and user-control flow are
      documented.
- [ ] The chosen interaction is the simplest fit: structured completion,
      function/tool calling, or another documented pattern.
- [ ] Capability identity is unique; install/upgrade registration is
      idempotent and only runs where supported.
- [ ] Availability, billing type, AI resource, deployment selector, and
      environment behavior are consistent with the target Business Central
      version.
- [ ] Capability activation is checked before generation; the administrator
      activation experience is documented.
- [ ] Secrets and customer data are protected and minimized.
- [ ] Input and output size are bounded; over-limit behavior is explicit.
- [ ] All model output and tool arguments are validated in AL.
- [ ] Users can review and discard proposals; consequential writes use standard
      AL validation and explicit confirmation.
- [ ] Failure states are visible and do not produce partial/success-shaped
      results.
- [ ] AL tests, AI evaluations, and sandbox end-to-end checks cover the feature.
- [ ] Telemetry and ongoing model-change evaluation are appropriate.

## Official references

- [Integrating AI using Developer Tools for Copilot](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/ai-integration-landing-page)
- [Build the Copilot capability in AL](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/ai-build-capability-in-al)
- [Function calling in AI](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/ai-system-app-function-calling)
- [Build Copilot user experience](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/ai-build-experience)
- [PromptDialog page type](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-page-type-promptdialog)
- [Business Central AI resources](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/ai-dev-tools-resources)
- [Token counting in AI](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/ai-system-app-token-counting)
- [Test the Copilot capability in AL](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/ai-test-copilot)
- [BCTech AzureOpenAI samples](https://github.com/microsoft/BCTech/tree/master/samples/AzureOpenAI)
