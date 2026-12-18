namespace DefaultPublisher;

enum 50100 "AI Forecast Location Mode"
{
    Extensible = false;

    value(0; All)
    {
        Caption = 'All Locations';
    }
    value(1; "Include Selected")
    {
        Caption = 'Include Selected';
    }
    value(2; "Exclude Selected")
    {
        Caption = 'Exclude Selected';
    }
}
