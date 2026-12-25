namespace DefaultPublisher;

using Microsoft.Inventory.Item;
using Microsoft.Inventory.Ledger;
using Microsoft.Inventory.Location;
using Microsoft.Manufacturing.Forecast;

permissionset 50100 "AI Demand Forecast"
{
    Assignable = true;
    Caption = 'AI Demand Forecast';

    Permissions =
        codeunit "AI Demand Forecast Mgt." = X,
        page "AI Demand Forecast Date Range" = X,
        page "AI Demand Forecast Details" = X,
        page "AI Demand Forecast Preview" = X,
        page "AI Demand Forecast Summary" = X,
        tabledata "AI Demand Forecast Buffer" = RIMD,
        tabledata "AI Demand Forecast History" = RIMD,
        tabledata "AI Demand Forecast Location" = R,
        tabledata "AI Demand Forecast Summary" = RIM,
        tabledata "AI Demand Forecast Setup" = R,
        tabledata Item = R,
        tabledata "Item Ledger Entry" = R,
        tabledata "Production Forecast Name" = RIM,
        tabledata "Production Forecast Entry" = RIM;
}
