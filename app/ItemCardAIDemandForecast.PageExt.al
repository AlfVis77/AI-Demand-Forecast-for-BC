namespace DefaultPublisher;

using Microsoft.Inventory.Item;

pageextension 50100 "AI Demand Forecast Item Card" extends "Item Card"
{
    actions
    {
        addlast(Processing)
        {
            action(GenerateAIDemandForecast)
            {
                ApplicationArea = All;
                Caption = 'Generate AI Demand Forecast';
                Image = Forecast;
                Promoted = true;
                PromotedCategory = Process;
                ToolTip = 'Generate a monthly demand forecast from posted sales by location for a date range you select.';

                trigger OnAction()
                var
                    ForecastManagement: Codeunit "AI Demand Forecast Mgt.";
                    DateRangePage: Page "AI Demand Forecast Date Range";
                    ForecastSetup: Record "AI Demand Forecast Setup";
                    HistoryStartDate: Date;
                    HistoryEndDate: Date;
                    ForecastSetupMissingErr: Label 'AI Demand Forecast Setup is not initialized. Ask an administrator to open the setup page or upgrade the extension.';
                begin
                    if not ForecastSetup.Get('') then
                        Error(ForecastSetupMissingErr);
                    DateRangePage.SetDefaultHistoryMonths(ForecastSetup.GetEffectiveHistoryMonths());
                    if DateRangePage.RunModal() <> Action::OK then
                        exit;

                    DateRangePage.GetDateRange(HistoryStartDate, HistoryEndDate);
                    ForecastManagement.GenerateForItem(Rec."No.", HistoryStartDate, HistoryEndDate);
                end;
            }
            action(AIDemandForecastSetup)
            {
                ApplicationArea = All;
                AccessByPermission = page "AI Demand Forecast Setup" = X;
                Caption = 'AI Demand Forecast Setup';
                Image = Setup;
                ToolTip = 'Configure the default forecast name, sales history filters, locations, and managed AI model.';

                trigger OnAction()
                var
                    ForecastSetupPage: Page "AI Demand Forecast Setup";
                begin
                    ForecastSetupPage.RunModal();
                end;
            }
        }
    }
}
