unit HDThemaLook;

{$mode objfpc}{$H+}

{
  View: personalizações que a IDE não oferece nas opções dela:

  - fonte do editor pelo HDTemas, sem desfazer o zoom (Ctrl + roda do mouse);
  - formato e espessura do cursor do editor;
  - fonte da janela Mensagens e do Inspetor de Objetos.

  Os procedimentos podem ser chamados a cada idle: só agem quando algo mudou.
}

interface

uses
  Classes, Controls, Graphics, SynEdit, SynEditPointClasses,
  ObjectInspector;

type
  THDThemaEditorLook = record
    // Aumenta a cada mudança nas opções, para os editores se atualizarem
    Version: Integer;
    FontEnabled: Boolean;
    FontName: String;
    FontSize: Integer;
    // Fonte das opções da IDE, devolvida quando a do HDThema é desligada
    IDEFontName: String;
    IDEFontSize: Integer;
    CaretShape: TSynCaretType;
    CaretWidth: Integer; // em pixels, só para ctVerticalLine
  end;

const
  HDThemaDefaultCaretWidth = 2; // a do SynEdit
  // Nome e tamanho que a LCL entende como "a fonte do sistema"
  HDThemaSystemFontName = 'default';
  HDThemaSystemFontSize = 0;

procedure ApplyHDThemaEditorLook(AEditor: TSynEdit; const ALook: THDThemaEditorLook);
procedure SetHDThemaMessagesFont(AWindow: TWinControl; const AName: String; ASize: Integer);
procedure SetHDThemaInspectorFont(AInspector: TObjectInspectorDlg; const AName: String;
  ASize: Integer);

implementation

type
  // Guarda no próprio editor o que já foi aplicado nele
  THDThemaEditorMark = class(TComponent)
  public
    Version: Integer;
    FontApplied: Boolean;
  end;

  THDThemaLookHack = class(TControl)
  end;

function EditorMark(AEditor: TSynEdit): THDThemaEditorMark;
var
  I: Integer;
begin
  for I := 0 to AEditor.ComponentCount - 1 do
    if AEditor.Components[I] is THDThemaEditorMark then
      Exit(THDThemaEditorMark(AEditor.Components[I]));
  Result := THDThemaEditorMark.Create(AEditor);
end;

function SameFont(AFont: TFont; const AName: String; ASize: Integer): Boolean;
begin
  Result := (AFont.Name = AName) and (AFont.Size = ASize);
end;

procedure SetFont(AFont: TFont; const AName: String; ASize: Integer);
begin
  AFont.Size := ASize;
  AFont.Name := AName;
end;

procedure ApplyCaret(AEditor: TSynEdit; const ALook: THDThemaEditorLook);
begin
  if ALook.CaretWidth = HDThemaDefaultCaretWidth then
    AEditor.SetCaretTypeSize(ctVerticalLine, 0, 0, 0, 0) // medidas do SynEdit
  else
    AEditor.SetCaretTypeSize(ctVerticalLine, ALook.CaretWidth, 0, -1, 0);
  AEditor.InsertCaret := ALook.CaretShape;
  // No modo de sobrescrita o cursor tem que continuar diferente do de inserção
  if ALook.CaretShape = ctBlock then
    AEditor.OverwriteCaret := ctHorizontalLine
  else
    AEditor.OverwriteCaret := ctBlock;
end;

procedure ApplyHDThemaEditorLook(AEditor: TSynEdit; const ALook: THDThemaEditorLook);
var
  Mark: THDThemaEditorMark;
  IsNew: Boolean;
begin
  Mark := EditorMark(AEditor);
  IsNew := Mark.Version <> ALook.Version;
  if ALook.FontEnabled then
  begin
    // Outro nome: a IDE reaplicou a fonte dela. Só o tamanho diferente é o zoom do
    // usuário, e fica como está.
    if (IsNew and not SameFont(AEditor.Font, ALook.FontName, ALook.FontSize)) or
       (AEditor.Font.Name <> ALook.FontName) then
      SetFont(AEditor.Font, ALook.FontName, ALook.FontSize);
    Mark.FontApplied := True;
  end
  else if Mark.FontApplied then
  begin
    SetFont(AEditor.Font, ALook.IDEFontName, ALook.IDEFontSize);
    Mark.FontApplied := False;
  end;
  if IsNew then
  begin
    ApplyCaret(AEditor, ALook);
    Mark.Version := ALook.Version;
  end;
end;

procedure SetHDThemaMessagesFont(AWindow: TWinControl; const AName: String; ASize: Integer);
var
  I: Integer;
  Control: TControl;
begin
  if AWindow = nil then
    Exit;
  for I := 0 to AWindow.ControlCount - 1 do
  begin
    Control := AWindow.Controls[I];
    if not (Control is TWinControl) then
      Continue;
    // A classe é interna da IDE: só dá para reconhecê-la pelo nome
    if not Control.ClassNameIs('TMessagesCtrl') then
      SetHDThemaMessagesFont(TWinControl(Control), AName, ASize)
    else if not SameFont(THDThemaLookHack(Control).Font, AName, ASize) then
    begin
      SetFont(THDThemaLookHack(Control).Font, AName, ASize);
      // A altura das linhas só é calculada quando a janela do controle é criada
      if TWinControl(Control).HandleAllocated then
        RecreateWnd(TWinControl(Control));
    end;
  end;
end;

procedure SetHDThemaInspectorFont(AInspector: TObjectInspectorDlg; const AName: String;
  ASize: Integer);
var
  Page: TObjectInspectorPage;
  Grid: TOICustomPropertyGrid;
begin
  if AInspector = nil then
    Exit;
  for Page := Low(TObjectInspectorPage) to High(TObjectInspectorPage) do
  begin
    Grid := AInspector.GridControl[Page];
    if (Grid = nil) or SameFont(Grid.NameFont, AName, ASize) then
      Continue;
    SetFont(Grid.NameFont, AName, ASize);
    SetFont(Grid.ValueFont, AName, ASize);
    SetFont(Grid.DefaultValueFont, AName, ASize);
    SetFont(Grid.HighlightFont, AName, ASize);
    SetFont(Grid.Font, AName, ASize);
    if not Grid.HandleAllocated then
      Continue;
    // Refaz a lista: a altura das linhas é medida com a fonte do Canvas
    Grid.Canvas.Font := Grid.NameFont;
    Grid.BuildPropertyList;
  end;
  if (AInspector.ComponentTree <> nil) and
     not SameFont(AInspector.ComponentTree.Font, AName, ASize) then
    SetFont(AInspector.ComponentTree.Font, AName, ASize);
end;

end.
