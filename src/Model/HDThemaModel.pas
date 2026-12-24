unit HDThemaModel;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Graphics;

type
  TThemeType = (ttLight, ttDark);

  TColorPalette = record
    BackgroundColor: TColor;
    ForegroundColor: TColor;
    AccentColor: TColor;
    ReservedWordColor: TColor;
    CommentColor: TColor;
    StringColor: TColor;
    IdentifierColor: TColor;
    NumberColor: TColor;
    LinkColor: TColor;
  end;

  THDThemaModel = class
  private
    FCurrentTheme: TThemeType;
    FDarkPalette: TColorPalette;
    FLightPalette: TColorPalette;
  public
    constructor Create;
    function GetCurrentPalette: TColorPalette;
    procedure SetTheme(ATheme: TThemeType);
    property CurrentTheme: TThemeType read FCurrentTheme write SetTheme;
  end;

implementation

{ THDThemaModel }

constructor THDThemaModel.Create;
begin
  inherited Create;
  
  // Tema Dark - Baseado no HardDev Theme e Preferência do Usuário
  // Cor de fundo preferencial: Hex 2d2f32 (R:45, G:47, B:50)
  FDarkPalette.BackgroundColor := RGBToColor(45, 47, 50); 
  FDarkPalette.ForegroundColor := RGBToColor(223, 219, 219); // Identifier: $00DBDBDB (BGR)
  FDarkPalette.ReservedWordColor := RGBToColor(102, 205, 255); // Reserved word: $00FFCD66 (BGR) -> Ajustado
  FDarkPalette.CommentColor := RGBToColor(82, 122, 68); // Comment: $00447A52 (BGR)
  FDarkPalette.StringColor := RGBToColor(198, 75, 61); // String: $003D4BC6 (BGR) -> Ajustado para visibilidade
  FDarkPalette.IdentifierColor := RGBToColor(219, 219, 219);
  FDarkPalette.NumberColor := RGBToColor(181, 206, 168); // Number: $00A8CEB5 (BGR)
  FDarkPalette.AccentColor := RGBToColor(0, 120, 215);
  // "Link labels" da IDE (ex.: páginas de Opções) — clBlue é ilegível no dark
  FDarkPalette.LinkColor := RGBToColor(77, 156, 179); // #4D9CB3

  // Tema Light - Padrão IDE
  FLightPalette.BackgroundColor := clWhite;
  FLightPalette.ForegroundColor := clBlack;
  FLightPalette.ReservedWordColor := clBlue;
  FLightPalette.CommentColor := clGreen;
  FLightPalette.StringColor := clRed;
  FLightPalette.IdentifierColor := clBlack;
  FLightPalette.NumberColor := clBlack;
  FLightPalette.AccentColor := clSilver;
  // Light: preserva o clBlue padrão da IDE nos link labels
  FLightPalette.LinkColor := clBlue;

  FCurrentTheme := ttLight;
end;

function THDThemaModel.GetCurrentPalette: TColorPalette;
begin
  if FCurrentTheme = ttDark then
    Result := FDarkPalette
  else
    Result := FLightPalette;
end;

procedure THDThemaModel.SetTheme(ATheme: TThemeType);
begin
  FCurrentTheme := ATheme;
end;

end.
