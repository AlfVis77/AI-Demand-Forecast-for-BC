namespace DefaultPublisher;

table 50101 "AI Demand Forecast History"
{
    Access = Internal;
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Location Code"; Code[10])
        {
            Caption = 'Location Code';
        }
        field(2; "Period Start"; Date)
        {
            Caption = 'Period Start';
        }
        field(3; Quantity; Decimal)
        {
            Caption = 'Quantity';
            DecimalPlaces = 0 : 5;
        }
    }

    keys
    {
        key(PK; "Location Code", "Period Start")
        {
            Clustered = true;
        }
    }
}
