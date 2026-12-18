namespace DefaultPublisher;

page 50101 "AI Demand Forecast Date Range"
{
    ApplicationArea = All;
    Caption = 'Forecast History Date Range';
    PageType = StandardDialog;

    layout
    {
        area(Content)
        {
            group(History)
            {
                Caption = 'Sales History';

                field(HistoryStartDate; HistoryStartDate)
                {
                    ApplicationArea = All;
                    Caption = 'Start Date';
                    ToolTip = 'Specifies the first posting date to include in the sales history. The date is inclusive.';
                }
                field(HistoryEndDate; HistoryEndDate)
                {
                    ApplicationArea = All;
                    Caption = 'End Date';
                    ToolTip = 'Specifies the last posting date to include in the sales history. The date is inclusive.';
                }
            }
        }
    }

    trigger OnOpenPage()
    var
        FirstCurrentMonth: Date;
    begin
        if DefaultHistoryMonths = 0 then
            DefaultHistoryMonths := 24;

        FirstCurrentMonth := DMY2Date(1, Date2DMY(WorkDate(), 2), Date2DMY(WorkDate(), 3));
        HistoryStartDate := CalcDate(StrSubstNo('<-%1M>', DefaultHistoryMonths), FirstCurrentMonth);
        HistoryEndDate := CalcDate('<-1D>', FirstCurrentMonth);
    end;

    procedure SetDefaultHistoryMonths(HistoryMonths: Integer)
    begin
        DefaultHistoryMonths := HistoryMonths;
    end;

    procedure GetDateRange(var StartDate: Date; var EndDate: Date)
    begin
        StartDate := HistoryStartDate;
        EndDate := HistoryEndDate;
    end;

    var
        HistoryStartDate: Date;
        HistoryEndDate: Date;
        DefaultHistoryMonths: Integer;
}
