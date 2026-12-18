namespace DefaultPublisher;

using Microsoft.Inventory.Location;
using Microsoft.Manufacturing.Forecast;

permissionset 50101 "AI DEMAND FCST SETUP"
{
    Assignable = true;
    Caption = 'AI Demand Forecast Setup';

    Permissions =
        page "AI Demand Forecast Locations" = X,
        page "AI Demand Forecast Setup" = X,
        tabledata "AI Demand Forecast Location" = RIM,
        tabledata "AI Demand Forecast Setup" = RIM,
        tabledata Location = R,
        tabledata "Production Forecast Name" = R;
}
