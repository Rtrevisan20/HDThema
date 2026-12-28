unit HDThemaOptions;

{$mode objfpc}{$H+}

{
  Model: preferências do HDThema, guardadas em hdthemaoptions.xml na pasta de
  configuração da IDE.
}

interface

uses
  HDThemaModel;

const
  HDThemaMinFontSize = 6;
  HDThemaMaxFontSize = 40;
  HDThemaMinCaretWidth = 1;
  HDThemaMaxCaretWidth = 8;
  HDThemaMinMinimapWidth = 60;
  HDThemaMaxMinimapWidth = 300;

type
  THDThemaCaretShape = (csLine, csBlock, csHalfBlock, csUnderline);

  THDThemaOptions = class
  public
    ThemeMode: TThemeType;
    // Esquema do editor em uso antes do HDThema, que o tema Light devolve.
    // Vazio enquanto não tiver sido capturado.
    FallbackEditorScheme: String;
    // Desligada, vale a fonte das opções da própria IDE
    EditorFontEnabled: Boolean;
    EditorFontName: String;
    EditorFontSize: Integer;
    // Cursor do editor. A espessura, em pixels, só vale para a linha vertical.
    CaretShape: THDThemaCaretShape;
    CaretWidth: Integer;
    // Fonte da janela Mensagens e do Inspetor de Objetos
    PanelFontEnabled: Boolean;
    PanelFontName: String;
    PanelFontSize: Integer;
    // Quebra visual de linha na margem direita do editor
    LineWrapEnabled: Boolean;
    // Minimapa do arquivo à direita do editor
    MinimapEnabled: Boolean;
    MinimapWidth: Integer; // em pixels a 96 DPI
    constructor Create;
    // Volta as personalizações (fontes, cursor, quebra de linha e minimapa) ao padrão da IDE
    procedure ResetCustomization;
    // Uma falha de leitura ou gravação vai para o log e não interrompe a IDE
    procedure Load;
    procedure Save;
  end;

var
  HDThemaOpt: THDThemaOptions = nil;

implementation

uses
  SysUtils, Math, LazConfigStorage, LazLoggerBase, BaseIDEIntf;

const
  OptionsFile = 'hdthemaoptions.xml';
  ThemeKey = 'ThemeMode/Value';
  SchemeKey = 'EditorScheme/FallbackValue';
  FontKey = 'EditorFont/Enabled';
  WrapKey = 'LineWrap/Enabled';
  MinimapKey = 'Minimap/Enabled';
  MinimapWidthKey = 'Minimap/Width';
  FontNameKey = 'EditorFont/Name';
  FontSizeKey = 'EditorFont/Size';
  CaretShapeKey = 'Caret/Shape';
  CaretWidthKey = 'Caret/Width';
  PanelFontKey = 'PanelFont/Enabled';
  PanelFontNameKey = 'PanelFont/Name';
  PanelFontSizeKey = 'PanelFont/Size';
  CaretShapeValues: array[THDThemaCaretShape] of String =
    ('Line', 'Block', 'HalfBlock', 'Underline');
  DefaultFontName = 'JetBrains Mono Light';
  DefaultFontSize = 13;
  DefaultPanelFontName = 'Segoe UI';
  DefaultPanelFontSize = 10;
  DefaultCaretWidth = 2;
  DefaultMinimapWidth = 110;
  // Texto gravado no arquivo para o tema Light; qualquer outro valor é Dark
  LightValue = 'Light';
  DarkValue = 'Dark';

constructor THDThemaOptions.Create;
begin
  ThemeMode := ttDark;
  ResetCustomization;
  EditorFontEnabled := True;
end;

procedure THDThemaOptions.ResetCustomization;
begin
  EditorFontEnabled := False;
  EditorFontName := DefaultFontName;
  EditorFontSize := DefaultFontSize;
  CaretShape := csLine;
  CaretWidth := DefaultCaretWidth;
  PanelFontEnabled := False;
  PanelFontName := DefaultPanelFontName;
  PanelFontSize := DefaultPanelFontSize;
  LineWrapEnabled := False;
  MinimapEnabled := False;
  MinimapWidth := DefaultMinimapWidth;
end;

function TextToCaretShape(const AText: String): THDThemaCaretShape;
begin
  for Result := Low(THDThemaCaretShape) to High(THDThemaCaretShape) do
    if CaretShapeValues[Result] = AText then
      Exit;
  Result := csLine;
end;

procedure THDThemaOptions.Load;
var
  Storage: TConfigStorage;
begin
  Storage := nil;
  try
    try
      Storage := GetIDEConfigStorage(OptionsFile, True);
      if Storage.GetValue(ThemeKey, DarkValue) = LightValue then
        ThemeMode := ttLight
      else
        ThemeMode := ttDark;
      FallbackEditorScheme := Storage.GetValue(SchemeKey, '');
      EditorFontEnabled := Storage.GetValue(FontKey, True);
      LineWrapEnabled := Storage.GetValue(WrapKey, False);
      MinimapEnabled := Storage.GetValue(MinimapKey, False);
      MinimapWidth := EnsureRange(Storage.GetValue(MinimapWidthKey, DefaultMinimapWidth),
        HDThemaMinMinimapWidth, HDThemaMaxMinimapWidth);
      EditorFontName := Storage.GetValue(FontNameKey, DefaultFontName);
      EditorFontSize := EnsureRange(Storage.GetValue(FontSizeKey, DefaultFontSize),
        HDThemaMinFontSize, HDThemaMaxFontSize);
      CaretShape := TextToCaretShape(Storage.GetValue(CaretShapeKey, ''));
      CaretWidth := EnsureRange(Storage.GetValue(CaretWidthKey, DefaultCaretWidth),
        HDThemaMinCaretWidth, HDThemaMaxCaretWidth);
      PanelFontEnabled := Storage.GetValue(PanelFontKey, False);
      PanelFontName := Storage.GetValue(PanelFontNameKey, DefaultPanelFontName);
      PanelFontSize := EnsureRange(Storage.GetValue(PanelFontSizeKey, DefaultPanelFontSize),
        HDThemaMinFontSize, HDThemaMaxFontSize);
    finally
      Storage.Free;
    end;
  except
    on E: Exception do
      DebugLn(['HDThema: preferências não lidas: ', E.Message]);
  end;
end;

procedure THDThemaOptions.Save;
var
  Storage: TConfigStorage;
begin
  Storage := nil;
  try
    try
      Storage := GetIDEConfigStorage(OptionsFile, False);
      if ThemeMode = ttLight then
        Storage.SetValue(ThemeKey, LightValue)
      else
        Storage.SetValue(ThemeKey, DarkValue);
      Storage.SetValue(SchemeKey, FallbackEditorScheme);
      Storage.SetValue(FontKey, EditorFontEnabled);
      Storage.SetValue(WrapKey, LineWrapEnabled);
      Storage.SetValue(MinimapKey, MinimapEnabled);
      Storage.SetValue(MinimapWidthKey, MinimapWidth);
      Storage.SetValue(FontNameKey, EditorFontName);
      Storage.SetValue(FontSizeKey, EditorFontSize);
      Storage.SetValue(CaretShapeKey, CaretShapeValues[CaretShape]);
      Storage.SetValue(CaretWidthKey, CaretWidth);
      Storage.SetValue(PanelFontKey, PanelFontEnabled);
      Storage.SetValue(PanelFontNameKey, PanelFontName);
      Storage.SetValue(PanelFontSizeKey, PanelFontSize);
    finally
      Storage.Free;
    end;
  except
    on E: Exception do
      DebugLn(['HDThema: preferências não gravadas: ', E.Message]);
  end;
end;

initialization
  HDThemaOpt := THDThemaOptions.Create;

finalization
  FreeAndNil(HDThemaOpt);

end.
