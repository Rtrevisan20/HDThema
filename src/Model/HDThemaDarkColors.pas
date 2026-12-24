unit HDThemaDarkColors;

{$mode objfpc}{$H+}

{
  Model: Constrói o esquema de cores (TDSColors) do motor MetaDarkStyle
  com a paleta Dark "Delphi" do HDThema.

  Baseado no esquema de cores do projeto metadarkstyle (zamtmn),
  com as cores preferidas do usuário (IDE do Delphi, #2D2F32).
}

interface

uses
  Graphics, ComCtrls, LCLType,
  uDarkStyleParams;

function BuildHDThemaDarkColors: TDSColors;
function BuildHDThemaLightColors: TDSColors;

implementation

function BuildHDThemaDarkColors: TDSColors;
var
  I: Integer;

  // Paleta Dark "Delphi" (preferências do usuário)
  const
    clHDChrome  = TColor($00322F2D); // #2D2F32 - R:45 G:47 B:50 (fundo preferencial)
    clHDText    = TColor($00DBDBDB); // #DBDBDB - texto claro
    clHDSelect  = TColor($004A4136); // #36414A - R:54 G:65 B:74 (cor alternativa = seleção)
    clHDShadow  = TColor($00211F1E); // #1E1F21 - sombras/bordas escuras
    clHDLight   = TColor($0045413F); // #3F4145 - bordas claras
    clHDGray    = TColor($00707070); // #707070 - texto desabilitado
    clHDHot     = TColor($00FF7F2A); // #2A7FFF - links ("Hot Link" do .reg do Delphi)
begin
  // Preenche TUDO com a base (chrome escuro do Delphi)
  for I := 0 to COLOR_ENDCOLORS do
    Result.SysColor[I] := clHDChrome;

  // Fundos e textos principais
  Result.SysColor[COLOR_BTNFACE]     := clHDChrome;
  Result.SysColor[COLOR_BTNTEXT]     := clHDText;
  Result.SysColor[COLOR_WINDOW]      := clHDChrome;
  Result.SysColor[COLOR_WINDOWTEXT]  := clHDText;
  Result.SysColor[COLOR_APPWORKSPACE] := clHDChrome;
  Result.SysColor[COLOR_BACKGROUND]  := clHDChrome;

  // Menus (barras de menu, itens e realce de hover)
  Result.SysColor[COLOR_MENU]         := clHDChrome;
  Result.SysColor[COLOR_MENUBAR]      := clHDChrome;
  Result.SysColor[COLOR_MENUTEXT]     := clHDText;
  Result.SysColor[COLOR_MENUHILIGHT]  := clHDSelect;

  // Seleção (Object Inspector, árvores, listas)
  Result.SysColor[COLOR_HIGHLIGHT]     := clHDSelect;
  Result.SysColor[COLOR_HIGHLIGHTTEXT] := clWhite;

  // Bordas 3D / sombras
  Result.SysColor[COLOR_BTNSHADOW]     := clHDShadow;
  Result.SysColor[COLOR_BTNHIGHLIGHT]  := clHDLight;
  Result.SysColor[COLOR_3DDKSHADOW]    := clHDShadow;
  Result.SysColor[COLOR_3DLIGHT]       := clHDLight;
  Result.SysColor[COLOR_WINDOWFRAME]   := clHDShadow;
  Result.SysColor[COLOR_ACTIVEBORDER]  := clHDShadow;
  Result.SysColor[COLOR_INACTIVEBORDER]:= clHDShadow;
  Result.SysColor[COLOR_SCROLLBAR]     := clHDLight;

  // Legendas (barras de título - o modo escuro real é via DWM)
  Result.SysColor[COLOR_ACTIVECAPTION]             := clHDChrome;
  Result.SysColor[COLOR_INACTIVECAPTION]           := clHDChrome;
  Result.SysColor[COLOR_CAPTIONTEXT]               := clHDText;
  Result.SysColor[COLOR_INACTIVECAPTIONTEXT]       := clHDGray;
  Result.SysColor[COLOR_GRADIENTACTIVECAPTION]     := clHDChrome;
  Result.SysColor[COLOR_GRADIENTINACTIVECAPTION]   := clHDChrome;

  // Tooltips e links
  Result.SysColor[COLOR_INFOBK]   := clHDChrome;
  Result.SysColor[COLOR_INFOTEXT] := clHDText;
  Result.SysColor[COLOR_GRAYTEXT] := clHDGray;
  Result.SysColor[COLOR_HOTLIGHT] := clHDHot;

  // Comportamento de desenho dos controles (mesmos ajustes do
  // esquema Dark padrão do MetaDarkStyle: visual "flat" estilo Delphi)
  Result.DrawControl.TreeViewDisableHideSelection := True;
  Result.DrawControl.TreeViewExpandSignOverride    := False;
  Result.DrawControl.TreeViewExpandSignValue      := Default(TTreeViewExpandSignType);
  Result.DrawControl.BorderStyleOverride          := True;
  Result.DrawControl.CustomDrawScrollbars         := True;
  Result.DrawControl.CustomDrawPushButtons        := True;
  Result.DrawControl.CustomDrawComboBoxs          := True;
  Result.DrawControl.CustomDrawTreeViews          := True;
end;

function BuildHDThemaLightColors: TDSColors;
begin
  // Tema Light = visual padrão do Windows/LCL.
  // Este registro não é usado (o modo light simplesmente não ativa
  // o dark mode do Windows), mantido apenas por completude.
  Result := Default(TDSColors);
end;

end.
