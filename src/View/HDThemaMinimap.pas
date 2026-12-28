unit HDThemaMinimap;

{$mode objfpc}{$H+}

{
  View: minimapa do arquivo, à direita do editor.

  É um painel ao lado do editor, dono dele o próprio editor. Desenha só as linhas que
  cabem na altura, com as cores do destaque de sintaxe, e acompanha a rolagem.

  Também mostra as linhas modificadas e as marcas (marcadores, pontos de parada...), no
  lugar da faixa de visão geral da IDE, que fica escondida.
}

interface

uses
  Classes, SysUtils, Math, Types, LCLType, Controls, Graphics, SynEdit, SynEditTypes,
  SynEditHighlighter, SynEditMarks, SynGutter, SynGutterLineOverview;

type
  THDThemaMinimapMark = record
    Line: Integer;
    Color: TColor;
    Priority: Integer;
  end;

  THDThemaMinimap = class(TCustomControl)
  private
    FEditor: TSynEdit;
    FBuffer: TBitmap;
    FTextStamp: Int64;
    FLineCount: Integer;
    FHighlighter: TSynCustomHighlighter;
    FBackground: TColor;
    FScanPending: Boolean; // pintado sem cores: o destaque ainda não leu o arquivo
    FDragging: Boolean;
    FDragY: Integer;
    FDragTop: Integer;
    FOverviewHidden: Boolean;
    FMarks: array of THDThemaMinimapMark;
    FMarksStamp: QWord;
    FUnsavedColor: TColor;
    FSavedColor: TColor;
    procedure HideOverview;
    function MarksStamp: QWord;
    procedure ReadMarks;
    function MarkColor(ALine: Integer): TColor;
    function ModifiedColor(ALine: Integer): TColor;
    function HasRuler: Boolean;
    function RulerLeft: Integer;
    procedure DrawRuler;
    procedure EditorStatusChanged(Sender: TObject; Changes: TSynStatusChanges);
    function EditorReady: Boolean;
    function RowHeight: Integer;
    function LastTop: Integer;
    function FirstLine: Integer;
    procedure DrawLine(ALine, AY: Integer; AUseColors: Boolean; ABack: TColor);
    procedure DrawText(const AText: String; AColor: TColor; AY: Integer; var AColumn: Integer);
  protected
    procedure Paint; override;
    procedure Resize; override;
    procedure EraseBackground(DC: HDC); override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    function DoMouseWheel(Shift: TShiftState; WheelDelta: Integer;
      MousePos: TPoint): Boolean; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    // Acompanha o editor quando ele muda de aba ou de janela e repinta se preciso
    procedure Sync;
  end;

{ Pode ser chamado a cada idle: só age quando algo mudou. AWidth é em pixels a 96 DPI. }
procedure SetHDThemaMinimap(AEditor: TSynEdit; AEnabled: Boolean; AWidth: Integer);

implementation

type
  // TextView e TopView são protegidas no SynEdit
  TEditorAccess = class(TSynEdit)
  end;

  // AdjustColorForMark também
  TMarksAccess = class(TSynGutterLOvProviderBookmarks)
  end;

const
  // Medidas a 96 DPI
  MapRowHeight = 3;  // a última linha de pixels de cada fileira fica vazia
  MapBarWidth = 3;   // linhas modificadas, à esquerda
  MapRulerWidth = 6; // marcas do arquivo inteiro, à direita
  // O azul da IDE para os marcadores não aparece no fundo escuro
  BookmarkColor = $FF901E;

function FindMinimap(AEditor: TSynEdit): THDThemaMinimap;
var
  I: Integer;
begin
  for I := 0 to AEditor.ComponentCount - 1 do
    if AEditor.Components[I] is THDThemaMinimap then
      Exit(THDThemaMinimap(AEditor.Components[I]));
  Result := nil;
end;

procedure SetHDThemaMinimap(AEditor: TSynEdit; AEnabled: Boolean; AWidth: Integer);
var
  Map: THDThemaMinimap;
begin
  Map := FindMinimap(AEditor);
  if not AEnabled then
  begin
    Map.Free;
    Exit;
  end;
  if Map = nil then
    Map := THDThemaMinimap.Create(AEditor);
  Map.Width := Map.Scale96ToFont(AWidth);
  Map.Sync;
end;

{ Mistura APart% de AColor com ABack }
function Blend(AColor, ABack: TColor; APart: Integer): TColor;
begin
  AColor := ColorToRGB(AColor);
  ABack := ColorToRGB(ABack);
  Result := RGBToColor(
    (Red(AColor) * APart + Red(ABack) * (100 - APart)) div 100,
    (Green(AColor) * APart + Green(ABack) * (100 - APart)) div 100,
    (Blue(AColor) * APart + Blue(ABack) * (100 - APart)) div 100);
end;

{ Faixa de visão geral, ao lado da barra de rolagem }
function FindOverview(AEditor: TSynEdit): TSynGutterLineOverview;
var
  I: Integer;
begin
  for I := 0 to AEditor.RightGutter.Parts.Count - 1 do
    if AEditor.RightGutter.Parts[I] is TSynGutterLineOverview then
      Exit(TSynGutterLineOverview(AEditor.RightGutter.Parts[I]));
  Result := nil;
end;

procedure ShowOverview(AEditor: TSynEdit; AVisible: Boolean);
var
  I: Integer;
begin
  for I := 0 to AEditor.RightGutter.Parts.Count - 1 do
    if (AEditor.RightGutter.Parts[I] is TSynGutterLineOverview) or
       (AEditor.RightGutter.Parts[I] is TSynGutterSeparator) then
      AEditor.RightGutter.Parts[I].Visible := AVisible;
end;

{ THDThemaMinimap }

constructor THDThemaMinimap.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FEditor := AOwner as TSynEdit;
  FBuffer := TBitmap.Create;
  ControlStyle := ControlStyle + [csOpaque];
  TabStop := False;
  Align := alRight;
  FEditor.RegisterStatusChangedHandler(@EditorStatusChanged,
    [scTopLine, scLinesInWindow, scModified]);
end;

destructor THDThemaMinimap.Destroy;
begin
  // Se é o editor que está sendo destruído, a lista de avisos dele já não existe
  if not (csDestroying in FEditor.ComponentState) then
  begin
    FEditor.UnRegisterStatusChangedHandler(@EditorStatusChanged);
    if FOverviewHidden then
      ShowOverview(FEditor, True);
  end;
  FBuffer.Free;
  inherited Destroy;
end;

{ O minimapa mostra tudo o que a faixa mostrava. A IDE a exibe de novo quando aplica as
  opções do editor. }
procedure THDThemaMinimap.HideOverview;
var
  Overview: TSynGutterLineOverview;
begin
  Overview := FindOverview(FEditor);
  if (Overview = nil) or not Overview.Visible then
    Exit;
  ShowOverview(FEditor, False);
  FOverviewHidden := True;
end;

{ Muda quando uma marca é criada, removida, movida ou troca de estado }
function THDThemaMinimap.MarksStamp: QWord;
var
  I: Integer;
  Mark: TSynEditMark;
begin
  Result := FEditor.Marks.Count;
  {$push}{$Q-}{$R-}
  for I := 0 to FEditor.Marks.Count - 1 do
  begin
    Mark := FEditor.Marks[I];
    Result := Result * 31 + QWord(Mark.Line) * 4096 + QWord(Mark.ImageIndex) * 2 +
      QWord(Ord(Mark.Visible));
  end;
  {$pop}
end;

{ Cores das linhas modificadas e das marcas. São as da faixa da IDE, que continua a
  calculá-las mesmo escondida. }
procedure THDThemaMinimap.ReadMarks;
var
  I, Count, Priority: Integer;
  Overview: TSynGutterLineOverview;
  Provider: TSynGutterLineOverviewProvider;
  MarkProvider: TSynGutterLOvProviderBookmarks;
  Mark: TSynEditMark;
begin
  FUnsavedColor := clYellow;
  FSavedColor := clLime;
  MarkProvider := nil;
  Overview := FindOverview(FEditor);
  if Overview <> nil then
    for I := 0 to Overview.Providers.Count - 1 do
    begin
      Provider := Overview.Providers[I];
      if Provider is TSynGutterLOvProviderModifiedLines then
      begin
        FUnsavedColor := Provider.Color;
        FSavedColor := TSynGutterLOvProviderModifiedLines(Provider).ColorSaved;
      end
      else if Provider is TSynGutterLOvProviderBookmarks then
        MarkProvider := TSynGutterLOvProviderBookmarks(Provider);
    end;

  FMarksStamp := MarksStamp;
  Count := 0;
  SetLength(FMarks, FEditor.Marks.Count);
  for I := 0 to FEditor.Marks.Count - 1 do
  begin
    Mark := FEditor.Marks[I];
    if not Mark.Visible or (Mark.Line < 1) or (Mark.Line > FLineCount) then
      Continue;
    Priority := 0;
    FMarks[Count].Line := Mark.Line;
    FMarks[Count].Color := BookmarkColor;
    if (MarkProvider <> nil) and not Mark.IsBookmark then
    begin
      FMarks[Count].Color := MarkProvider.Color;
      TMarksAccess(MarkProvider).AdjustColorForMark(Mark, FMarks[Count].Color, Priority);
    end;
    FMarks[Count].Priority := Priority;
    Inc(Count);
  end;
  SetLength(FMarks, Count);
end;

{ Cor da marca mais importante da linha, ou clNone }
function THDThemaMinimap.MarkColor(ALine: Integer): TColor;
var
  I, Best: Integer;
begin
  Result := clNone;
  Best := Low(Integer);
  for I := 0 to High(FMarks) do
    if (FMarks[I].Line = ALine) and (FMarks[I].Priority >= Best) then
    begin
      Best := FMarks[I].Priority;
      Result := FMarks[I].Color;
    end;
end;

function THDThemaMinimap.ModifiedColor(ALine: Integer): TColor;
begin
  case FEditor.GetLineState(ALine - 1) of
    slsUnsaved: Result := FUnsavedColor;
    slsSaved: Result := FSavedColor;
  else
    Result := clNone;
  end;
end;

{ O arquivo não cabe inteiro: a coluna da direita mostra as marcas dele todo }
function THDThemaMinimap.HasRuler: Boolean;
begin
  Result := FEditor.Lines.Count > ClientHeight div RowHeight;
end;

function THDThemaMinimap.RulerLeft: Integer;
begin
  Result := ClientWidth - Scale96ToFont(MapRulerWidth);
end;

procedure THDThemaMinimap.DrawRuler;
var
  I: Integer;

  procedure DrawAt(ALine: Integer; AColor: TColor; ALeft, AHeight: Integer);
  var
    Y: Integer;
  begin
    if AColor = clNone then
      Exit;
    Y := Min(Int64(ALine - 1) * FBuffer.Height div FLineCount, FBuffer.Height - AHeight);
    FBuffer.Canvas.Brush.Color := AColor;
    FBuffer.Canvas.FillRect(ALeft, Y, FBuffer.Width, Y + AHeight);
  end;

begin
  FBuffer.Canvas.Brush.Color := FBackground;
  FBuffer.Canvas.FillRect(RulerLeft, 0, FBuffer.Width, FBuffer.Height);
  for I := 1 to FLineCount do
    DrawAt(I, ModifiedColor(I), (RulerLeft + FBuffer.Width) div 2, 2);
  for I := 0 to High(FMarks) do
    DrawAt(FMarks[I].Line, FMarks[I].Color, RulerLeft, RowHeight);
end;

procedure THDThemaMinimap.EditorStatusChanged(Sender: TObject; Changes: TSynStatusChanges);
begin
  Invalidate;
end;

function THDThemaMinimap.EditorReady: Boolean;
begin
  Result := not (csDestroying in FEditor.ComponentState) and (FEditor.Parent = Parent);
end;

procedure THDThemaMinimap.Sync;
var
  NeedPaint: Boolean;
begin
  if Parent <> FEditor.Parent then
    Parent := FEditor.Parent;
  HideOverview;
  if (Parent = nil) or not IsVisible then
    Exit;
  NeedPaint := (FTextStamp <> FEditor.ChangeStamp) or (FLineCount <> FEditor.Lines.Count) or
    (FHighlighter <> FEditor.Highlighter) or (FBackground <> FEditor.Color) or
    (FMarksStamp <> MarksStamp);
  if not NeedPaint and FScanPending and (FHighlighter <> nil) then
  begin
    FHighlighter.CurrentLines := TEditorAccess(FEditor).TextView;
    NeedPaint := not FHighlighter.NeedScan;
  end;
  if NeedPaint then
    Invalidate;
end;

function THDThemaMinimap.RowHeight: Integer;
begin
  Result := Max(2, Scale96ToFont(MapRowHeight));
end;

{ Maior valor de TopLine: o fim do arquivo encosta no fim da janela }
function THDThemaMinimap.LastTop: Integer;
begin
  Result := Max(1, FEditor.Lines.Count - FEditor.LinesInWindow + 1);
end;

{ Primeira linha do minimapa. Em arquivos que não cabem inteiros, ele rola junto. }
function THDThemaMinimap.FirstLine: Integer;
var
  Hidden: Integer;
begin
  Hidden := FEditor.Lines.Count - ClientHeight div RowHeight;
  if (Hidden <= 0) or (LastTop <= 1) then
    Exit(1);
  Result := 1 + EnsureRange(Round(Hidden * ((FEditor.TopLine - 1) / (LastTop - 1))), 0, Hidden);
end;

procedure THDThemaMinimap.Resize;
begin
  inherited Resize;
  Invalidate; // o Windows só manda pintar a parte nova
end;

procedure THDThemaMinimap.EraseBackground(DC: HDC);
begin
  // Paint cobre tudo; apagar antes só faria piscar
end;

procedure THDThemaMinimap.DrawText(const AText: String; AColor: TColor; AY: Integer;
  var AColumn: Integer);
var
  I, Start, Scale: Integer;

  procedure Flush;
  begin
    if AColumn > Start then
      FBuffer.Canvas.FillRect(Start * Scale, AY, AColumn * Scale, AY + RowHeight - 1);
  end;

begin
  Scale := Max(1, Scale96ToFont(1));
  FBuffer.Canvas.Brush.Color := AColor;
  Start := AColumn;
  for I := 1 to Length(AText) do
  begin
    if AColumn * Scale >= FBuffer.Width then
      Break;
    case AText[I] of
      #9, ' ':
        begin
          Flush;
          if AText[I] = #9 then
            AColumn := (AColumn div FEditor.TabWidth + 1) * FEditor.TabWidth
          else
            Inc(AColumn);
          Start := AColumn;
        end;
      #$80..#$BF: ; // continuação de um caractere UTF-8
    else
      Inc(AColumn);
    end;
  end;
  Flush;
end;

procedure THDThemaMinimap.DrawLine(ALine, AY: Integer; AUseColors: Boolean; ABack: TColor);
var
  Column: Integer;
  TextColor: TColor;
  Attri: TSynHighlighterAttributes;
begin
  Column := 5; // depois da barra das linhas modificadas
  if not AUseColors then
  begin
    DrawText(TEditorAccess(FEditor).TextView[ALine - 1],
      Blend(FEditor.Font.Color, ABack, 65), AY, Column);
    Exit;
  end;
  FHighlighter.StartAtLineIndex(ALine - 1);
  while not FHighlighter.GetEol and (Column < FBuffer.Width) do
  begin
    TextColor := clNone;
    Attri := FHighlighter.GetTokenAttribute;
    if Attri <> nil then
      TextColor := Attri.Foreground;
    if (TextColor = clNone) or (TextColor = clDefault) then
      TextColor := FEditor.Font.Color;
    DrawText(FHighlighter.GetToken, Blend(TextColor, ABack, 65), AY, Column);
    FHighlighter.Next;
  end;
end;

procedure THDThemaMinimap.Paint;
var
  Line, Y, First, TopVisible, BottomVisible: Integer;
  ViewColor, Back, LineColor: TColor;
  UseColors: Boolean;
begin
  if (ClientWidth <= 0) or (ClientHeight <= 0) then
    Exit;
  FBuffer.SetSize(ClientWidth, ClientHeight);
  FBackground := FEditor.Color;
  FBuffer.Canvas.Brush.Color := FBackground;
  FBuffer.Canvas.FillRect(0, 0, FBuffer.Width, FBuffer.Height);
  if EditorReady then
  begin
    FTextStamp := FEditor.ChangeStamp;
    FLineCount := FEditor.Lines.Count;
    FHighlighter := FEditor.Highlighter;
    UseColors := FHighlighter <> nil;
    FScanPending := False;
    if UseColors then
    begin
      // O mesmo colorizador atende vários editores
      FHighlighter.CurrentLines := TEditorAccess(FEditor).TextView;
      FScanPending := FHighlighter.NeedScan;
      UseColors := not FScanPending;
    end;

    // Trecho que está na tela. Linhas dobradas ou quebradas já entram na conta.
    ReadMarks;
    First := FirstLine;
    TopVisible := FEditor.TopLine;
    BottomVisible := FEditor.ScreenXYToTextXY(Point(1, Max(1, FEditor.LinesInWindow))).Y;
    ViewColor := Blend(FEditor.Font.Color, FBackground, 14);
    FBuffer.Canvas.Brush.Color := ViewColor;
    FBuffer.Canvas.FillRect(0, (TopVisible - First) * RowHeight, FBuffer.Width,
      (BottomVisible - First + 1) * RowHeight);

    Line := First;
    Y := 0;
    while (Line <= FLineCount) and (Y < FBuffer.Height) do
    begin
      Back := FBackground;
      if (Line >= TopVisible) and (Line <= BottomVisible) then
        Back := ViewColor;
      LineColor := MarkColor(Line);
      if LineColor <> clNone then
      begin
        Back := Blend(LineColor, Back, 60);
        FBuffer.Canvas.Brush.Color := Back;
        FBuffer.Canvas.FillRect(0, Y, FBuffer.Width, Y + RowHeight);
      end;
      DrawLine(Line, Y, UseColors, Back);
      LineColor := ModifiedColor(Line);
      if LineColor <> clNone then
      begin
        FBuffer.Canvas.Brush.Color := LineColor;
        FBuffer.Canvas.FillRect(0, Y, Scale96ToFont(MapBarWidth), Y + RowHeight);
      end;
      Inc(Line);
      Inc(Y, RowHeight);
    end;
    if HasRuler then
      DrawRuler;
  end;
  Canvas.Draw(0, 0, FBuffer);
end;

procedure THDThemaMinimap.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  Line, BottomVisible: Integer;
begin
  inherited MouseDown(Button, Shift, X, Y);
  if (Button <> mbLeft) or not EditorReady then
    Exit;
  if HasRuler and (X >= RulerLeft) then
    Line := EnsureRange(1 + Int64(Y) * FEditor.Lines.Count div ClientHeight, 1, FEditor.Lines.Count)
  else
    Line := FirstLine + Y div RowHeight;
  BottomVisible := FEditor.ScreenXYToTextXY(Point(1, Max(1, FEditor.LinesInWindow))).Y;
  // Fora do trecho visível, leva o editor até a linha clicada
  if (Line < FEditor.TopLine) or (Line > BottomVisible) then
    FEditor.TopLine := EnsureRange(Line - FEditor.LinesInWindow div 2, 1, LastTop);
  FDragging := True;
  FDragY := Y;
  FDragTop := FEditor.TopLine;
end;

procedure THDThemaMinimap.MouseMove(Shift: TShiftState; X, Y: Integer);
var
  Track: Integer;
begin
  inherited MouseMove(Shift, X, Y);
  if not FDragging or not EditorReady then
    Exit;
  // Quanto o trecho visível pode andar no minimapa, em pixels
  Track := Min(ClientHeight, FEditor.Lines.Count * RowHeight) - FEditor.LinesInWindow * RowHeight;
  if Track > 0 then
    FEditor.TopLine := EnsureRange(
      FDragTop + Round((Y - FDragY) * ((LastTop - 1) / Track)), 1, LastTop);
end;

procedure THDThemaMinimap.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  FDragging := False;
  inherited MouseUp(Button, Shift, X, Y);
end;

function THDThemaMinimap.DoMouseWheel(Shift: TShiftState; WheelDelta: Integer;
  MousePos: TPoint): Boolean;
begin
  Result := inherited DoMouseWheel(Shift, WheelDelta, MousePos);
  if Result or not EditorReady then
    Exit;
  TEditorAccess(FEditor).TopView := Max(1, TEditorAccess(FEditor).TopView -
    Sign(WheelDelta) * Max(1, Mouse.WheelScrollLines));
  Result := True;
end;

end.
