namespace DefaultPublisher;

page 50100 "AI Demand Forecast Preview"
{
    ApplicationArea = All;
    Caption = 'AI Demand Forecast Preview';
    PageType = List;
    SourceTable = "AI Demand Forecast Buffer";
    SourceTableTemporary = true;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Forecast)
            {
                field("Location Code"; Rec."Location Code")
                {
                    ApplicationArea = All;
                    Editable = false;
                }
                field("Forecast Date"; Rec."Forecast Date")
                {
                    ApplicationArea = All;
                    Editable = false;
                }
                field("Forecast Quantity"; Rec."Forecast Quantity")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the forecast quantity. You can adjust it before saving.';
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(AcceptForecast)
            {
                ApplicationArea = All;
                Caption = 'Save Forecast';
                Image = Approve;
                Promoted = true;
                PromotedCategory = Process;
                ToolTip = 'Save the reviewed quantities to the selected demand forecast.';

                trigger OnAction()
                var
                    ForecastManagement: Codeunit "AI Demand Forecast Mgt.";
                    ConfirmationQst: Label 'Save the reviewed forecast for item %1 to demand forecast %2?', Comment = '%1 = item number, %2 = forecast name';
                begin
                    if not Confirm(ConfirmationQst, false, ItemNo, ForecastName) then
                        exit;

                    if not ForecastManagement.SaveForecast(Rec, ItemNo, ForecastName) then
                        exit;
                    Message(ForecastSavedMsg, ItemNo, ForecastName);
                    CurrPage.Close();
                end;
            }
            action(ViewAIDetails)
            {
                ApplicationArea = All;
                Caption = 'AI Details';
                Image = ViewDetails;
                ToolTip = 'View the deployment selector, exact request, assistant message, token usage, and Azure OpenAI operation result.';

                trigger OnAction()
                var
                    AIDetailsPage: Page "AI Demand Forecast Details";
                begin
                    AIDetailsPage.SetDetails(ModelDeployment, SystemPrompt, RequestPayload, AssistantResponse, OperationResult, TokenUsage);
                    AIDetailsPage.RunModal();
                end;
            }
            action(ViewForecastExplanations)
            {
                ApplicationArea = All;
                Caption = 'Forecast Explanations';
                Image = ViewDetails;
                ToolTip = 'Read the evidence-based explanation for the forecast at each location.';

                trigger OnAction()
                var
                    ForecastSummaryPage: Page "AI Demand Forecast Summary";
                begin
                    ForecastSummaryPage.SetSummaries(AssistantResponse);
                    ForecastSummaryPage.RunModal();
                end;
            }
        }
    }

    procedure SetForecastBuffer(var TempForecastBuffer: Record "AI Demand Forecast Buffer" temporary; ItemNoValue: Code[20]; ForecastNameValue: Code[10])
    begin
        Rec.Copy(TempForecastBuffer, true);
        Rec.Reset();
        Rec.SetCurrentKey("Location Code", "Forecast Date");
        ItemNo := ItemNoValue;
        ForecastName := ForecastNameValue;
    end;

    procedure SetAIDetails(ModelDeploymentValue: Text; SystemPromptValue: Text; RequestPayloadValue: Text; AssistantResponseValue: Text; OperationResultValue: Text; TokenUsageValue: Text)
    begin
        ModelDeployment := ModelDeploymentValue;
        SystemPrompt := SystemPromptValue;
        RequestPayload := RequestPayloadValue;
        AssistantResponse := AssistantResponseValue;
        OperationResult := OperationResultValue;
        TokenUsage := TokenUsageValue;
    end;

    procedure SetForecastSummaries(AssistantResponseValue: Text)
    begin
        AssistantResponse := AssistantResponseValue;
    end;

    var
        ItemNo: Code[20];
        ForecastName: Code[10];
        ModelDeployment: Text;
        SystemPrompt: Text;
        RequestPayload: Text;
        AssistantResponse: Text;
        OperationResult: Text;
        TokenUsage: Text;
        ForecastSavedMsg: Label 'The AI demand forecast for item %1 was saved to demand forecast %2.', Comment = '%1 = item number, %2 = forecast name';
}
