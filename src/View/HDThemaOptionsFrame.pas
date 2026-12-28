unit HDThemaOptionsFrame;

{$mode objfpc}{$H+}

{
  View: Página de opções da IDE (Ferramentas -> Opções -> Ambiente -> HDTemas).
}

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, Spin, Dialogs,
  IDEOptionsIntf, IDEOptEditorIntf, IDEDialogs,
  HDThemaModel, HDThemaOptions, HDThemaController, HDThemaLigatures;

resourcestring
  RSHDThemaOptionsTitle = 'HDTemas';
  RSHDThemaRebuildTitle = 'HDTemas';
  RSHDThemaRebuildAsk = 'As ligaduras do editor foram alteradas.' +
    LineEnding + LineEnding +
    'O SynEdit desenha as ligaduras em tempo de compilacao, entao a IDE ' +
    LineEnding +
    'precisa ser reconstruida para aplicar a mudanca (o processo salva ' +
    LineEnding +
    'todos os arquivos e leva alguns minutos).' +
    LineEnding + LineEnding +
    'Reconstruir a IDE agora?';
  RSHDThemaRebuildManual = 'Ok. A mudanca passara a valer na proxima vez ' +
    LineEnding +
    'que a IDE for reconstruida: menu Ferramentas ->' + LineEnding +
    '"Build Lazarus with Current Profile" (ou recompilar/instalar' + LineEnding +
    'qualquer pacote) e reiniciar a IDE.';

type
  THDThemaOptionsFrame = class(TAbstractIDEOptionsEditor)
    grpTema: TGroupBox;
    lblTema: TLabel;
    cmbTema: TComboBox;
    lblAviso: TLabel;
    grpEditor: TGroupBox;
    chkFonteEditor: TCheckBox;
    cmbFonteEditor: TComboBox;
    spnFonteEditor: TSpinEdit;
    lblCursor: TLabel;
    cmbCursor: TComboBox;
    lblEspessura: TLabel;
    spnEspessura: TSpinEdit;
    chkLigaturas: TCheckBox;
    chkQuebraLinha: TCheckBox;
    chkMinimapa: TCheckBox;
    lblLarguraMinimapa: TLabel;
    spnLarguraMinimapa: TSpinEdit;
    grpPaineis: TGroupBox;
    chkFontePaineis: TCheckBox;
    cmbFontePaineis: TComboBox;
    spnFontePaineis: TSpinEdit;
    btnRestaurar: TButton;
  private
    procedure ShowCustomization;
  public
    function GetTitle: String; override;
    procedure Setup(ADialog: TAbstractOptionsEditorDialog); override;
    procedure ReadSettings(AOptions: TAbstractIDEOptions); override;
    procedure WriteSettings(AOptions: TAbstractIDEOptions); override;
    procedure RestoreSettings(AOptions: TAbstractIDEOptions); override;
    procedure AskRebuildForLigatures;
    class function SupportedOptionsClass: TAbstractIDEOptionsClass; override;
  published
    procedure btnRestaurarClick(Sender: TObject);
    // Habilita só os campos que valem para as opções marcadas
    procedure UpdateEnabled(Sender: TObject);
  end;

implementation

{$R *.lfm}

function THDThemaOptionsFrame.GetTitle: String;
begin
  Result := RSHDThemaOptionsTitle;
end;

procedure THDThemaOptionsFrame.Setup(ADialog: TAbstractOptionsEditorDialog);
begin
  cmbTema.Items.CommaText := 'Dark,Light';
  // Na ordem de THDThemaCaretShape
  cmbCursor.Items.CommaText := '"Linha vertical",Bloco,"Meio bloco",Sublinhado';
  cmbFonteEditor.Items.Assign(Screen.Fonts);
  cmbFontePaineis.Items.Assign(Screen.Fonts);
  spnFonteEditor.MinValue := HDThemaMinFontSize;
  spnFonteEditor.MaxValue := HDThemaMaxFontSize;
  spnFontePaineis.MinValue := HDThemaMinFontSize;
  spnFontePaineis.MaxValue := HDThemaMaxFontSize;
  spnEspessura.MinValue := HDThemaMinCaretWidth;
  spnEspessura.MaxValue := HDThemaMaxCaretWidth;
  spnLarguraMinimapa.MinValue := HDThemaMinMinimapWidth;
  spnLarguraMinimapa.MaxValue := HDThemaMaxMinimapWidth;
end;

procedure THDThemaOptionsFrame.UpdateEnabled(Sender: TObject);
begin
  cmbFonteEditor.Enabled := chkFonteEditor.Checked;
  spnFonteEditor.Enabled := chkFonteEditor.Checked;
  cmbFontePaineis.Enabled := chkFontePaineis.Checked;
  spnFontePaineis.Enabled := chkFontePaineis.Checked;
  // Só os campos: um texto desabilitado fica ilegível no tema Dark
  spnEspessura.Enabled := cmbCursor.ItemIndex = Ord(csLine);
  spnLarguraMinimapa.Enabled := chkMinimapa.Checked;
end;

procedure THDThemaOptionsFrame.ShowCustomization;
begin
  chkFonteEditor.Checked := HDThemaOpt.EditorFontEnabled;
  cmbFonteEditor.Text := HDThemaOpt.EditorFontName;
  spnFonteEditor.Value := HDThemaOpt.EditorFontSize;
  cmbCursor.ItemIndex := Ord(HDThemaOpt.CaretShape);
  spnEspessura.Value := HDThemaOpt.CaretWidth;
  chkQuebraLinha.Checked := HDThemaOpt.LineWrapEnabled;
  chkMinimapa.Checked := HDThemaOpt.MinimapEnabled;
  spnLarguraMinimapa.Value := HDThemaOpt.MinimapWidth;
  chkFontePaineis.Checked := HDThemaOpt.PanelFontEnabled;
  cmbFontePaineis.Text := HDThemaOpt.PanelFontName;
  spnFontePaineis.Value := HDThemaOpt.PanelFontSize;
  UpdateEnabled(nil);
end;

procedure THDThemaOptionsFrame.ReadSettings(AOptions: TAbstractIDEOptions);
begin
  RestoreSettings(AOptions);
end;

procedure THDThemaOptionsFrame.WriteSettings(AOptions: TAbstractIDEOptions);
begin
  if cmbTema.ItemIndex < 0 then Exit;
  if cmbTema.ItemIndex = 0 then
    HDThemaOpt.ThemeMode := ttDark
  else
    HDThemaOpt.ThemeMode := ttLight;
  // Aplicadas pelo Controller nas janelas abertas, sem reiniciar a IDE
  HDThemaOpt.LineWrapEnabled := chkQuebraLinha.Checked;
  HDThemaOpt.MinimapEnabled := chkMinimapa.Checked;
  HDThemaOpt.MinimapWidth := spnLarguraMinimapa.Value;
  HDThemaOpt.EditorFontEnabled := chkFonteEditor.Checked;
  if Trim(cmbFonteEditor.Text) <> '' then
    HDThemaOpt.EditorFontName := Trim(cmbFonteEditor.Text);
  HDThemaOpt.EditorFontSize := spnFonteEditor.Value;
  if cmbCursor.ItemIndex >= 0 then
    HDThemaOpt.CaretShape := THDThemaCaretShape(cmbCursor.ItemIndex);
  HDThemaOpt.CaretWidth := spnEspessura.Value;
  HDThemaOpt.PanelFontEnabled := chkFontePaineis.Checked;
  if Trim(cmbFontePaineis.Text) <> '' then
    HDThemaOpt.PanelFontName := Trim(cmbFontePaineis.Text);
  HDThemaOpt.PanelFontSize := spnFontePaineis.Value;
  HDThemaOpt.Save;
  HDThemaCtrl.RefreshLook;
  // Aplica SEMPRE — mesmo sem mudança, garante que o tema seja pintado.
  HDThemaCtrl.ChangeTheme(HDThemaOpt.ThemeMode);
  // Aplica o esquema do editor conforme o tema da IDE
  // (seleção surte efeito no próximo reinício da IDE)
  HDThemaCtrl.ApplyEditorScheme(HDThemaOpt.ThemeMode);
  // Ligaduras: altera o synedit.lpk (se o estado mudou) e remove os .ppu
  // do SynEdit. Como é diretiva de COMPILAÇÃO, a IDE precisa ser
  // reconstruída — o plugin oferece e dispara o rebuild na hora.
  if chkLigaturas.Checked <> GetHDThemaLigaturesEnabled then
  begin
    SetHDThemaLigaturesEnabled(chkLigaturas.Checked);
    AskRebuildForLigatures;
  end;
end;

procedure THDThemaOptionsFrame.AskRebuildForLigatures;
begin
  if IDEMessageDialog(RSHDThemaRebuildTitle, RSHDThemaRebuildAsk,
    mtConfirmation, [mbYes, mbNo]) = mrYes then
    // O rebuild é disparado pelo Controller no próximo idle, depois que
    // este diálogo de Opções fechar
    HDThemaCtrl.RequestIDERebuild
  else
    IDEMessageDialog(RSHDThemaRebuildTitle, RSHDThemaRebuildManual,
      mtInformation, [mbOk]);
end;

procedure THDThemaOptionsFrame.RestoreSettings(AOptions: TAbstractIDEOptions);
begin
  if HDThemaOpt.ThemeMode = ttDark then
    cmbTema.ItemIndex := 0
  else
    cmbTema.ItemIndex := 1;
  // Ligaduras: estado real = conteúdo do synedit.lpk
  chkLigaturas.Checked := GetHDThemaLigaturesEnabled;
  ShowCustomization;
end;

class function THDThemaOptionsFrame.SupportedOptionsClass: TAbstractIDEOptionsClass;
begin
  Result := IDEEditorGroups.GetByIndex(GroupEnvironment)^.GroupClass;
end;

procedure THDThemaOptionsFrame.btnRestaurarClick(Sender: TObject);
begin
  // Remove as cores/fontes que o HDThema aplicou e volta a IDE ao padrão.
  // Efeito completo após reiniciar a IDE. (As fontes instaladas no
  // Windows permanecem — são arquivos de usuário.)
  if GetHDThemaLigaturesEnabled then
  begin
    SetHDThemaLigaturesEnabled(False); // remove -dWINDOWS_LIGATURE do synedit.lpk
    // Sem a diretiva, o SynEdit só volta ao padrão depois de reconstruir
    // a IDE — oferece o rebuild (o reinício vale para o tema também)
    HDThemaCtrl.RestoreIDESettings;
    cmbTema.ItemIndex := 1; // Light
    chkLigaturas.Checked := False;
    ShowCustomization; // o OK do diálogo grava o que estiver na tela
    AskRebuildForLigatures;
    Exit;
  end;
  HDThemaCtrl.RestoreIDESettings;
  cmbTema.ItemIndex := 1; // Light
  ShowCustomization; // o OK do diálogo grava o que estiver na tela
end;

end.
