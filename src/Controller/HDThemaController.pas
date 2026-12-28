unit HDThemaController;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, Graphics, Forms, Dialogs, SrcEditorIntf,
  ObjectInspector,
  IDECommands, IDEDialogs, LazIDEIntf, IDEMsgIntf, FormEditingIntf,
  SynEdit, SynEditPointClasses, SynGutter, SynGutterLineOverview,
  HDThemaModel, HDThemaDarkColors, HDThemaOptions, HDThemaEditorScheme,
  HDThemaFonts, HDThemaControls, HDThemaLineWrap, HDThemaLook,
  HDThemaMinimap, HDThemaCompletion, uMetaDarkStyle, uDarkStyleParams;

type
  THDThemaController = class
  private
    FModel: THDThemaModel;
    FFontsPending: Boolean;
    FFontResetPending: Boolean; // limpar a fonte ao fechar a IDE
    // Reconstrução da IDE (necessária para aplicar as LIGADURAS, que são
    // uma diretiva de compilação do SynEdit)
    FRebuildPending: Boolean;   // solicitada, aguardando os diálogos fecharem
    FRebuildInProgress: Boolean; // rebuild já disparado
    FRebuildSuccess: Boolean;   // resultado do último rebuild
    FLineWrapFailed: Boolean;   // não tenta de novo nesta sessão
    FLook: THDThemaEditorLook;  // fonte e cursor dos editores
    FLookFailed: Boolean;
    FMinimapFailed: Boolean;
    FCompletionFailed: Boolean;
    FPanelFontApplied: Boolean;
    FIDEOptionsOpen: Boolean;
    procedure ApplyThemeToIDE(APalette: TColorPalette);
    procedure PaintControl(AControl: TControl; const APalette: TColorPalette);
    procedure FixBlueControls(AControl: TControl);
    procedure ApplyLookLive;
    procedure ApplyEditorLookLive;
    procedure ApplyPanelFontLive;
    procedure ApplyRightGutterColorsLive;
    procedure ApplyLineWrapLive;
    procedure ApplyMinimapLive;
    procedure ApplyCompletionColorsLive;
    function HasVisibleModalForm: Boolean;
    function IsIDEOptionsOpen: Boolean;
    procedure DoStartIDERebuild(AData: PtrInt);
    procedure DoShowRebuildResult(AData: PtrInt);
    procedure DoRestartIDE;
    procedure HandleIDEClose(Sender: TObject);
    procedure HandleLazarusBuilt(Sender: TObject; BuildSuccessful: Boolean);
  public
    constructor Create;
    destructor Destroy; override;
    procedure ChangeTheme(ATheme: TThemeType);
    procedure ApplyWidgetsetTheme(ATheme: TThemeType);
    procedure ApplyEditorScheme(ATheme: TThemeType);
    procedure RestoreIDESettings;
    procedure RefreshLook;
    procedure RequestIDERebuild;
    procedure HandleFormVisible(Sender: TObject; Form: TCustomForm);
    procedure HandleIdleFixBlue(Sender: TObject; var Done: Boolean);
    property Model: THDThemaModel read FModel;
  end;

var
  // Instância global do Controller, criada automaticamente
  HDThemaCtrl: THDThemaController = nil;

implementation

resourcestring
  RSHDTemasRebuildTitle = 'HDTemas';
  RSHDTemasRebuildOk = 'A IDE foi reconstruida com sucesso.' + LineEnding +
    LineEnding + 'Reinicie a IDE agora para aplicar a mudanca no editor?';
  RSHDTemasRebuildFailed = 'A reconstrucao da IDE falhou. As ligaduras serao ' +
    'aplicadas na proxima vez que a IDE for reconstruida com sucesso.';

type
  // Hack para acessar propriedades protegidas de TControl
  // (Color, Font, ParentColor e ParentFont são "protected" na LCL)
  THDThemaControlHack = class(TControl)
  end;

{ THDThemaController }

constructor THDThemaController.Create;
begin
  inherited Create;
  FModel := THDThemaModel.Create;
  FFontsPending := True;      // instala as fontes no primeiro idle
  FFontResetPending := False;
  FRebuildPending := False;
  FRebuildInProgress := False;
  FRebuildSuccess := False;
end;

destructor THDThemaController.Destroy;
begin
  if FRebuildInProgress and (LazarusIDE <> nil) then
    LazarusIDE.RemoveHandlerOnLazarusBuildingFinished(@HandleLazarusBuilt);
  FModel.Free;
  inherited Destroy;
end;

{ Reconstrução da IDE (ligaduras) }

procedure THDThemaController.RequestIDERebuild;
begin
  if FRebuildInProgress then Exit;
  FRebuildPending := True;
  HDLog('Ligaduras: reconstrucao da IDE solicitada (aguardando fechar os dialogos)');
end;

function THDThemaController.HasVisibleModalForm: Boolean;
var
  I: Integer;
  F: TCustomForm;
begin
  Result := False;
  for I := 0 to Screen.FormCount - 1 do
  begin
    F := Screen.Forms[I];
    if (F <> nil) and F.Visible and (fsModal in F.FormState) then
      Exit(True);
  end;
end;

procedure THDThemaController.DoStartIDERebuild(AData: PtrInt);
begin
  if FRebuildInProgress then Exit;
  if LazarusIDE = nil then Exit;
  FRebuildInProgress := True;
  HDLog('Ligaduras: iniciando reconstrucao da IDE (ecBuildLazarus)');
  LazarusIDE.AddHandlerOnLazarusBuildingFinished(@HandleLazarusBuilt);
  // Comando "Build Lazarus with Current Profile" da IDE. É o ÚNICO caminho
  // para recompilar o SynEdit sem a diretiva (o exe em uso precisa ser
  // trocado pela própria IDE, com backup do antigo).
  if not ExecuteIDECommand(nil, ecBuildLazarus) then
  begin
    LazarusIDE.RemoveHandlerOnLazarusBuildingFinished(@HandleLazarusBuilt);
    FRebuildInProgress := False;
    HDLog('Ligaduras: IDE ocupada - reconstrucao NAO iniciada');
    IDEMessageDialog(RSHDTemasRebuildTitle,
      'A IDE estava ocupada e a reconstrucao nao foi iniciada.' + LineEnding +
      'Use o menu Ferramentas -> "Build Lazarus with Current Profile" e reinicie a IDE.',
      mtInformation, [mbOk]);
  end;
end;

procedure THDThemaController.HandleLazarusBuilt(Sender: TObject;
  BuildSuccessful: Boolean);
begin
  LazarusIDE.RemoveHandlerOnLazarusBuildingFinished(@HandleLazarusBuilt);
  FRebuildInProgress := False;
  FRebuildSuccess := BuildSuccessful;
  if BuildSuccessful then
    HDLog('Ligaduras: reconstrucao da IDE concluida')
  else
    HDLog('Ligaduras: reconstrucao da IDE FALHOU');
  // Fora do handler de build: o build ainda está finalizando quando este
  // handler roda (diálogos/reinício aqui são arriscados)
  Application.QueueAsyncCall(@DoShowRebuildResult, 0);
end;

procedure THDThemaController.DoShowRebuildResult(AData: PtrInt);
begin
  if not FRebuildSuccess then
  begin
    IDEMessageDialog(RSHDTemasRebuildTitle, RSHDTemasRebuildFailed,
      mtWarning, [mbOk]);
    Exit;
  end;
  if IDEMessageDialog(RSHDTemasRebuildTitle, RSHDTemasRebuildOk,
    mtConfirmation, [mbYes, mbNo]) = mrYes then
    DoRestartIDE;
end;

procedure THDThemaController.DoRestartIDE;
begin
  if LazarusIDE = nil then Exit;
  HDLog('Ligaduras: reiniciando a IDE');
  ExecuteIDECommand(nil, ecRestart);
end;

procedure THDThemaController.ChangeTheme(ATheme: TThemeType);
var
  Palette: TColorPalette;
begin
  FModel.SetTheme(ATheme);
  Palette := FModel.GetCurrentPalette;
  
  ApplyThemeToIDE(Palette);
end;

procedure THDThemaController.ApplyWidgetsetTheme(ATheme: TThemeType);
{$IFDEF MSWINDOWS}
var
  CS: TDSColors;
{$ENDIF}
begin
{$IFDEF MSWINDOWS}
  // Tema Light = visual padrão do Windows/LCL, não há o que aplicar
  if ATheme <> ttDark then
    Exit;
  // Força o modo escuro do Windows 10/11 e aplica a paleta Dark
  // "Delphi" do HDThema no nível do widgetset da LCL. Isso pinta
  // menus, barras de título, bordas, tooltips e controles nativos.
  PreferredAppMode := pamForceDark;
  CS := BuildHDThemaDarkColors;
  ApplyMetaDarkStyle(CS);
{$ENDIF}
end;

procedure THDThemaController.ApplyEditorScheme(ATheme: TThemeType);
begin
  if ATheme = ttDark then
  begin
    // Garante o esquema instalado e seleciona-o para todas as linguagens
    EnsureHDThemaEditorSchemeInstalled;
    // Na primeira aplicação, guarda o esquema que estava ativo antes
    // do HDThema, para restaurá-lo quando o tema voltar a ser Light
    if HDThemaOpt.FallbackEditorScheme = '' then
    begin
      HDThemaOpt.FallbackEditorScheme := GetHDThemaEditorSchemeSelection;
      if (HDThemaOpt.FallbackEditorScheme = '') or
         (HDThemaOpt.FallbackEditorScheme = HDThemaSchemeName) then
        HDThemaOpt.FallbackEditorScheme := 'Default';
      HDThemaOpt.Save;
    end;
    SetHDThemaEditorSchemeSelection(HDThemaSchemeName);
  end
  else if HDThemaOpt.FallbackEditorScheme <> '' then
    // Tema Light: restaura o esquema anterior ao HDThema
    SetHDThemaEditorSchemeSelection(HDThemaOpt.FallbackEditorScheme);
end;

procedure THDThemaController.HandleFormVisible(Sender: TObject;
  Form: TCustomForm);
var
  Palette: TColorPalette;
begin
  if (FModel = nil) or (Form = nil) then Exit;
  if FModel.CurrentTheme <> ttDark then Exit;
  if not Form.Visible then Exit;
  if csDesigning in Form.ComponentState then Exit;
  // Pinta formulários que a IDE criar/exibir depois do boot
  // (ex.: diálogos e páginas de Opções recriadas a cada abertura)
  Palette := FModel.GetCurrentPalette;
  PaintControl(Form, Palette);
end;

procedure THDThemaController.HandleIdleFixBlue(Sender: TObject; var Done: Boolean);
var
  I: Integer;
  Form: TCustomForm;
begin
  if FModel = nil then Exit;

  // Reconstrução pendente (ligaduras): só dispara quando nenhum diálogo
  // modal estiver aberto (ex.: o próprio diálogo de Opções, cujo OK
  // acabou de solicitar o rebuild)
  if FRebuildPending and (not FRebuildInProgress) and (LazarusIDE <> nil)
     and (not HasVisibleModalForm) then
  begin
    FRebuildPending := False;
    Application.QueueAsyncCall(@DoStartIDERebuild, 0);
  end;

  // Retry único da instalação de fontes: durante o boot handler o
  // PackageEditingInterface ainda é nil (confirmado no HDThema.log);
  // no primeiro idle a IDE já está de pé e a API funciona.
  if FFontsPending then
  begin
    FFontsPending := False;
    InstallHDThemaFonts;
  end;

  // Fontes e cursor AO VIVO: cobre também editores de novas abas
  ApplyLookLive;

  // Faixa de visão geral, ao lado da barra de rolagem do editor
  ApplyRightGutterColorsLive;

  // Quebra visual de linha na margem direita
  ApplyLineWrapLive;
  ApplyMinimapLive;
  ApplyCompletionColorsLive;

  // O hover dos "link labels" da IDE restaura o clBlue via MouseLeave;
  // este scanner traz de volta a cor de link do tema (apenas no Dark).
  if FModel.CurrentTheme = ttDark then
    for I := 0 to Screen.FormCount - 1 do
    begin
      Form := Screen.Forms[I];
      if (Form <> nil) and Form.Visible and
         not (csDesigning in Form.ComponentState) then
        FixBlueControls(Form);
    end;
end;

procedure THDThemaController.RefreshLook;
const
  Shapes: array[THDThemaCaretShape] of TSynCaretType =
    (ctVerticalLine, ctBlock, ctHalfBlock, ctHorizontalLine);
begin
  if HDThemaOpt = nil then
    Exit;
  Inc(FLook.Version);
  FLook.FontEnabled := HDThemaOpt.EditorFontEnabled;
  FLook.FontName := HDThemaOpt.EditorFontName;
  FLook.FontSize := HDThemaOpt.EditorFontSize;
  FLook.CaretShape := Shapes[HDThemaOpt.CaretShape];
  FLook.CaretWidth := HDThemaOpt.CaretWidth;
  if FLook.FontEnabled then
    FFontResetPending := False
  else
    GetIDEEditorFont(FLook.IDEFontName, FLook.IDEFontSize);
end;

function THDThemaController.IsIDEOptionsOpen: Boolean;
var
  I: Integer;
begin
  for I := 0 to Screen.FormCount - 1 do
    if Screen.Forms[I].ClassNameIs('TIDEOptionsDialog') and Screen.Forms[I].Visible then
      Exit(True);
  Result := False;
end;

procedure THDThemaController.ApplyLookLive;
var
  OptionsOpen: Boolean;
begin
  if FLookFailed or (HDThemaOpt = nil) then
    Exit;
  try
    // O OK das opções faz a IDE reaplicar a fonte dela em todos os editores
    OptionsOpen := IsIDEOptionsOpen;
    if (FLook.Version = 0) or (FIDEOptionsOpen and not OptionsOpen) then
      RefreshLook;
    FIDEOptionsOpen := OptionsOpen;
    ApplyEditorLookLive;
    ApplyPanelFontLive;
  except
    on E: Exception do
    begin
      FLookFailed := True;
      HDLog('Fontes e cursor: ERRO - ' + E.ClassName + ': ' + E.Message);
    end;
  end;
end;

procedure THDThemaController.ApplyEditorLookLive;
var
  I: Integer;
  Ed: TSourceEditorInterface;
begin
  if SourceEditorManagerIntf = nil then
    Exit;
  for I := 0 to SourceEditorManagerIntf.SourceEditorCount - 1 do
  begin
    Ed := SourceEditorManagerIntf.SourceEditors[I];
    if (Ed <> nil) and (Ed.EditorControl is TSynEdit) then
      ApplyHDThemaEditorLook(TSynEdit(Ed.EditorControl), FLook);
  end;
end;

procedure THDThemaController.ApplyPanelFontLive;
var
  FontName: String;
  FontSize: Integer;
  Inspector: TObjectInspectorDlg;
begin
  // Sem a opção, só mexe nos painéis para desfazer o que foi aplicado
  if not (HDThemaOpt.PanelFontEnabled or FPanelFontApplied) then
    Exit;
  if HDThemaOpt.PanelFontEnabled then
  begin
    FontName := HDThemaOpt.PanelFontName;
    FontSize := HDThemaOpt.PanelFontSize;
  end
  else
  begin
    FontName := HDThemaSystemFontName;
    FontSize := HDThemaSystemFontSize;
  end;
  SetHDThemaMessagesFont(IDEMessagesWindow, FontName, FontSize);
  Inspector := nil;
  if FormEditingHook <> nil then
    Inspector := FormEditingHook.GetCurrentObjectInspector;
  SetHDThemaInspectorFont(Inspector, FontName, FontSize);
  FPanelFontApplied := HDThemaOpt.PanelFontEnabled;
end;

procedure THDThemaController.ApplyRightGutterColorsLive;
var
  I, J: Integer;
  Ed: TSourceEditorInterface;
  Syn: TSynEdit;
  Separator: TSynGutterSeparator;
begin
  if (FModel.CurrentTheme <> ttDark) or (SourceEditorManagerIntf = nil) then
    Exit;
  // A IDE só aplica o esquema de cores nas partes da calha ESQUERDA. Na
  // direita, o fundo e os separadores ficam com o claro fixo do SynEdit:
  // aqui eles recebem as cores que o esquema deu à esquerda.
  for I := 0 to SourceEditorManagerIntf.SourceEditorCount - 1 do
  begin
    Ed := SourceEditorManagerIntf.SourceEditors[I];
    if (Ed = nil) or not (Ed.EditorControl is TSynEdit) then
      Continue;
    Syn := TSynEdit(Ed.EditorControl);
    Separator := Syn.Gutter.SeparatorPart;
    for J := 0 to Syn.RightGutter.Parts.Count - 1 do
      if Syn.RightGutter.Parts[J] is TSynGutterLineOverview then
        Syn.RightGutter.Parts[J].MarkupInfo.Background := Syn.Gutter.Color
      else if Syn.RightGutter.Parts[J] is TSynGutterSeparator then
      begin
        Syn.RightGutter.Parts[J].MarkupInfo.Background := Syn.Gutter.Color;
        // Com o minimapa, a linha entre o texto e a faixa some no fundo
        if (HDThemaOpt <> nil) and HDThemaOpt.MinimapEnabled then
          Syn.RightGutter.Parts[J].MarkupInfo.Foreground := Syn.Gutter.Color
        else if Separator <> nil then
          Syn.RightGutter.Parts[J].MarkupInfo.Foreground :=
            Separator.MarkupInfo.Foreground;
      end;
  end;
end;

procedure THDThemaController.ApplyMinimapLive;
var
  I: Integer;
  Ed: TSourceEditorInterface;
begin
  if FMinimapFailed or (HDThemaOpt = nil) or (SourceEditorManagerIntf = nil) then
    Exit;
  try
    for I := 0 to SourceEditorManagerIntf.SourceEditorCount - 1 do
    begin
      Ed := SourceEditorManagerIntf.SourceEditors[I];
      if (Ed <> nil) and (Ed.EditorControl is TSynEdit) then
        SetHDThemaMinimap(TSynEdit(Ed.EditorControl), HDThemaOpt.MinimapEnabled);
    end;
  except
    on E: Exception do
    begin
      FMinimapFailed := True;
      HDLog('Minimapa: ERRO - ' + E.ClassName + ': ' + E.Message);
    end;
  end;
end;

procedure THDThemaController.ApplyCompletionColorsLive;
begin
  if FCompletionFailed then
    Exit;
  try
    SetHDThemaCompletionColors(FModel.CurrentTheme = ttDark);
  except
    on E: Exception do
    begin
      FCompletionFailed := True;
      HDLog('Cores do autocompletar: ERRO - ' + E.ClassName + ': ' + E.Message);
    end;
  end;
end;

procedure THDThemaController.ApplyLineWrapLive;
var
  I: Integer;
  Ed: TSourceEditorInterface;
  Syn: TSynEdit;
begin
  if FLineWrapFailed or (HDThemaOpt = nil) or (SourceEditorManagerIntf = nil) then
    Exit;
  try
    for I := 0 to SourceEditorManagerIntf.SourceEditorCount - 1 do
    begin
      Ed := SourceEditorManagerIntf.SourceEditors[I];
      if (Ed = nil) or not (Ed.EditorControl is TSynEdit) then
        Continue;
      Syn := TSynEdit(Ed.EditorControl);
      // Acompanha a margem das opções da IDE. Desligada, continua no editor sem
      // quebrar nada: removê-la de um editor aberto causa falha no SynEdit.
      if HDThemaOpt.LineWrapEnabled then
        SetHDThemaLineWrap(Syn, Syn.RightEdge)
      else
        SetHDThemaLineWrap(Syn, 0);
    end;
  except
    on E: Exception do
    begin
      FLineWrapFailed := True;
      HDLog('Quebra de linha: ERRO - ' + E.ClassName + ': ' + E.Message);
    end;
  end;
end;

procedure THDThemaController.FixBlueControls(AControl: TControl);
var
  I: Integer;
  WinCtrl: TWinControl;
begin
  if AControl = nil then Exit;
  if csDesigning in AControl.ComponentState then Exit;
  if THDThemaControlHack(AControl).Font.Color = clBlue then
    THDThemaControlHack(AControl).Font.Color :=
      FModel.GetCurrentPalette.LinkColor;
  // Borda do combobox e seleção das listas (inclusive das páginas criadas
  // depois de o formulário já estar aberto)
  FixHDThemaControl(AControl);
  if AControl is TWinControl then
  begin
    WinCtrl := TWinControl(AControl);
    for I := 0 to WinCtrl.ControlCount - 1 do
      FixBlueControls(WinCtrl.Controls[I]);
  end;
end;

procedure THDThemaController.HandleIDEClose(Sender: TObject);
begin
  if FFontResetPending then
    ResetHDThemaEditorFont;
end;

procedure THDThemaController.RestoreIDESettings;
begin
  // Editor: esquema de volta ao padrão da IDE + remove o arquivo HDThema
  SetHDThemaEditorSchemeSelection('Default');
  DeleteHDThemaEditorScheme;
  // Fonte do editor: remove a nossa (a IDE volta ao padrão)
  ResetHDThemaEditorFont;
  // O OK das opções regrava a nossa fonte, que ainda está na memória da IDE:
  // limpa de novo no fechamento, depois da última gravação dela
  if LazarusIDE <> nil then
  begin
    LazarusIDE.RemoveHandlerOnIDEClose(@HandleIDEClose);
    LazarusIDE.AddHandlerOnIDEClose(@HandleIDEClose);
    FFontResetPending := True;
  end;
  // Marca nosso tema como Light (a IDE volta ao visual padrão)
  if HDThemaOpt <> nil then
  begin
    HDThemaOpt.ThemeMode := ttLight;
    HDThemaOpt.FallbackEditorScheme := 'Default';
    HDThemaOpt.ResetCustomization;
    HDThemaOpt.Save;
    RefreshLook;
  end;
  // Repinta agora (feedback imediato); o resto aplica ao reiniciar
  ChangeTheme(ttLight);
end;

procedure THDThemaController.ApplyThemeToIDE(APalette: TColorPalette);
var
  I: Integer;
  AForm: TCustomForm;
begin
  for I := 0 to Screen.FormCount - 1 do
  begin
    AForm := Screen.Forms[I];
    if AForm = nil then Continue;
    // NUNCA pintar formulários abertos no Form Designer
    // (senão as cores do tema seriam gravadas no projeto do usuário)
    if csDesigning in AForm.ComponentState then Continue;
    PaintControl(AForm, APalette);
  end;
end;

procedure THDThemaController.PaintControl(AControl: TControl;
  const APalette: TColorPalette);
var
  I: Integer;
  WinCtrl: TWinControl;
begin
  if AControl = nil then Exit;
  if csDesigning in AControl.ComponentState then Exit;

  with THDThemaControlHack(AControl) do
  begin
    ParentColor := False;
    ParentFont := False;
    Color := APalette.BackgroundColor;
    // "Link labels" da IDE (ex.: páginas de Opções) usam clBlue, ilegível
    // no fundo escuro — troca pela cor de link do tema
    if Font.Color = clBlue then
      Font.Color := APalette.LinkColor
    else
      Font.Color := APalette.ForegroundColor;
  end;

  // Varredura recursiva em todos os componentes filhos
  // (Controls/ControlCount existem apenas em TWinControl)
  if AControl is TWinControl then
  begin
    WinCtrl := TWinControl(AControl);
    for I := 0 to WinCtrl.ControlCount - 1 do
      PaintControl(WinCtrl.Controls[I], APalette);
  end;
end;

initialization
  HDThemaCtrl := THDThemaController.Create;
  // Pinta formulários que a IDE criar/exibir depois da aplicação do tema
  // (ex.: páginas de Opções, diálogos) e corrige os "link labels" azuis
  // restaurados pelo hover. Ambos checam o tema no Model e só agem no Dark.
  Screen.AddHandlerFormVisibleChanged(@HDThemaCtrl.HandleFormVisible);
  Application.AddOnIdleHandler(@HDThemaCtrl.HandleIdleFixBlue);

finalization
  Application.RemoveOnIdleHandler(@HDThemaCtrl.HandleIdleFixBlue);
  Screen.RemoveHandlerFormVisibleChanged(@HDThemaCtrl.HandleFormVisible);
  HDThemaCtrl.Free;

end.
