namespace DefaultPublisher;

using System.AI;
using System.Environment;

codeunit 50106 "AI Demand Forecast Upgrade"
{
    Subtype = Upgrade;
    Access = Internal;
    InherentEntitlements = X;
    InherentPermissions = X;
    Permissions = tabledata "AI Demand Forecast Setup" = RIM;

    trigger OnUpgradePerDatabase()
    begin
        RegisterCapability();
    end;

    trigger OnUpgradePerCompany()
    var
        ForecastSetup: Record "AI Demand Forecast Setup";
    begin
        ForecastSetup.GetOrCreate();
    end;

    local procedure RegisterCapability()
    var
        EnvironmentInfo: Codeunit "Environment Information";
        CopilotCapability: Codeunit "Copilot Capability";
        LearnMoreUrlTxt: Label 'https://github.com/AlfVis77/AI-Demand-Forecast-for-BC#ai-use-data-and-billing', Locked = true;
    begin
        if EnvironmentInfo.IsSaaSInfrastructure() then
            if not CopilotCapability.IsCapabilityRegistered(Enum::"Copilot Capability"::"AI Demand Forecast") then
                CopilotCapability.RegisterCapability(
                    Enum::"Copilot Capability"::"AI Demand Forecast",
                    Enum::"Copilot Availability"::Preview,
                    Enum::"Copilot Billing Type"::"Microsoft Billed",
                    LearnMoreUrlTxt);
    end;
}
