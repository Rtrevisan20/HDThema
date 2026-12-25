unit HDThemaReg;

{$mode objfpc}{$H+}

{
  Ponto de entrada do pacote na IDE.
  Registra a página de opções em: Ferramentas -> Opções -> Ambiente -> HDThema
  e aplica o tema salvo durante a inicialização da IDE.
  Segue o padrão da unidade registerMetaDarkStyleDSGN do projeto metadarkstyle.
}

interface

uses
  Classes, SysUtils,
  IDEOptionsIntf, IDEOptEditorIntf, LazIDEIntf,
  HDThemaModel, HDThemaOptions, HDThemaController, HDThemaOptionsFrame,
  HDThemaEditorScheme, HDThemaFonts, HDThemaIDEColors, HDThemaHelpStyle;

var
  HDThemaOptionsID: Integer = 1000;

procedure Register;

implementation

procedure ApplyHDThemaOnBoot;
begin
  if HDThemaOpt = nil then
    Exit;
  // Carrega o tema salvo do disco
  HDThemaOpt.LoadSafe;
  // Sincroniza o Model com o tema salvo (os handlers de
  // formulário/idle consultam o Model para saber se pintam ou não)
  HDThemaCtrl.Model.CurrentTheme := HDThemaOpt.ThemeMode;
  // Fonte do editor gravada em editoroptions.xml (efetiva no próximo
  // boot). A INSTALAÇÃO das fontes acontece no primeiro idle:
  // no boot handler o PackageEditingInterface ainda é nil e qualquer
  // operação demorada ali é risco de travar o startup da IDE.
  if HDThemaOpt.EditorFontEnabled then
    ApplyHDThemaEditorFont;
  // Aplica o esquema de cores do EDITOR de acordo com o tema da IDE:
  // Dark -> HDThema_HardDev (HardDev Theme do Delphi)
  // Light -> esquema anterior ao HDThema
  // (grava a seleção em editoroptions.xml; a IDE aplica no próximo boot)
  HDThemaCtrl.ApplyEditorScheme(HDThemaOpt.ThemeMode);
  // Cores que a IDE guarda nas opções dela (Mensagens, Inspetor de Objetos)
  ApplyHDThemaIDEColors(HDThemaOpt.ThemeMode = ttDark);
  // Aplica o tema no nível do widgetset — o mesmo momento em que o
  // MetaDarkStyle aplica na IDE (as janelas ainda não existem, e é
  // exatamente isso que os hooks precisam). Pinta TUDO: menus,
  // barras de título, bordas, tooltips e controles nativos.
  HDThemaCtrl.ApplyWidgetsetTheme(HDThemaOpt.ThemeMode);
end;

procedure Register;
begin
  HDThemaOptionsID := RegisterIDEOptionsEditor(GroupEnvironment,
                                               THDThemaOptionsFrame,
                                               HDThemaOptionsID)^.Index;
  // Dicas em HTML sem o fundo amarelo
  if HDThemaCtrl.Model.CurrentTheme = ttDark then
    InstallHDThemaHelpStyle;
end;

initialization
  AddBootHandler(libhEnvironmentOptionsLoaded, @ApplyHDThemaOnBoot);

end.
