namespace DefaultPublisher;

using Microsoft.Inventory.Location;

table 50104 "AI Demand Forecast Location"
{
    Access = Internal;
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Location Code"; Code[10])
        {
            Caption = 'Location Code';
            TableRelation = Location.Code;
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
