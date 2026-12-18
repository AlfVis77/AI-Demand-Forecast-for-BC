namespace DefaultPublisher;

page 50102 "AI Demand Forecast Details"
{
    ApplicationArea = All;
    Caption = 'AI Request and Response';
    PageType = StandardDialog;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(Request)
            {
                Caption = 'Request';

                field(ModelDeployment; ModelDeployment)
                {
                    ApplicationArea = All;
                    Caption = 'Deployment Selector';
                    Editable = false;
                    ToolTip = 'Specifies the deployment selector used for the request. The managed service may route this selector to a model that changes over time.';
                }
                field(SystemPrompt; SystemPrompt)
                {
                    ApplicationArea = All;
                    Caption = 'System Instructions';
                    Editable = false;
                    MultiLine = true;
                    ToolTip = 'Specifies the system instructions sent with the request.';
                }
                field(RequestPayload; RequestPayload)
                {
                    ApplicationArea = All;
                    Caption = 'History Payload';
                    Editable = false;
                    MultiLine = true;
                    ToolTip = 'Specifies the exact JSON user message sent to the model.';
                }
            }
            group(Response)
            {
                Caption = 'Response';

                field(TokenUsage; TokenUsage)
                {
                    ApplicationArea = All;
                    Caption = 'AI Tokens Used (session delta)';
                    Editable = false;
                    ToolTip = 'Specifies the change in Business Central server-session AI tokens during this generation.';
                }
                field(TokenUsageNote; TokenUsageNoteLbl)
                {
                    ApplicationArea = All;
                    Caption = 'How to interpret token usage';
                    Editable = false;
                    MultiLine = true;
                }
                field(Explanation; ExplanationLbl)
                {
                    ApplicationArea = All;
                    Caption = 'About This Output';
                    Editable = false;
                    MultiLine = true;
                }
                field(AssistantResponse; AssistantResponse)
                {
                    ApplicationArea = All;
                    Caption = 'Assistant Message';
                    Editable = false;
                    MultiLine = true;
                    ToolTip = 'Specifies the assistant message used to populate the forecast preview.';
                }
                field(OperationResult; OperationResult)
                {
                    ApplicationArea = All;
                    Caption = 'Operation Result';
                    Editable = false;
                    MultiLine = true;
                    ToolTip = 'Specifies the result returned by the Azure OpenAI operation, which can include response metadata.';
                }
            }
        }
    }

    procedure SetDetails(ModelDeploymentValue: Text; SystemPromptValue: Text; RequestPayloadValue: Text; AssistantResponseValue: Text; OperationResultValue: Text; TokenUsageValue: Text)
    begin
        ModelDeployment := ModelDeploymentValue;
        SystemPrompt := SystemPromptValue;
        RequestPayload := RequestPayloadValue;
        AssistantResponse := AssistantResponseValue;
        OperationResult := OperationResultValue;
        TokenUsage := TokenUsageValue;
    end;

    var
        ExplanationLbl: Label 'The model was asked for concise, evidence-based forecast explanations by location in addition to the monthly quantities. These summaries describe patterns in the supplied history and forecast; they are generated text, not guaranteed facts or hidden model reasoning. The operation result may include additional response metadata.';
        TokenUsageNoteLbl: Label 'This value is the change in Business Central''s server-session AI token counter across the generation. The counter aggregates all models and does not split prompt and completion tokens. It is not a monetary credit amount, and other AI calls in the same server session could affect the delta.', Locked = true;
        ModelDeployment: Text;
        SystemPrompt: Text;
        RequestPayload: Text;
        AssistantResponse: Text;
        OperationResult: Text;
        TokenUsage: Text;
}
