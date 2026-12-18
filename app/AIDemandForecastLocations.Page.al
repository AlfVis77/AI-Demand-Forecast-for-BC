namespace DefaultPublisher;

page 50105 "AI Demand Forecast Locations"
{
    ApplicationArea = All;
    Caption = 'AI Demand Forecast Locations';
    PageType = List;
    SourceTable = "AI Demand Forecast Location";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Locations)
            {
                field("Location Code"; Rec."Location Code")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies a location included or excluded by the selection mode on AI Demand Forecast Setup.';
                }
            }
        }
    }
}
