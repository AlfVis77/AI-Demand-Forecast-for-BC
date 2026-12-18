namespace DefaultPublisher;

using Microsoft.Manufacturing.Forecast;

page 50104 "AI Demand Forecast Setup"
{
    ApplicationArea = All;
    Caption = 'AI Demand Forecast Setup';
    PageType = Card;
    SourceTable = "AI Demand Forecast Setup";
    UsageCategory = Administration;

    layout
    {
        area(Content)
        {
            group(Forecast)
            {
                Caption = 'Forecast';

                field("Forecast Name"; Rec."Forecast Name")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the demand forecast name used when saving generated forecasts. The default is AI-SALES.';
                }
                field("History Months"; Rec."History Months")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the number of previous months used as the default date range. Leave blank to use 24 months. The date range can still be changed for each run.';
                }
            }
            group(HistoryFilters)
            {
                Caption = 'History Filters';

                field("Ignore Blank Location"; Rec."Ignore Blank Location")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies whether sales entries without a location code are excluded. If cleared, blank-location entries are included independently of the selected-location list.';
                }
                field("Ignore Sales Returns"; Rec."Ignore Sales Returns")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies whether posted sales return receipts and sales credit memos are excluded. When cleared, returns reduce net sales demand.';
                }
                field("Location Mode"; Rec."Location Mode")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies whether to use all locations, only selected locations, or all locations except those selected below. Blank locations are controlled separately.';
                }
            }
            group(AIService)
            {
                Caption = 'AI Service';

                field(AIServiceName; AIServiceNameLbl)
                {
                    ApplicationArea = All;
                    Caption = 'Provider';
                    Editable = false;
                }
                field("Managed Model"; Rec."Managed Model")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the Microsoft-managed model selector. Model availability and consumption rates can change; GPT-4.1 options may be phased out as the Ceres rollout completes.';
                }
                field(BillingInformation; BillingInformationLbl)
                {
                    ApplicationArea = All;
                    Caption = 'Billing Information';
                    Editable = false;
                    MultiLine = true;
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ConfigureLocations)
            {
                ApplicationArea = All;
                Caption = 'Configure Locations';
                ToolTip = 'Specifies the locations used when the selection mode is Include Selected or Exclude Selected.';

                trigger OnAction()
                var
                    LocationPage: Page "AI Demand Forecast Locations";
                begin
                    LocationPage.RunModal();
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.GetOrCreate();
    end;

    var
        AIServiceNameLbl: Label 'Business Central AI resources (Microsoft-managed Azure OpenAI)', Locked = true;
        BillingInformationLbl: Label 'Business Central AI resources are Microsoft-billed and may be consumption-billed. Rates depend on the underlying model and can change. GPT-5.6-Ceres rates are not listed in current guidance. Check Microsoft AI resources billing guidance before changing the model; this page does not estimate cost.', Locked = true;
}
