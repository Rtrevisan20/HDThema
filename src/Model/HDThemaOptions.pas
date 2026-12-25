unit HDThemaOptions;

{$mode objfpc}{$H+}

{
  Model: Persistência das configurações do HDThema.
  Segue o padrão da unidade MetaDarkStyleDSGNOptions do projeto metadarkstyle.
}

interface

uses
  Classes, SysUtils,
  LazConfigStorage, LazLoggerBase,
  BaseIDEIntf,
  HDThemaModel;

const
  HDThemaOptionsFileName = 'hdthemaoptions.xml';
  HDThemaLightName = 'Light';
  HDThemaDarkName = 'Dark';
  DefaultFallbackEditorScheme = 'Default';

const
  HDThemaThemeModeStr: array[TThemeType] of String =
    (HDThemaLightName, HDThemaDarkName);

type
  THDThemaOptions = class
  private
    const
      DefaultThemeMode: TThemeType = ttDark;
    var
      FThemeMode: TThemeType;
      FFallbackEditorScheme: String;
      FEditorFontEnabled: Boolean;
      FChangeStamp: Integer;
      FLastSavedChangeStamp: Integer;
    procedure SetThemeMode(AValue: TThemeType);
    function GetModified: Boolean;
    procedure SetModified(AValue: Boolean);
    function Str2ThemeMode(const AStr: String): TThemeType;
  public
    constructor Create;
    procedure SaveSafe;
    procedure LoadSafe;
    procedure SaveToFile(AFilename: String);
    procedure LoadFromFile(AFilename: String);
    procedure IncreaseChangeStamp;
  public
    property ChangeStamp: Integer read FChangeStamp;
    property Modified: Boolean read GetModified write SetModified;
    property ThemeMode: TThemeType read FThemeMode write SetThemeMode;
    // Esquema do editor que estava ativo antes do HDThema assumir (restaurado no tema Light)
    property FallbackEditorScheme: String read FFallbackEditorScheme write FFallbackEditorScheme;
    // False depois de "Restaurar padroes da IDE": o HDThema para de aplicar a
    // fonte do editor, inclusive nas próximas aberturas da IDE
    property EditorFontEnabled: Boolean read FEditorFontEnabled write FEditorFontEnabled;
  end;

var
  HDThemaOpt: THDThemaOptions = nil;

implementation

{ THDThemaOptions }

function THDThemaOptions.GetModified: Boolean;
begin
  Result := FLastSavedChangeStamp <> FChangeStamp;
end;

procedure THDThemaOptions.SetModified(AValue: Boolean);
begin
  if AValue then
    IncreaseChangeStamp
  else
    FLastSavedChangeStamp := FChangeStamp;
end;

procedure THDThemaOptions.SetThemeMode(AValue: TThemeType);
begin
  if FThemeMode = AValue then Exit;
  FThemeMode := AValue;
  IncreaseChangeStamp;
end;

constructor THDThemaOptions.Create;
begin
  FThemeMode := DefaultThemeMode;
  FEditorFontEnabled := True;
  FChangeStamp := 1;
  FLastSavedChangeStamp := FChangeStamp;
end;

procedure THDThemaOptions.SaveSafe;
begin
  try
    SaveToFile(HDThemaOptionsFileName);
    Modified := False;
  except
    on E: Exception do
      DebugLn(['Error: [THDThemaOptions.SaveSafe] ', E.Message]);
  end;
end;

procedure THDThemaOptions.LoadSafe;
begin
  try
    LoadFromFile(HDThemaOptionsFileName);
  except
    on E: Exception do
      DebugLn(['Error: [THDThemaOptions.LoadSafe] ', E.Message]);
  end;
  Modified := False;
end;

procedure THDThemaOptions.SaveToFile(AFilename: String);
var
  Cfg: TConfigStorage;
begin
  Cfg := GetIDEConfigStorage(AFilename, False);
  try
    Cfg.SetDeleteValue('ThemeMode/Value',
      HDThemaThemeModeStr[ThemeMode],
      HDThemaThemeModeStr[DefaultThemeMode]);
    Cfg.SetDeleteValue('EditorScheme/FallbackValue',
      FFallbackEditorScheme, DefaultFallbackEditorScheme);
    Cfg.SetDeleteValue('EditorFont/Enabled', FEditorFontEnabled, True);
  finally
    Cfg.Free;
  end;
end;

function THDThemaOptions.Str2ThemeMode(const AStr: String): TThemeType;
var
  I: TThemeType;
begin
  for I := Low(HDThemaThemeModeStr) to High(HDThemaThemeModeStr) do
    if HDThemaThemeModeStr[I] = AStr then
      Exit(I);
  Result := DefaultThemeMode;
end;

procedure THDThemaOptions.LoadFromFile(AFilename: String);
var
  Cfg: TConfigStorage;
begin
  Cfg := GetIDEConfigStorage(AFilename, True);
  try
    ThemeMode := Str2ThemeMode(
      Cfg.GetValue('ThemeMode/Value', HDThemaThemeModeStr[DefaultThemeMode]));
    FFallbackEditorScheme := Cfg.GetValue('EditorScheme/FallbackValue',
      DefaultFallbackEditorScheme);
    FEditorFontEnabled := Cfg.GetValue('EditorFont/Enabled', True);
  finally
    Cfg.Free;
  end;
end;

procedure THDThemaOptions.IncreaseChangeStamp;
begin
  Inc(FChangeStamp);
end;

initialization
  HDThemaOpt := THDThemaOptions.Create;

finalization
  HDThemaOpt.Free;

end.
