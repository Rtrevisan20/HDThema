unit HDThemaFonts;

{$mode objfpc}{$H+}

{
  Model: Instalação das fontes do HDThema (pasta "font" do pacote)
  e definição da fonte do editor na IDE.

  A instalação usa o mecanismo por-usuário do Windows 10+ (sem precisar
  de administrador): copia os .ttf para %LOCALAPPDATA%\Microsoft\Windows\Fonts
  e registra em HKCU\Software\Microsoft\Windows NT\CurrentVersion\Fonts.

  Diagnóstico: cada etapa registra em <PrimaryConfigPath>\HDThema.log
}

interface

uses
  Classes, SysUtils,
  LazFileUtils, LazLoggerBase, LazUTF8, FileUtil, LazConf,
  LazConfigStorage, BaseIDEIntf,
  Registry, PackageIntf, Windows;

const
  HDThemaEditorFontName = 'JetBrains Mono Light';
  HDThemaEditorFontSize = 13;

procedure HDLog(const AMsg: string);
procedure CopyHDFile(const Src, Dest: string);
function GetHDThemaPackageDirectory: string;
function InstallHDThemaFonts: Boolean;
procedure ApplyHDThemaEditorFont;
procedure ResetHDThemaEditorFont;

implementation

const
  UserFontsRegKey = 'Software\Microsoft\Windows NT\CurrentVersion\Fonts';
  WM_HD_FONTCHANGE = $001D;  // WM_FONTCHANGE
  HD_HWNDBROADCAST = $FFFF; // HWND_BROADCAST

// ANSI para máxima compatibilidade (caminho convertido via UTF8ToSys)
function AddFontResourceHD(pszFilename: PAnsiChar): Integer; stdcall;
  external 'gdi32.dll' name 'AddFontResourceA';

// Broadcast SEM BLOQUEAR: SendMessage síncrono para HWND_BROADCAST
// trava a IDE quando algum app não responde (ocorreu em 21/10/2026 —
// evidência no HDThema.log: boots interrompidos após "16 arquivos").
// SendMessageTimeout com SMTO_ABORTIFHUNG pula janelas travadas.
const
  HD_SMTO_ABORTIFHUNG = $0002;

function SendMessageTimeoutHD(hWnd: HWND; Msg: UINT; WParam: WPARAM;
  LParam: LPARAM; fuFlags: UINT; uTimeout: UINT;
  lpdwResult: Pointer): LRESULT; stdcall;
  external 'user32.dll' name 'SendMessageTimeoutA';

procedure HDLog(const AMsg: string);
var
  LogFile: string;
  Lines: TStringList;
begin
  try
    LogFile := AppendPathDelim(GetPrimaryConfigPath) + 'HDThema.log';
    Lines := TStringList.Create;
    try
      if FileExistsUTF8(LogFile) then
        Lines.LoadFromFile(LogFile);
      Lines.Add(FormatDateTime('yyyy-mm-dd hh:nn:ss  ', Now) + AMsg);
      Lines.SaveToFile(LogFile);
    finally
      Lines.Free;
    end;
  except
    // log nunca pode quebrar a IDE
  end;
end;

function GetHDThemaPackageDirectory: string;
var
  Pkg: TIDEPackage;
  Cfg: TConfigStorage;
  I, C: Integer;
  PkgName, PkgFile: string;
begin
  Result := '';
  try
    // 1) API de pacotes (só fica disponível depois do boot — no
    //    boot handler o PackageEditingInterface ainda é nil)
    if PackageEditingInterface <> nil then
    begin
      Pkg := PackageEditingInterface.FindPackageWithName('HDThema');
      if (Pkg <> nil) and (Pkg.DirectoryExpanded <> '') then
      begin
        Result := AppendPathDelim(Pkg.DirectoryExpanded);
        HDLog('GetDir(pkgapi): ' + Result);
        Exit;
      end;
    end;

    // 2) Fallback: packagefiles.xml (UserPkgLinks) — arquivo de config
    //    da IDE, sempre disponível inclusive no boot handler
    Cfg := GetIDEConfigStorage('packagefiles.xml', True);
    try
      C := Cfg.GetValue('UserPkgLinks/Count', 0);
      for I := 1 to C do
      begin
        PkgName := Cfg.GetValue(
          'UserPkgLinks/Item' + IntToStr(I) + '/Name/Value', '');
        if SameText(PkgName, 'HDThema') then
        begin
          PkgFile := Cfg.GetValue(
            'UserPkgLinks/Item' + IntToStr(I) + '/Filename/Value', '');
          if PkgFile <> '' then
          begin
            Result := AppendPathDelim(ExtractFilePath(PkgFile));
            HDLog('GetDir(packagefiles.xml): ' + Result);
            Exit;
          end;
        end;
      end;
    finally
      Cfg.Free;
    end;
    HDLog('GetDir: pacote HDThema nao encontrado');
  except
    on E: Exception do
      HDLog('GetDir: ERRO - ' + E.Message);
  end;
end;

procedure CopyHDFile(const Src, Dest: string);
var
  SrcStream, DestStream: TStream;
begin
  SrcStream := TFileStream.Create(Src, fmOpenRead or fmShareDenyWrite);
  try
    DestStream := TFileStream.Create(Dest, fmCreate);
    try
      DestStream.CopyFrom(SrcStream, 0);
    finally
      DestStream.Free;
    end;
  finally
    SrcStream.Free;
  end;
end;

function InstallHDThemaFonts: Boolean;
var
  FontDir, UserFontsDir, Dest, AnsiDest, RegName, RegData: string;
  Files, Names: TStringList;
  Reg: TRegistry;
  I, J: Integer;
  ResBuf: QWord;
  AlreadyRegistered: Boolean;
begin
  Result := False;
  try
    FontDir := GetHDThemaPackageDirectory + 'font';
    if not DirectoryExistsUTF8(FontDir) then
    begin
      HDLog('Fontes: pasta nao encontrada: ' + FontDir);
      Exit;
    end;

    UserFontsDir := AppendPathDelim(GetEnvironmentVariableUTF8('LOCALAPPDATA')) +
      'Microsoft' + PathDelim + 'Windows' + PathDelim + 'Fonts';
    if not DirectoryExistsUTF8(UserFontsDir) then
      ForceDirectory(UserFontsDir);

    Files := FindAllFiles(FontDir, '*.ttf', False);
    try
      HDLog(Format('Fontes: %d arquivos .ttf na pasta do pacote', [Files.Count]));

      Reg := TRegistry.Create;
      try
        // Explícito: nunca confiar no default da versão do FPC
        Reg.RootKey := HKEY_CURRENT_USER;
        if not Reg.OpenKey(UserFontsRegKey, True) then
        begin
          HDLog('Fontes: FALHA ao abrir chave do registro: ' + UserFontsRegKey);
          Exit;
        end;

        for I := 0 to Files.Count - 1 do
        begin
          Dest := AppendPathDelim(UserFontsDir) + ExtractFileName(Files[I]);
          if not FileExistsUTF8(Dest) then
          begin
            CopyHDFile(Files[I], Dest);
            HDLog('Fontes: copiado ' + ExtractFileName(Files[I]));
          end;

          // Não duplica entradas (ex.: quando o usuário já instalou manualmente)
          AlreadyRegistered := False;
          Names := TStringList.Create;
          try
            Reg.GetValueNames(Names);
            for J := 0 to Names.Count - 1 do
            begin
              RegData := Reg.ReadString(Names[J]);
              if SameText(RegData, Dest) then
              begin
                AlreadyRegistered := True;
                Break;
              end;
            end;
          finally
            Names.Free;
          end;

          if not AlreadyRegistered then
          begin
            RegName := ChangeFileExt(ExtractFileName(Files[I]), '') + ' (TrueType)';
            Reg.WriteString(RegName, Dest);
            HDLog('Fontes: registro "' + RegName + '"');
          end;

          // Disponibiliza na sessão atual (sem precisar de logoff)
          AnsiDest := UTF8ToSys(Dest);
          AddFontResourceHD(PAnsiChar(AnsiDest));
        end;

        // Avisa aplicativos em execução SEM risco de travar a IDE:
        // timeout de 100ms por janela e ignora janelas travadas
        ResBuf := 0;
        SendMessageTimeoutHD(HD_HWNDBROADCAST, WM_HD_FONTCHANGE, 0, 0,
          HD_SMTO_ABORTIFHUNG, 100, @ResBuf);
        Result := True;
        HDLog('Fontes: instalacao concluida com sucesso');
      finally
        Reg.Free;
      end;
    finally
      Files.Free;
    end;
  except
    on E: Exception do
    begin
      HDLog('Fontes: ERRO - ' + E.ClassName + ': ' + E.Message);
      DebugLn(['HDThema: erro ao instalar fontes: ', E.Message]);
    end;
  end;
end;

procedure ApplyHDThemaEditorFont;
var
  Cfg: TConfigStorage;
begin
  try
    // LoadFromDisk=True: preserva todas as demais chaves da IDE
    Cfg := GetIDEConfigStorage('editoroptions.xml', True);
    try
      // Mesmo caminho que a IDE usa: as propriedades publicadas de
      // TEditorOptions são gravadas em EditorOptions/Misc/ (WriteObject)
      Cfg.SetDeleteValue('EditorOptions/Misc/EditorFont',
        HDThemaEditorFontName, '');
      Cfg.SetDeleteValue('EditorOptions/Misc/EditorFontSize',
        HDThemaEditorFontSize, 0);
    finally
      Cfg.Free;
    end;
    HDLog(Format('Fonte do editor gravada: %s %d (aplica no proximo boot)',
      [HDThemaEditorFontName, HDThemaEditorFontSize]));
  except
    on E: Exception do
    begin
      HDLog('Fonte do editor: ERRO - ' + E.Message);
      DebugLn(['HDThema: erro ao definir fonte do editor: ', E.Message]);
    end;
  end;
end;

procedure ResetHDThemaEditorFont;
var
  Cfg: TConfigStorage;
begin
  try
    Cfg := GetIDEConfigStorage('editoroptions.xml', True);
    try
      // Sem as chaves, a IDE volta ao padrão dela
      Cfg.DeleteValue('EditorOptions/Misc/EditorFont');
      Cfg.DeleteValue('EditorOptions/Misc/EditorFontSize');
      // A fonte que a IDE realmente lê fica em Display. Só remove se for a
      // nossa: outra fonte ali foi escolhida pelo usuário.
      if Cfg.GetValue('EditorOptions/Display/EditorFont', '') = HDThemaEditorFontName then
      begin
        Cfg.DeleteValue('EditorOptions/Display/EditorFont');
        Cfg.DeleteValue('EditorOptions/Display/EditorFontSize');
      end;
    finally
      Cfg.Free;
    end;
    HDLog('Fonte do editor restaurada ao padrao da IDE');
  except
    on E: Exception do
    begin
      HDLog('Fonte do editor: ERRO ao restaurar - ' + E.Message);
      DebugLn(['HDThema: erro ao restaurar fonte do editor: ', E.Message]);
    end;
  end;
end;

end.
