unit HDThemaOptions;

{$mode objfpc}{$H+}

{
  Model: preferências do HDThema, guardadas em hdthemaoptions.xml na pasta de
  configuração da IDE.
}

interface

uses
  HDThemaModel;

type
  THDThemaOptions = class
  public
    ThemeMode: TThemeType;
    // Esquema do editor em uso antes do HDThema, que o tema Light devolve.
    // Vazio enquanto não tiver sido capturado.
    FallbackEditorScheme: String;
    // False depois de "Restaurar padroes da IDE": o HDThema para de aplicar a
    // fonte do editor, inclusive nas próximas aberturas da IDE
    EditorFontEnabled: Boolean;
    // Quebra visual de linha na margem direita do editor
    LineWrapEnabled: Boolean;
    constructor Create;
    // Uma falha de leitura ou gravação vai para o log e não interrompe a IDE
    procedure Load;
    procedure Save;
  end;

var
  HDThemaOpt: THDThemaOptions = nil;

implementation

uses
  SysUtils, LazConfigStorage, LazLoggerBase, BaseIDEIntf;

const
  OptionsFile = 'hdthemaoptions.xml';
  ThemeKey = 'ThemeMode/Value';
  SchemeKey = 'EditorScheme/FallbackValue';
  FontKey = 'EditorFont/Enabled';
  WrapKey = 'LineWrap/Enabled';
  // Texto gravado no arquivo para o tema Light; qualquer outro valor é Dark
  LightValue = 'Light';
  DarkValue = 'Dark';

constructor THDThemaOptions.Create;
begin
  ThemeMode := ttDark;
  EditorFontEnabled := True;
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
