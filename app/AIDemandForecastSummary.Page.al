namespace DefaultPublisher;

page 50103 "AI Demand Forecast Summary"
{
    ApplicationArea = All;
    Caption = 'Forecast Explanations';
    PageType = StandardDialog;
    SourceTable = "AI Demand Forecast Summary";
    SourceTableTemporary = true;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(Explanations)
            {
                field(ExplanationText; ExplanationText)
                {
                    ApplicationArea = All;
                    Editable = false;
                    MultiLine = true;
                    ShowCaption = false;
                    ToolTip = 'Summarizes each location forecast using evidence from the supplied sales history.';
                }
            }
        }
    }

    procedure SetSummaries(AssistantResponse: Text)
    var
        Response: JsonObject;
        ExplanationsToken: JsonToken;
        ExplanationToken: JsonToken;
        ExplanationObject: JsonObject;
        ValueToken: JsonToken;
        Explanations: JsonArray;
        ExplanationBuilder: TextBuilder;
        Index: Integer;
        LocationCode: Code[10];
        SummaryText: Text;
        InvalidSummaryErr: Label 'The returned response does not contain a valid forecast explanation for each location.';
    begin
        if not Response.ReadFrom(AssistantResponse) then
            Error(InvalidSummaryErr);
        if not Response.Get('location_explanations', ExplanationsToken) then
            Error(InvalidSummaryErr);

        Explanations := ExplanationsToken.AsArray();
        if Explanations.Count() = 0 then
            Error(InvalidSummaryErr);

        Rec.DeleteAll();
        for Index := 0 to Explanations.Count() - 1 do begin
            Explanations.Get(Index, ExplanationToken);
            ExplanationObject := ExplanationToken.AsObject();
            if not ExplanationObject.Get('location_code', ValueToken) then
                Error(InvalidSummaryErr);
            LocationCode := CopyStr(ValueToken.AsValue().AsText(), 1, MaxStrLen(LocationCode));
            if not ExplanationObject.Get('explanation', ValueToken) then
                Error(InvalidSummaryErr);
            SummaryText := ValueToken.AsValue().AsText();
            if (LocationCode = '') or (DelChr(SummaryText, '<>', ' ') = '') or
               (StrLen(SummaryText) > MaxStrLen(Rec.Explanation)) then
                Error(InvalidSummaryErr);

            if Index > 0 then
                ExplanationBuilder.AppendLine();
            ExplanationBuilder.Append('Location: ' + LocationCode);
            ExplanationBuilder.AppendLine();
            ExplanationBuilder.Append(SummaryText);

            Rec.Init();
            Rec."Location Code" := LocationCode;
            Rec.Explanation := SummaryText;
            Rec.Insert();
        end;

        ExplanationText := ExplanationBuilder.ToText();
    end;

    var
        ExplanationText: Text;
}
