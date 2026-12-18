namespace DefaultPublisher;

table 50100 "AI Demand Forecast Buffer"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Location Code"; Code[10])
        {
            Caption = 'Location Code';
        }
        field(2; "Forecast Date"; Date)
        {
            Caption = 'Forecast Date';
        }
        field(3; "Forecast Quantity"; Decimal)
        {
            Caption = 'Forecast Quantity';
            DecimalPlaces = 0 : 5;
        }
    }

    keys
    {
        key(PK; "Location Code", "Forecast Date")
        {
            Clustered = true;
        }
    }
}
