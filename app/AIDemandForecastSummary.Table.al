namespace DefaultPublisher;

table 50102 "AI Demand Forecast Summary"
{
    Access = Internal;
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Location Code"; Code[10])
        {
            Caption = 'Location Code';
        }
        field(2; Explanation; Text[2048])
        {
            Caption = 'Forecast Explanation';
        }
    }

    keys
    {
        key(PK; "Location Code")
        {
            Clustered = true;
        }
    }
}
