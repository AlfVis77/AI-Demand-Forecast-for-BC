namespace DefaultPublisher;

using Microsoft.Inventory.Item;
using Microsoft.Inventory.Ledger;
using Microsoft.Manufacturing.Forecast;
using System.AI;
using System.Environment;

codeunit 50105 "AI Demand Forecast Mgt."
{
    Access = Internal;

    procedure GenerateForItem(ItemNo: Code[20]; HistoryStartDate: Date; HistoryEndDate: Date)
    var
        Item: Record Item;
        TempHistory: Record "AI Demand Forecast History" temporary;
        TempForecastBuffer: Record "AI Demand Forecast Buffer" temporary;
        TempSummary: Record "AI Demand Forecast Summary" temporary;
        Setup: Record "AI Demand Forecast Setup";
        Locations: List of [Code[10]];
        SelectedLocations: List of [Code[10]];
        PreviewPage: Page "AI Demand Forecast Preview";
        ModelDeployment: Text;
        SystemPrompt: Text;
        RequestPayload: Text;
        AssistantResponse: Text;
        OperationResult: Text;
        TokenUsage: Text;
        HistoryPeriodCount: Integer;
        MaxHistoryPeriodCount: Integer;
        MaxLocationCount: Integer;
        InvalidHistoryRangeErr: Label 'The history start date and end date must be specified, and the start date must be on or before the end date.';
        HistoryRangeTooLongErr: Label 'The selected history range covers %2 calendar months. The maximum is %1 months.', Comment = '%1 = maximum months, %2 = selected months';
        NoSalesHistoryErr: Label 'No eligible posted sales history was found for item %1 between %2 and %3 after applying the setup filters.', Comment = '%1 = item number, %2 = start date, %3 = end date';
        SetupMissingErr: Label 'AI Demand Forecast Setup is not initialized. Ask an administrator to open the setup page or upgrade the extension.';
        TooManyLocationsErr: Label 'AI demand forecasting supports up to %1 locations per request; this item has %2. Reduce the locations and try again.', Comment = '%1 = maximum locations, %2 = actual location count';
    begin
        if (HistoryStartDate = 0D) or (HistoryEndDate = 0D) or (HistoryStartDate > HistoryEndDate) then
            Error(InvalidHistoryRangeErr);

        HistoryPeriodCount := CountHistoryPeriods(HistoryStartDate, HistoryEndDate);
        MaxHistoryPeriodCount := 24;
        if HistoryPeriodCount > MaxHistoryPeriodCount then
            Error(HistoryRangeTooLongErr, MaxHistoryPeriodCount, HistoryPeriodCount);

        Item.Get(ItemNo);
        if not Setup.Get('') then
            Error(SetupMissingErr);
        LoadSelectedLocations(SelectedLocations);
        CollectSalesHistory(ItemNo, HistoryStartDate, HistoryEndDate, Setup, SelectedLocations, TempHistory, Locations);
        if Locations.Count() = 0 then
            Error(NoSalesHistoryErr, ItemNo, DateToISODate(HistoryStartDate), DateToISODate(HistoryEndDate));

        MaxLocationCount := 4;
        if Locations.Count() > MaxLocationCount then
            Error(TooManyLocationsErr, MaxLocationCount, Locations.Count());

        GenerateForecast(
            Item, TempHistory, Locations, HistoryStartDate, HistoryEndDate, HistoryPeriodCount, Setup,
            ModelDeployment, SystemPrompt, RequestPayload, AssistantResponse, OperationResult, TokenUsage, TempForecastBuffer, TempSummary);
        PreviewPage.SetForecastBuffer(TempForecastBuffer, ItemNo, Setup.GetEffectiveForecastName());
        PreviewPage.SetForecastSummaries(AssistantResponse);
        PreviewPage.SetAIDetails(ModelDeployment, SystemPrompt, RequestPayload, AssistantResponse, OperationResult, TokenUsage);
        PreviewPage.RunModal();
    end;

    local procedure CountHistoryPeriods(HistoryStartDate: Date; HistoryEndDate: Date): Integer
    begin
        exit(((Date2DMY(HistoryEndDate, 3) - Date2DMY(HistoryStartDate, 3)) * 12) +
            Date2DMY(HistoryEndDate, 2) - Date2DMY(HistoryStartDate, 2) + 1);
    end;

    local procedure CollectSalesHistory(ItemNo: Code[20]; HistoryStartDate: Date; HistoryEndDate: Date; Setup: Record "AI Demand Forecast Setup"; SelectedLocations: List of [Code[10]]; var TempHistory: Record "AI Demand Forecast History" temporary; var Locations: List of [Code[10]])
    var
        ItemLedgerEntry: Record "Item Ledger Entry";
        PeriodStart: Date;
    begin
        ItemLedgerEntry.SetRange("Item No.", ItemNo);
        ItemLedgerEntry.SetRange("Entry Type", ItemLedgerEntry."Entry Type"::Sale);
        ItemLedgerEntry.SetRange("Posting Date", HistoryStartDate, HistoryEndDate);
        if ItemLedgerEntry.FindSet() then
            repeat
                if ShouldIncludeHistoryEntry(ItemLedgerEntry, Setup, SelectedLocations) then begin
                    if not Locations.Contains(ItemLedgerEntry."Location Code") then
                        Locations.Add(ItemLedgerEntry."Location Code");

                    PeriodStart := DMY2Date(1, Date2DMY(ItemLedgerEntry."Posting Date", 2), Date2DMY(ItemLedgerEntry."Posting Date", 3));
                    if not TempHistory.Get(ItemLedgerEntry."Location Code", PeriodStart) then begin
                        TempHistory.Init();
                        TempHistory."Location Code" := ItemLedgerEntry."Location Code";
                        TempHistory."Period Start" := PeriodStart;
                        TempHistory.Quantity := 0;
                        TempHistory.Insert();
                    end;

                    TempHistory.Get(ItemLedgerEntry."Location Code", PeriodStart);
                    // Outbound sales have negative quantities; negate the sign so returns reduce net demand.
                    TempHistory.Quantity -= ItemLedgerEntry.Quantity;
                    TempHistory.Modify();
                end;
            until ItemLedgerEntry.Next() = 0;
    end;

    local procedure LoadSelectedLocations(var SelectedLocations: List of [Code[10]])
    var
        ForecastLocation: Record "AI Demand Forecast Location";
    begin
        if ForecastLocation.FindSet() then
            repeat
                SelectedLocations.Add(ForecastLocation."Location Code");
            until ForecastLocation.Next() = 0;
    end;

    local procedure ShouldIncludeHistoryEntry(ItemLedgerEntry: Record "Item Ledger Entry"; Setup: Record "AI Demand Forecast Setup"; SelectedLocations: List of [Code[10]]): Boolean
    begin
        if not ShouldIncludeLocation(ItemLedgerEntry."Location Code", Setup, SelectedLocations) then
            exit(false);

        if Setup."Ignore Sales Returns" and IsSalesReturnEntry(ItemLedgerEntry) then
            exit(false);

        exit(true);
    end;

    local procedure ShouldIncludeLocation(LocationCode: Code[10]; Setup: Record "AI Demand Forecast Setup"; SelectedLocations: List of [Code[10]]): Boolean
    begin
        if LocationCode = '' then
            exit(not Setup."Ignore Blank Location");

        case Setup."Location Mode" of
            Enum::"AI Forecast Location Mode"::All:
                exit(true);
            Enum::"AI Forecast Location Mode"::"Include Selected":
                exit(SelectedLocations.Contains(LocationCode));
            Enum::"AI Forecast Location Mode"::"Exclude Selected":
                exit(not SelectedLocations.Contains(LocationCode));
        end;

        exit(false);
    end;

    local procedure IsSalesReturnEntry(ItemLedgerEntry: Record "Item Ledger Entry"): Boolean
    begin
        case ItemLedgerEntry."Document Type" of
            ItemLedgerEntry."Document Type"::"Sales Return Receipt",
            ItemLedgerEntry."Document Type"::"Sales Credit Memo":
                exit(true);
        end;

        exit(false);
    end;

    local procedure GenerateForecast(Item: Record Item; var TempHistory: Record "AI Demand Forecast History" temporary; Locations: List of [Code[10]]; HistoryStartDate: Date; HistoryEndDate: Date; HistoryPeriodCount: Integer; Setup: Record "AI Demand Forecast Setup"; var ModelDeployment: Text; var SystemPrompt: Text; var RequestPayload: Text; var AssistantResponse: Text; var OperationResult: Text; var TokenUsage: Text; var TempForecastBuffer: Record "AI Demand Forecast Buffer" temporary; var TempSummary: Record "AI Demand Forecast Summary" temporary)
    var
        AzureOpenAI: Codeunit "Azure OpenAI";
        EnvironmentInfo: Codeunit "Environment Information";
        AOAIChatMessages: Codeunit "AOAI Chat Messages";
        AOAIChatCompletionParams: Codeunit "AOAI Chat Completion Params";
        AOAIOperationResponse: Codeunit "AOAI Operation Response";
        AOAIDeployments: Codeunit "AOAI Deployments";
        AOAIToken: Codeunit "AOAI Token";
        LastHistoryMonth: Date;
        FirstForecastMonth: Date;
        LastForecastMonth: Date;
        TokensBefore: Integer;
        TokensAfter: Integer;
        SystemPromptLbl: Label 'You are a demand forecasting assistant. Use only the supplied monthly sales quantities to estimate future demand. The history covers the exact supplied date range; the first and last monthly periods can be partial, and each period includes its actual date coverage. Account for partial periods when interpreting quantities. Return a JSON object with a forecasts array and a location_explanations array. Each forecast item must contain location_code as a string, year as an integer, month as an integer from 1 through 12, and quantity as a non-negative number. Return exactly twelve monthly forecasts for every supplied location, starting after the history end month. Return exactly one location_explanations item per supplied location, each containing location_code and a plain-language explanation of no more than 500 characters. Write two or three short sentences: summarize the forecast level or trend, cite one or two relevant patterns in the supplied history, and note a limitation only if relevant. Use simple, direct language. Avoid unnecessary totals, repeating every forecast month, unsupported causes, or unsupported seasonality. Do not provide hidden chain-of-thought. Do not invent or omit location codes or periods. Quantities must use the item base unit of measure. Do not include commentary or markdown outside the JSON object.', Locked = true;
        SaaSOnlyErr: Label 'AI demand forecasting is available only in Business Central online.';
        CapabilityInactiveErr: Label 'The AI Demand Forecast capability is inactive. Ask your administrator to activate it on the Copilot & agent capabilities page.';
        UnsupportedModelErr: Label 'The managed AI model %1 is not supported by this version of Business Central.', Comment = '%1 = selected model';
        TokenCounterResetErr: Label 'Unavailable (the server-session AI token counter reset during the request).', Locked = true;
    begin
        LastHistoryMonth := DMY2Date(1, Date2DMY(HistoryEndDate, 2), Date2DMY(HistoryEndDate, 3));
        FirstForecastMonth := CalcDate('<1M>', LastHistoryMonth);
        LastForecastMonth := CalcDate('<11M>', FirstForecastMonth);

        if not EnvironmentInfo.IsSaaSInfrastructure() then
            Error(SaaSOnlyErr);
        if not AzureOpenAI.IsEnabled(Enum::"Copilot Capability"::"AI Demand Forecast", true) then
            Error(CapabilityInactiveErr);

        AzureOpenAI.SetCopilotCapability(Enum::"Copilot Capability"::"AI Demand Forecast");
        case Setup."Managed Model" of
            Enum::"AI Demand Forecast Model"::"GPT-5.6 Ceres":
                ModelDeployment := AOAIDeployments.GetGPT56CeresLatest();
            Enum::"AI Demand Forecast Model"::"GPT-4.1":
                ModelDeployment := AOAIDeployments.GetGPT41Latest();
            Enum::"AI Demand Forecast Model"::"GPT-4.1 Mini":
                ModelDeployment := AOAIDeployments.GetGPT41MiniLatest();
            else
                Error(UnsupportedModelErr, Format(Setup."Managed Model"));
        end;
        AzureOpenAI.SetManagedResourceAuthorization(
            Enum::"AOAI Model Type"::"Chat Completions",
            ModelDeployment);

        BuildPrompt(Item, TempHistory, Locations, HistoryStartDate, HistoryEndDate, HistoryPeriodCount, FirstForecastMonth, LastForecastMonth, RequestPayload);
        AOAIChatCompletionParams.SetJsonMode(true);
        SystemPrompt := Format(SystemPromptLbl);
        AOAIChatMessages.SetPrimarySystemMessage(SystemPrompt);
        AOAIChatMessages.AddUserMessage(RequestPayload);

        TokensBefore := AOAIToken.GetTotalServerSessionTokensConsumed();
        AzureOpenAI.GenerateChatCompletion(AOAIChatMessages, AOAIChatCompletionParams, AOAIOperationResponse);
        if not AOAIOperationResponse.IsSuccess() then
            Error(AOAIOperationResponse.GetError());
        TokensAfter := AOAIToken.GetTotalServerSessionTokensConsumed();
        if TokensAfter < TokensBefore then
            TokenUsage := TokenCounterResetErr
        else
            TokenUsage := Format(TokensAfter - TokensBefore);

        AssistantResponse := AOAIChatMessages.GetLastMessage();
        OperationResult := AOAIOperationResponse.GetResult();
        ValidateAndLoadForecast(AssistantResponse, Locations, FirstForecastMonth, LastForecastMonth, TempForecastBuffer, TempSummary);
    end;

    procedure SaveForecast(var TempForecastBuffer: Record "AI Demand Forecast Buffer" temporary; ItemNo: Code[20]; ForecastNameValue: Code[10]): Boolean
    var
        Item: Record Item;
        ForecastName: Record "Production Forecast Name";
        ForecastEntry: Record "Production Forecast Entry";
        ExistingEntry: Record "Production Forecast Entry";
        AIForecastName: Code[10];
        NextEntryNo: Integer;
        ExistingCount: Integer;
        ForecastOverwriteQst: Label 'Replace %1 existing entries for item %2 in demand forecast %3?', Comment = '%1 = number of entries, %2 = item number, %3 = forecast name';
        ForecastSetupErr: Label 'Demand forecast %1 must be a Sales Item forecast with monthly periods, location forecasting enabled, variant forecasting disabled, and Net Change quantity type.', Comment = '%1 = forecast name';
        ForecastNameMissingErr: Label 'Specify a demand forecast name in AI Demand Forecast Setup before saving.';
        NegativeQuantityErr: Label 'Forecast quantity cannot be negative for location %1 on %2.', Comment = '%1 = location code, %2 = forecast date';
        ForecastNameDescriptionLbl: Label 'AI-generated sales demand forecast', Locked = true;
    begin
        AIForecastName := ForecastNameValue;
        if AIForecastName = '' then
            Error(ForecastNameMissingErr);
        Item.Get(ItemNo);

        if ForecastName.Get(AIForecastName) then
            if (ForecastName."Forecast Type" <> ForecastName."Forecast Type"::"Sales Item") or
               (ForecastName."View By" <> ForecastName."View By"::Month) or
               not ForecastName."Forecast By Locations" or
               ForecastName."Forecast By Variants" or
               (ForecastName."Quantity Type" <> ForecastName."Quantity Type"::"Net Change") then
                Error(ForecastSetupErr, AIForecastName);

        ForecastEntry.LockTable();
        TempForecastBuffer.Reset();
        if TempForecastBuffer.FindSet() then
            repeat
                if TempForecastBuffer."Forecast Quantity" < 0 then
                    Error(NegativeQuantityErr, TempForecastBuffer."Location Code", TempForecastBuffer."Forecast Date");

                ExistingEntry.Reset();
                ExistingEntry.SetRange("Production Forecast Name", AIForecastName);
                ExistingEntry.SetRange("Item No.", ItemNo);
                ExistingEntry.SetRange("Location Code", TempForecastBuffer."Location Code");
                ExistingEntry.SetRange("Forecast Date", TempForecastBuffer."Forecast Date");
                ExistingEntry.SetRange("Component Forecast", false);
                ExistingEntry.SetRange("Variant Code", '');
                if ExistingEntry.FindFirst() then
                    ExistingCount += 1;
            until TempForecastBuffer.Next() = 0;

        if (ExistingCount > 0) and not Confirm(ForecastOverwriteQst, false, ExistingCount, ItemNo, AIForecastName) then
            exit(false);

        if not ForecastName.Get(AIForecastName) then begin
            ForecastName.Init();
            ForecastName.Validate(Name, AIForecastName);
            ForecastName.Validate(Description, ForecastNameDescriptionLbl);
            ForecastName.Validate("Forecast Type", ForecastName."Forecast Type"::"Sales Item");
            ForecastName.Validate("View By", ForecastName."View By"::Month);
            ForecastName.Insert(true);
            ForecastName.Validate("Forecast By Locations", true);
            ForecastName.Validate("Forecast By Variants", false);
            ForecastName.Validate("Quantity Type", ForecastName."Quantity Type"::"Net Change");
            ForecastName.Modify(true);
        end;

        NextEntryNo := ForecastEntry.GetLastEntryNo() + 1;
        TempForecastBuffer.Reset();
        if TempForecastBuffer.FindSet() then
            repeat
                ForecastEntry.Reset();
                ForecastEntry.SetRange("Production Forecast Name", AIForecastName);
                ForecastEntry.SetRange("Item No.", ItemNo);
                ForecastEntry.SetRange("Location Code", TempForecastBuffer."Location Code");
                ForecastEntry.SetRange("Forecast Date", TempForecastBuffer."Forecast Date");
                ForecastEntry.SetRange("Component Forecast", false);
                ForecastEntry.SetRange("Variant Code", '');
                if ForecastEntry.FindFirst() then begin
                    ForecastEntry.Validate("Forecast Quantity", TempForecastBuffer."Forecast Quantity");
                    ForecastEntry.Modify(true);
                end else begin
                    ForecastEntry.Init();
                    ForecastEntry."Entry No." := NextEntryNo;
                    ForecastEntry.Validate("Production Forecast Name", AIForecastName);
                    ForecastEntry.Validate("Item No.", ItemNo);
                    ForecastEntry.Validate("Forecast Date", TempForecastBuffer."Forecast Date");
                    ForecastEntry.Validate("Location Code", TempForecastBuffer."Location Code");
                    ForecastEntry.Validate("Component Forecast", false);
                    ForecastEntry.Validate("Variant Code", '');
                    ForecastEntry.Validate("Unit of Measure Code", Item."Base Unit of Measure");
                    ForecastEntry.Validate("Forecast Quantity", TempForecastBuffer."Forecast Quantity");
                    ForecastEntry.Insert(true);
                    NextEntryNo += 1;
                end;
            until TempForecastBuffer.Next() = 0;

        exit(true);
    end;

    local procedure BuildPrompt(Item: Record Item; var TempHistory: Record "AI Demand Forecast History" temporary; Locations: List of [Code[10]]; HistoryStartDate: Date; HistoryEndDate: Date; HistoryPeriodCount: Integer; FirstForecastMonth: Date; LastForecastMonth: Date; var Prompt: Text)
    var
        Payload: JsonObject;
        LocationData: JsonArray;
        LocationObject: JsonObject;
        MonthlyHistory: JsonArray;
        MonthObject: JsonObject;
        MonthEnd: Date;
        PeriodStart: Date;
        PeriodEnd: Date;
        LocationCode: Code[10];
        MonthStart: Date;
        MonthIndex: Integer;
        Quantity: Decimal;
        IsPartialPeriod: Boolean;
    begin
        Payload.Add('item_no', Item."No.");
        Payload.Add('description', Item.Description);
        Payload.Add('base_unit_of_measure', Item."Base Unit of Measure");
        Payload.Add('history_start', DateToISODate(HistoryStartDate));
        Payload.Add('history_end', DateToISODate(HistoryEndDate));
        Payload.Add('history_periods', HistoryPeriodCount);
        Payload.Add('forecast_periods', 12);

        foreach LocationCode in Locations do begin
            Clear(LocationObject);
            Clear(MonthlyHistory);
            MonthStart := DMY2Date(1, Date2DMY(HistoryStartDate, 2), Date2DMY(HistoryStartDate, 3));
            for MonthIndex := 1 to HistoryPeriodCount do begin
                Quantity := 0;
                if TempHistory.Get(LocationCode, MonthStart) then
                    Quantity := TempHistory.Quantity;

                MonthEnd := CalcDate('<-1D>', CalcDate('<1M>', MonthStart));
                PeriodStart := MonthStart;
                if PeriodStart < HistoryStartDate then
                    PeriodStart := HistoryStartDate;
                PeriodEnd := MonthEnd;
                if PeriodEnd > HistoryEndDate then
                    PeriodEnd := HistoryEndDate;
                IsPartialPeriod := (PeriodStart > MonthStart) or (PeriodEnd < MonthEnd);

                Clear(MonthObject);
                MonthObject.Add('year', Date2DMY(MonthStart, 3));
                MonthObject.Add('month', Date2DMY(MonthStart, 2));
                MonthObject.Add('quantity', Quantity);
                MonthObject.Add('period_start', DateToISODate(PeriodStart));
                MonthObject.Add('period_end', DateToISODate(PeriodEnd));
                MonthObject.Add('is_partial_period', IsPartialPeriod);
                MonthlyHistory.Add(MonthObject);
                MonthStart := CalcDate('<1M>', MonthStart);
            end;

            LocationObject.Add('location_code', LocationCode);
            LocationObject.Add('monthly_sales', MonthlyHistory);
            LocationData.Add(LocationObject);
        end;

        Payload.Add('sales_by_location', LocationData);
        Payload.Add('forecast_start', DateToISODate(FirstForecastMonth));
        Payload.Add('forecast_end', DateToISODate(LastForecastMonth));
        Payload.WriteTo(Prompt);
    end;

    local procedure ValidateAndLoadForecast(Result: Text; Locations: List of [Code[10]]; FirstForecastMonth: Date; LastForecastMonth: Date; var TempForecastBuffer: Record "AI Demand Forecast Buffer" temporary; var TempSummary: Record "AI Demand Forecast Summary" temporary)
    var
        Response: JsonObject;
        ForecastsToken: JsonToken;
        ExplanationsToken: JsonToken;
        ExplanationToken: JsonToken;
        ForecastToken: JsonToken;
        ForecastObject: JsonObject;
        ExplanationObject: JsonObject;
        ValueToken: JsonToken;
        Forecasts: JsonArray;
        Explanations: JsonArray;
        LocationCode: Code[10];
        Explanation: Text;
        ForecastDate: Date;
        ForecastYear: Integer;
        ForecastMonth: Integer;
        ForecastQuantity: Decimal;
        Index: Integer;
        ExpectedCount: Integer;
        ExpectedExplanationCount: Integer;
        InvalidResponseErr: Label 'Expected twelve forecast periods for each location. The response contained %1 row(s); expected %2.', Comment = '%1 = actual count, %2 = expected count';
        InvalidExplanationErr: Label 'Expected one non-empty forecast explanation for each supplied location.';
        ExplanationTooLongErr: Label 'The AI returned an explanation longer than %1 characters for location %2.', Comment = '%1 = maximum characters, %2 = location code';
        InvalidLocationErr: Label 'The AI returned a location that was not included in the sales history: %1', Comment = '%1 = location code';
        InvalidDateErr: Label 'The AI returned a period outside the requested forecast horizon or not at the start of a month: %1-%2.', Comment = '%1 = year, %2 = month';
        InvalidQuantityErr: Label 'The AI returned a negative forecast quantity for location %1 and date %2.', Comment = '%1 = location code, %2 = forecast date';
        DuplicateForecastErr: Label 'The AI returned more than one forecast for location %1 and date %2.', Comment = '%1 = location code, %2 = forecast date';
    begin
        if not Response.ReadFrom(Result) then
            Error(InvalidResponseErr, 0, Locations.Count() * 12);
        if not Response.Get('forecasts', ForecastsToken) then
            Error(InvalidResponseErr, 0, Locations.Count() * 12);
        if not Response.Get('location_explanations', ExplanationsToken) then
            Error(InvalidExplanationErr);

        Explanations := ExplanationsToken.AsArray();
        ExpectedExplanationCount := Locations.Count();
        if Explanations.Count() <> ExpectedExplanationCount then
            Error(InvalidExplanationErr);

        for Index := 0 to Explanations.Count() - 1 do begin
            Explanations.Get(Index, ExplanationToken);
            ExplanationObject := ExplanationToken.AsObject();
            if not ExplanationObject.Get('location_code', ValueToken) then
                Error(InvalidExplanationErr);
            LocationCode := CopyStr(ValueToken.AsValue().AsText(), 1, MaxStrLen(LocationCode));
            if not Locations.Contains(LocationCode) then
                Error(InvalidLocationErr, LocationCode);
            if TempSummary.Get(LocationCode) then
                Error(InvalidExplanationErr);
            if not ExplanationObject.Get('explanation', ValueToken) then
                Error(InvalidExplanationErr);
            Explanation := ValueToken.AsValue().AsText();
            if DelChr(Explanation, '<>', ' ') = '' then
                Error(InvalidExplanationErr);
            if StrLen(Explanation) > MaxStrLen(TempSummary.Explanation) then
                Error(ExplanationTooLongErr, MaxStrLen(TempSummary.Explanation), LocationCode);

            TempSummary.Init();
            TempSummary."Location Code" := LocationCode;
            TempSummary.Explanation := Explanation;
            TempSummary.Insert();
        end;

        foreach LocationCode in Locations do
            if not TempSummary.Get(LocationCode) then
                Error(InvalidExplanationErr);

        Forecasts := ForecastsToken.AsArray();
        ExpectedCount := Locations.Count() * 12;

        for Index := 0 to Forecasts.Count() - 1 do begin
            Forecasts.Get(Index, ForecastToken);
            ForecastObject := ForecastToken.AsObject();
            if not ForecastObject.Get('location_code', ValueToken) then
                Error(InvalidResponseErr, Forecasts.Count(), ExpectedCount);
            LocationCode := CopyStr(ValueToken.AsValue().AsText(), 1, MaxStrLen(LocationCode));
            if not Locations.Contains(LocationCode) then
                Error(InvalidLocationErr, LocationCode);

            if not ForecastObject.Get('year', ValueToken) then
                Error(InvalidResponseErr, Forecasts.Count(), ExpectedCount);
            ForecastYear := ValueToken.AsValue().AsInteger();
            if not ForecastObject.Get('month', ValueToken) then
                Error(InvalidResponseErr, Forecasts.Count(), ExpectedCount);
            ForecastMonth := ValueToken.AsValue().AsInteger();
            if (ForecastMonth < 1) or (ForecastMonth > 12) then
                Error(InvalidDateErr, ForecastYear, ForecastMonth);
            ForecastDate := DMY2Date(1, ForecastMonth, ForecastYear);
            if (ForecastDate < FirstForecastMonth) or (ForecastDate > LastForecastMonth) then
                Error(InvalidDateErr, ForecastYear, ForecastMonth);

            if not ForecastObject.Get('quantity', ValueToken) then
                Error(InvalidResponseErr, Forecasts.Count(), ExpectedCount);
            ForecastQuantity := ValueToken.AsValue().AsDecimal();
            if ForecastQuantity < 0 then
                Error(InvalidQuantityErr, LocationCode, DateToISODate(ForecastDate));
            if TempForecastBuffer.Get(LocationCode, ForecastDate) then
                Error(DuplicateForecastErr, LocationCode, DateToISODate(ForecastDate));

            TempForecastBuffer.Init();
            TempForecastBuffer."Location Code" := LocationCode;
            TempForecastBuffer."Forecast Date" := ForecastDate;
            TempForecastBuffer."Forecast Quantity" := ForecastQuantity;
            TempForecastBuffer.Insert();
        end;

        if Forecasts.Count() <> ExpectedCount then
            Error(InvalidResponseErr, Forecasts.Count(), ExpectedCount);

        foreach LocationCode in Locations do begin
            ForecastDate := FirstForecastMonth;
            while ForecastDate <= LastForecastMonth do begin
                if not TempForecastBuffer.Get(LocationCode, ForecastDate) then
                    Error(InvalidResponseErr, Forecasts.Count(), ExpectedCount);
                ForecastDate := CalcDate('<1M>', ForecastDate);
            end;
        end;
    end;

    local procedure DateToISODate(DateValue: Date): Text
    begin
        exit(Format(DateValue, 0, '<Year4>-<Month,2>-<Day,2>'));
    end;

}
