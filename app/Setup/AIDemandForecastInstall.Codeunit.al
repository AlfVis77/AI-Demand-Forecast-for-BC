// ------------------------------------------------------------------------------------------------
// Copyright (c) Microsoft Corporation. All rights reserved.
// Licensed under the MIT License. See LICENSE in the project root.
// ------------------------------------------------------------------------------------------------

namespace DefaultPublisher;
using System.Environment;
using System.AI;

codeunit 50101 "AI Demand Forecast Install"
{
    Subtype = Install;
    Access = Internal;
    InherentEntitlements = X;
    InherentPermissions = X;
    Permissions = tabledata "AI Demand Forecast Setup" = RIM;

    trigger OnInstallAppPerDatabase()
    begin
        RegisterCapability();
    end;

    trigger OnInstallAppPerCompany()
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
        if EnvironmentInfo.IsSaaSInfrastructure() then begin
            if not CopilotCapability.IsCapabilityRegistered(Enum::"Copilot Capability"::"AI Demand Forecast") then
                CopilotCapability.RegisterCapability(
                    Enum::"Copilot Capability"::"AI Demand Forecast",
                    Enum::"Copilot Availability"::Preview,
                    Enum::"Copilot Billing Type"::"Microsoft Billed",
                    LearnMoreUrlTxt);
        end;
    end;
}