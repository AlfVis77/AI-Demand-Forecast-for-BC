namespace DefaultPublisher;

using Microsoft.Manufacturing.Forecast;

table 50103 "AI Demand Forecast Setup"
{
    Access = Internal;
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Primary Key"; Code[10])
        {
            Caption = 'Primary Key';
        }
        field(2; "Forecast Name"; Code[10])
        {
            Caption = 'Demand Forecast Name';
            TableRelation = "Production Forecast Name".Name;
        }
        field(3; "History Months"; Integer)
        {
            Caption = 'Default History Months';
            MaxValue = 24;
            MinValue = 0;
        }
        field(4; "Ignore Blank Location"; Boolean)
        {
            Caption = 'Ignore Blank Location';
        }
        field(5; "Ignore Sales Returns"; Boolean)
        {
            Caption = 'Ignore Sales Returns';
        }
        field(6; "Location Mode"; Enum "AI Forecast Location Mode")
        {
            Caption = 'Location Selection';
        }
        field(7; "Managed Model"; Enum "AI Demand Forecast Model")
        {
            Caption = 'Managed AI Model';
        }
    }

    keys
    {
        key(PK; "Primary Key")
        {
            Clustered = true;
        }
    }

    procedure GetOrCreate()
    var
        DefaultForecastNameTxt: Label 'AI-SALES', Locked = true;
    begin
        if not Get('') then begin
            Init();
            "Primary Key" := '';
            "Forecast Name" := DefaultForecastNameTxt;
            "History Months" := 24;
            if not Insert(true) then
                Get('');
        end;
    end;

    procedure GetEffectiveForecastName(): Code[10]
    var
        DefaultForecastNameTxt: Label 'AI-SALES', Locked = true;
    begin
        if "Forecast Name" = '' then
            exit(DefaultForecastNameTxt);

        exit("Forecast Name");
    end;

    procedure GetEffectiveHistoryMonths(): Integer
    begin
        if "History Months" = 0 then
            exit(24);

        exit("History Months");
    end;
}
