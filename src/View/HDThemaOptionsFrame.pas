unit HDThemaOptionsFrame;

{$mode objfpc}{$H+}

{
  View: Página de opções da IDE (Ferramentas -> Opções -> Ambiente -> HDTemas).
  Segue o padrão da unidade MetaDarkStyleDSGNOptionsFrame do projeto metadarkstyle.
}

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, Dialogs,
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
    lblTema: TLabel;
    cmbTema: TComboBox;
    btnRestaurar: TButton;
    chkLigaturas: TCheckBox;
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
  end;

implementation

{$R *.lfm}

function THDThemaOptionsFrame.GetTitle: String;
begin
  Result := RSHDThemaOptionsTitle;
end;

procedure THDThemaOptionsFrame.Setup(ADialog: TAbstractOptionsEditorDialog);
begin
  cmbTema.Items.Clear;
  cmbTema.Items.Add(HDThemaDarkName);
  cmbTema.Items.Add(HDThemaLightName);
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
  if HDThemaOpt.Modified then
    HDThemaOpt.SaveSafe;
  // Aplica SEMPRE — mesmo sem mudança, garante que o tema seja pintado.
  // (Antes o tema só era aplicado quando Modified=True: escolher o tema
  // já vigente não mudava nada — bug corrigido)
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
    AskRebuildForLigatures;
    Exit;
  end;
  HDThemaCtrl.RestoreIDESettings;
  cmbTema.ItemIndex := 1; // Light
end;

end.
