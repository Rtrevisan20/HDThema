unit HDThemaCompletion;

{$mode objfpc}{$H+}

{
  View: cores dos tipos (var, type, function...) na lista do autocompletar.

  A IDE usa cores fixas, feitas para fundo claro, e as inverte quando o contraste é
  baixo. Aqui a pintura continua sendo a da IDE, mas num Canvas que troca essas cores.
}

interface

uses
  Classes, StrUtils, Forms, Graphics, LCLIntf, SynCompletion;

{ Liga ou desliga as cores do tema Dark. Pode ser chamado a cada idle. }
procedure SetHDThemaCompletionColors(AEnabled: Boolean);

{ Cor do tema para o nome de um tipo, dada a cor da IDE, invertida ou não. Volta a
  mesma cor se o texto não for um tipo. }
function HDThemaCompletionColor(const AText: String; AColor: TColor): TColor;

implementation

type
  THDThemaCompletionCanvas = class(TCanvas)
  private
    FTypeDrawn: Boolean;
  public
    procedure TextOut(X, Y: Integer; const Text: String); override;
  end;

  // Pertence à janela da lista e guarda a pintura original da IDE
  THDThemaCompletionPainter = class(TComponent)
  private
    FOriginal: TSynBaseCompletionPaintItem;
    function PaintItem(const AKey: string; ACanvas: TCanvas; X, Y: Integer;
      Selected: Boolean; Index: Integer): Boolean;
  end;

  TTypeColor = record
    IDEColor, DarkColor: TColor;
  end;

const
  // DarkColor em BGR, como todo TColor
  TypeColors: array[0..7] of TTypeColor = (
    (IDEColor: clMaroon; DarkColor: $FEDC9C),  // var
    (IDEColor: clLime;   DarkColor: $B0C94E),  // type
    (IDEColor: clOlive;  DarkColor: $A8CEB5),  // const, enum, label
    (IDEColor: clTeal;   DarkColor: $AADCDC),  // function
    (IDEColor: clNavy;   DarkColor: $FFCD66),  // procedure, constructor, destructor
    (IDEColor: clRed;    DarkColor: $7187F4),  // método abstrato
    (IDEColor: clPurple; DarkColor: $C086C5),  // property
    (IDEColor: clGray;   DarkColor: $B4A59D)); // visibilidade menor, text, template

  // Só a cor não basta: o cinza invertido é igual ao branco de um texto comum.
  // unit, namespace e keyword ficam de fora, pois já usam a cor do texto.
  TypeNames: array[0..11] of String = ('var', 'type', 'const', 'function', 'procedure',
    'constructor', 'destructor', 'property', 'enum', 'label', 'text',
    'template');

var
  ColorsEnabled: Boolean = False;

function HDThemaCompletionColor(const AText: String; AColor: TColor): TColor;
var
  I: Integer;
begin
  Result := AColor;
  if not AnsiMatchStr(AText, TypeNames) then
    Exit;
  for I := Low(TypeColors) to High(TypeColors) do
    if (AColor = TypeColors[I].IDEColor) or (AColor = InvertColor(TypeColors[I].IDEColor)) then
      Exit(TypeColors[I].DarkColor);
end;

{ THDThemaCompletionCanvas }

procedure THDThemaCompletionCanvas.TextOut(X, Y: Integer; const Text: String);
begin
  // O tipo é o primeiro texto de cada item; o resto já segue as cores do editor
  if not FTypeDrawn then
    Font.Color := HDThemaCompletionColor(Text, Font.Color);
  FTypeDrawn := True;
  inherited TextOut(X, Y, Text);
end;

{ THDThemaCompletionPainter }

function THDThemaCompletionPainter.PaintItem(const AKey: string; ACanvas: TCanvas;
  X, Y: Integer; Selected: Boolean; Index: Integer): Boolean;
var
  Proxy: THDThemaCompletionCanvas;
  Saved: Integer;
begin
  if not ColorsEnabled then
    Exit(FOriginal(AKey, ACanvas, X, Y, Selected, Index));
  Saved := SaveDC(ACanvas.Handle);
  Proxy := THDThemaCompletionCanvas.Create;
  try
    Proxy.Handle := ACanvas.Handle;
    Proxy.Font := ACanvas.Font;
    Proxy.Brush := ACanvas.Brush;
    Result := FOriginal(AKey, Proxy, X, Y, Selected, Index);
  finally
    Proxy.Handle := 0; // o DC é do Canvas original
    Proxy.Free;
    RestoreDC(ACanvas.Handle, Saved);
  end;
end;

procedure InstallPainter(AForm: TSynBaseCompletionForm);
var
  I: Integer;
  Painter: THDThemaCompletionPainter;
begin
  if not Assigned(AForm.OnPaintItem) or
     (TObject(TMethod(AForm.OnPaintItem).Data) is THDThemaCompletionPainter) then
    Exit;
  Painter := nil;
  for I := 0 to AForm.ComponentCount - 1 do
    if AForm.Components[I] is THDThemaCompletionPainter then
      Painter := THDThemaCompletionPainter(AForm.Components[I]);
  if Painter = nil then
    Painter := THDThemaCompletionPainter.Create(AForm);
  Painter.FOriginal := AForm.OnPaintItem;
  AForm.OnPaintItem := @Painter.PaintItem;
end;

procedure SetHDThemaCompletionColors(AEnabled: Boolean);
var
  I: Integer;
begin
  ColorsEnabled := AEnabled;
  if not AEnabled then
    Exit; // quem já foi trocado passa a repassar tudo à IDE
  for I := 0 to Screen.CustomFormCount - 1 do
    if Screen.CustomForms[I] is TSynBaseCompletionForm then
      InstallPainter(TSynBaseCompletionForm(Screen.CustomForms[I]));
end;

end.
