unit HDThemaMinimap;

{$mode objfpc}{$H+}

{
  View: minimapa do arquivo, à direita do editor.

  É um painel ao lado do editor, dono dele o próprio editor. Desenha só as linhas que
  cabem na altura, com as cores do destaque de sintaxe, e acompanha a rolagem.
}

interface

uses
  Classes, SysUtils, Math, Types, TypInfo, LCLType, Controls, Graphics, SynEdit, SynEditTypes,
  SynEditHighlighter, SynGutterLineOverview;

type
  // Bloco escondido da faixa de visão geral, com a cor que a IDE deu a ele
  THiddenBand = record
    Hidden: Boolean;
    IDEColor: TColor;
    HiddenColor: TColor;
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
    FPageBand: THiddenBand;
    FSectionBand: THiddenBand;
    procedure HideBands;
    procedure RestoreBands;
    procedure EditorStatusChanged(Sender: TObject; Changes: TSynStatusChanges);
    function EditorReady: Boolean;
    function RowHeight: Integer;
    function LastTop: Integer;
    function FirstLine: Integer;
    procedure DrawLine(ALine, AY: Integer; AUseColors: Boolean; ABack: TColor);
    procedure DrawText(const AText: String; AColor: TColor; AY: Integer; var AColumn: Integer);
  protected
    procedure Paint; override;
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

{ Pode ser chamado a cada idle: só age quando algo mudou }
procedure SetHDThemaMinimap(AEditor: TSynEdit; AEnabled: Boolean);

implementation

type
  // TextView e TopView são protegidas no SynEdit
  TEditorAccess = class(TSynEdit)
  end;

const
  MapWidth = 110;    // a 96 DPI
  MapRowHeight = 3;  // a última linha de pixels de cada fileira fica vazia

function FindMinimap(AEditor: TSynEdit): THDThemaMinimap;
var
  I: Integer;
begin
  for I := 0 to AEditor.ComponentCount - 1 do
    if AEditor.Components[I] is THDThemaMinimap then
      Exit(THDThemaMinimap(AEditor.Components[I]));
  Result := nil;
end;

procedure SetHDThemaMinimap(AEditor: TSynEdit; AEnabled: Boolean);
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

{ THDThemaMinimap }

constructor THDThemaMinimap.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FEditor := AOwner as TSynEdit;
  FBuffer := TBitmap.Create;
  ControlStyle := ControlStyle + [csOpaque];
  TabStop := False;
  Width := Scale96ToFont(MapWidth);
  Align := alRight;
  FEditor.RegisterStatusChangedHandler(@EditorStatusChanged, [scTopLine, scLinesInWindow]);
end;

destructor THDThemaMinimap.Destroy;
begin
  // Se é o editor que está sendo destruído, a lista de avisos dele já não existe
  if not (csDestroying in FEditor.ComponentState) then
  begin
    FEditor.UnRegisterStatusChangedHandler(@EditorStatusChanged);
    RestoreBands;
  end;
  FBuffer.Free;
  inherited Destroy;
end;

{ Faixa ao lado da barra de rolagem }
function FindOverview(AEditor: TSynEdit): TSynGutterLineOverview;
var
  I: Integer;
begin
  for I := 0 to AEditor.RightGutter.Parts.Count - 1 do
    if AEditor.RightGutter.Parts[I] is TSynGutterLineOverview then
      Exit(TSynGutterLineOverview(AEditor.RightGutter.Parts[I]));
  Result := nil;
end;

{ Seções da unit (interface, implementation...). A classe é interna da IDE: só dá para
  reconhecê-la pelo nome. }
function IsSectionBand(AProvider: TSynGutterLineOverviewProvider): Boolean;
begin
  Result := AProvider.ClassNameIs('TIDESynGutterLOvProviderPascal');
end;

{ As seções ocupam blocos inteiros; assim cada uma vira só uma linha }
procedure SetSectionsAsLines(AProvider: TSynGutterLineOverviewProvider; AValue: Boolean);
var
  OldHeight: Integer;
begin
  if not IsPublishedProp(AProvider, 'SingleLine') or
     (GetOrdProp(AProvider, 'SingleLine') = Ord(AValue)) then
    Exit;
  SetOrdProp(AProvider, 'SingleLine', Ord(AValue));
  // A IDE só recalcula onde cada seção termina quando a altura muda
  OldHeight := AProvider.Height;
  AProvider.Height := OldHeight + 1;
  AProvider.Height := OldHeight;
end;

procedure HideBand(AProvider: TSynGutterLineOverviewProvider; ABackground: TColor;
  var ABand: THiddenBand);
begin
  // A IDE devolve a cor dela quando aplica as opções do editor
  if not ABand.Hidden or (AProvider.Color <> ABand.HiddenColor) then
    ABand.IDEColor := AProvider.Color;
  ABand.Hidden := True;
  ABand.HiddenColor := ABackground;
  AProvider.Color := ABackground;
end;

procedure RestoreBand(AProvider: TSynGutterLineOverviewProvider; var ABand: THiddenBand);
begin
  if ABand.Hidden and (AProvider.Color = ABand.HiddenColor) then
    AProvider.Color := ABand.IDEColor;
  ABand.Hidden := False;
end;

{ Ao lado do minimapa, os blocos cinza da faixa (trecho visível e seções da unit)
  parecem outra barra de rolagem. Ficam só as linhas modificadas e os marcadores. }
procedure THDThemaMinimap.HideBands;
var
  I: Integer;
  Overview: TSynGutterLineOverview;
  Provider: TSynGutterLineOverviewProvider;
begin
  Overview := FindOverview(FEditor);
  if Overview = nil then
    Exit;
  for I := 0 to Overview.Providers.Count - 1 do
  begin
    Provider := Overview.Providers[I];
    if Provider is TSynGutterLOvProviderCurrentPage then
      HideBand(Provider, Overview.MarkupInfo.Background, FPageBand)
    else if IsSectionBand(Provider) then
    begin
      SetSectionsAsLines(Provider, True);
      HideBand(Provider, Overview.MarkupInfo.Background, FSectionBand);
    end;
  end;
end;

procedure THDThemaMinimap.RestoreBands;
var
  I: Integer;
  Overview: TSynGutterLineOverview;
  Provider: TSynGutterLineOverviewProvider;
begin
  Overview := FindOverview(FEditor);
  if Overview = nil then
    Exit;
  for I := 0 to Overview.Providers.Count - 1 do
  begin
    Provider := Overview.Providers[I];
    if Provider is TSynGutterLOvProviderCurrentPage then
      RestoreBand(Provider, FPageBand)
    else if IsSectionBand(Provider) then
    begin
      RestoreBand(Provider, FSectionBand);
      SetSectionsAsLines(Provider, False);
    end;
  end;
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
  HideBands;
  if (Parent = nil) or not IsVisible then
    Exit;
  NeedPaint := (FTextStamp <> FEditor.ChangeStamp) or (FLineCount <> FEditor.Lines.Count) or
    (FHighlighter <> FEditor.Highlighter) or (FBackground <> FEditor.Color);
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
  Column := 2;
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
  ViewColor, Back: TColor;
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
      DrawLine(Line, Y, UseColors, Back);
      Inc(Line);
      Inc(Y, RowHeight);
    end;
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
