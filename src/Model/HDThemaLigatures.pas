unit HDThemaLigatures;

{$mode objfpc}{$H+}

{
  Model: Liga/desliga as LIGADURAS (ligatures) do editor.

  O suporte a ligaduras do SynEdit é uma diretiva de COMPILAÇÃO
  (IFDEF WINDOWS_LIGATURE em syntextdrawer.pp): quando ativa, todo o
  texto é desenhado via GetCharacterPlacementW com GCP_LIGATE. NÃO há
  flag de runtime — portanto este módulo:

  1. Adiciona/remove "-dWINDOWS_LIGATURE" no <CustomOptions> do
     synedit.lpk (com backup único .hdthema_bak)
  2. Remove os .ppu/.o do SynEdit para forçar a recompilação dele no
     próximo rebuild da IDE
  3. O usuário reconstrói a IDE reinstalando qualquer pacote
     (ex.: o próprio HDThema)

  O estado verdadeiro É o conteúdo do synedit.lpk (o checkbox da
  página de opções lê/escreve a partir dele).
}

interface

uses
  Classes, SysUtils,
  LazFileUtils, LazLoggerBase, FileUtil, LazConf,
  PackageIntf, HDThemaFonts;

function GetHDThemaLigaturesEnabled: Boolean;
procedure SetHDThemaLigaturesEnabled(AValue: Boolean);

implementation

const
  LigatureDefine = '-dWINDOWS_LIGATURE';
  CustomOptionsTag = '<CustomOptions Value="';

function GetSynEditLpkPath: string;
var
  Pkg: TIDEPackage;
  EnvFile: string;
  Lines: TStringList;
  I, P: Integer;
  Line: string;
begin
  Result := '';
  try
    // 1) API de pacotes (disponível com a IDE de pé — caso da página
    //    de opções)
    if PackageEditingInterface <> nil then
    begin
      Pkg := PackageEditingInterface.FindPackageWithName('SynEdit');
      if (Pkg <> nil) and (Pkg.Filename <> '') then
      begin
        Result := Pkg.Filename;
        HDLog('Ligaduras: synedit.lpk via pkgapi = ' + Result);
        Exit;
      end;
    end;

    // 2) Fallback: LazarusDirectory no environmentoptions.xml
    EnvFile := AppendPathDelim(GetPrimaryConfigPath) + 'environmentoptions.xml';
    if FileExistsUTF8(EnvFile) then
    begin
      Lines := TStringList.Create;
      try
        Lines.LoadFromFile(EnvFile);
        for I := 0 to Lines.Count - 1 do
        begin
          P := Pos('<LazarusDirectory Value="', Lines[I]);
          if P > 0 then
          begin
            Line := Copy(Lines[I], P + 25, MaxInt);
            P := Pos('"', Line);
            if P > 0 then
              Line := Trim(Copy(Line, 1, P - 1));
            if Line <> '' then
              Result := AppendPathDelim(Line) + 'components' + PathDelim +
                'synedit' + PathDelim + 'synedit.lpk';
            HDLog('Ligaduras: synedit.lpk via envoptions = ' + Result);
            Exit;
          end;
        end;
      finally
        Lines.Free;
      end;
    end;
    HDLog('Ligaduras: synedit.lpk nao encontrado');
  except
    on E: Exception do
      HDLog('Ligaduras: ERRO ao localizar synedit.lpk - ' + E.Message);
  end;
end;

procedure CleanSynEditPpu(const ASynEditDir: string);
var
  UnitsDir: string;
  FileList: TStringList;
  I: Integer;
begin
  // Força a recompilação do SynEdit no próximo rebuild da IDE
  UnitsDir := AppendPathDelim(ASynEditDir) + 'units';
  if not DirectoryExistsUTF8(UnitsDir) then
    Exit;
  try
    // Máscaras separadas (a multi-máscara "a;b" retornou 0 na prática)
    FileList := FindAllFiles(UnitsDir, '*.ppu', True);
    try
      for I := 0 to FileList.Count - 1 do
        if not DeleteFileUTF8(FileList[I]) then
          HDLog('Ligaduras: nao consegui remover ' + FileList[I]);
      HDLog(Format('Ligaduras: %d arquivos .ppu do SynEdit removidos' +
        ' (recompila no proximo rebuild da IDE)', [FileList.Count]));
    finally
      FileList.Free;
    end;
    FileList := FindAllFiles(UnitsDir, '*.o', True);
    try
      for I := 0 to FileList.Count - 1 do
        DeleteFileUTF8(FileList[I]);
    finally
      FileList.Free;
    end;
  except
    on E: Exception do
      HDLog('Ligaduras: ERRO ao limpar .ppu do SynEdit - ' + E.Message);
  end;
end;

function GetHDThemaLigaturesEnabled: Boolean;
var
  Lpk: string;
  Lines: TStringList;
begin
  Result := False;
  Lpk := GetSynEditLpkPath;
  if (Lpk = '') or not FileExistsUTF8(Lpk) then
    Exit;
  try
    Lines := TStringList.Create;
    try
      Lines.LoadFromFile(Lpk);
      Result := Pos(LigatureDefine, Lines.Text) > 0;
    finally
      Lines.Free;
    end;
  except
    on E: Exception do
      HDLog('Ligaduras: ERRO ao ler synedit.lpk - ' + E.Message);
  end;
end;

procedure SetHDThemaLigaturesEnabled(AValue: Boolean);
var
  Lpk: string;
  Lines: TStringList;
  I, P: Integer;
  Line, NewLine, BakFile: string;
  Current: Boolean;
begin
  try
    Current := GetHDThemaLigaturesEnabled;
    if Current = AValue then
    begin
      // Mesmo sem mudar o estado, limpa os .ppu para garantir que o
      // proximo rebuild recompile o SynEdit com a diretiva atual
      HDLog('Ligaduras: estado ja esta como solicitado (' +
        BoolToStr(AValue, True) + ') - limpando .ppu do SynEdit');
      Lpk := GetSynEditLpkPath;
      if (Lpk <> '') and FileExistsUTF8(Lpk) then
        CleanSynEditPpu(ExtractFilePath(Lpk));
      Exit;
    end;

    Lpk := GetSynEditLpkPath;
    if (Lpk = '') or not FileExistsUTF8(Lpk) then
    begin
      HDLog('Ligaduras: IMPOSSIVEL alterar - synedit.lpk nao encontrado');
      Exit;
    end;

    Lines := TStringList.Create;
    try
      Lines.LoadFromFile(Lpk);
      for I := 0 to Lines.Count - 1 do
      begin
        P := Pos(CustomOptionsTag, Lines[I]);
        if P > 0 then
        begin
          Line := Lines[I];
          if AValue then
          begin
            // Insere o define antes do fechamento do atributo
            P := Pos('"/>', Line);
            if P = 0 then
            begin
              HDLog('Ligaduras: formato inesperado em CustomOptions');
              Exit;
            end;
            NewLine := Copy(Line, 1, P - 1) + ' ' + LigatureDefine +
              Copy(Line, P, MaxInt);
          end
          else
          begin
            // Remove o define (com e sem espaço precedente)
            NewLine := StringReplace(Line, ' ' + LigatureDefine, '', []);
            if NewLine = Line then
              NewLine := StringReplace(Line, LigatureDefine, '', []);
          end;
          Lines[I] := NewLine;
          Break;
        end;
      end;

      // Backup único antes do primeiro patch
      BakFile := Lpk + '.hdthema_bak';
      if not FileExistsUTF8(BakFile) then
        CopyHDFile(Lpk, BakFile);

      Lines.SaveToFile(Lpk);
      HDLog('Ligaduras: synedit.lpk atualizado (' + BoolToStr(AValue, True) + ')');
    finally
      Lines.Free;
    end;

    // Força recompilação do SynEdit no próximo rebuild
    CleanSynEditPpu(ExtractFilePath(Lpk));
  except
    on E: Exception do
      HDLog('Ligaduras: ERRO ao gravar synedit.lpk - ' + E.Message);
  end;
end;

end.
