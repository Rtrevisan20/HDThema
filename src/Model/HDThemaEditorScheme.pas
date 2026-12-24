unit HDThemaEditorScheme;

{$mode objfpc}{$H+}

{
  Model: Esquema de cores do EDITOR (SynEdit) "HDThema_HardDev".
  Cores convertidas do arquivo HardDev-theme 22.0.reg (Delphi, BGR $00BBGGRR)
  para o formato de color schemes do Lazarus (TColor decimal = mesmo BGR).

  A IDE carrega automaticamente arquivos *.xml da pasta:
    <PrimaryConfigPath>\userschemes\
  O esquema aparece em: Ferramentas -> Opções -> Editor -> Exibir -> Cores
}

interface

uses
  Classes, SysUtils,
  LazFileUtils, LazLoggerBase, LazConf,
  LazConfigStorage, BaseIDEIntf;

const
  HDThemaSchemeName = 'HDThema_HardDev';
  HDThemaSchemeFileName = 'HDThema_HardDev.xml';

function BuildHDThemaSchemeXML: string;
procedure EnsureHDThemaEditorSchemeInstalled;

{
  Seleção do esquema de cores por linguagem. A IDE guarda em
  editoroptions.xml -> EditorOptions/Color/Lang<X>/ColorScheme/Value
  e as cores são lidas do esquema pelo NOME (factory). A IDE NÃO salva
  editoroptions.xml no desligamento normal, então a escrita sobrevive
  até o próximo boot, quando a IDE aplica o esquema automaticamente.
}
function GetHDThemaEditorSchemeSelection: String;
procedure SetHDThemaEditorSchemeSelection(const ASchemeName: String);

procedure DeleteHDThemaEditorScheme;

implementation

const
  // Paleta HardDev (TColor decimal, BGR — mesma codificação do .reg do Delphi)
  clHDChrome    = 3288877;   // #2D2F32  fundo (R:45 G:47 B:50)
  clHDText      = 16776954;  // #FAFEFF  texto puro
  clHDIdent     = 14408667;  // #DBDBDB  identifier/symbol
  clHDKeyword   = 16764262;  // #66CDFF  palavras reservadas
  clHDComment   = 4487762;   // #527A44  comentários
  clHDString    = 4017094;   // #C64B3D  strings
  clHDNumber    = 11062965;  // #B5CEA8  números/float
  clHDHex       = 10007643;  // #5BB498  hex
  clHDPreproc   = 11770957;  // #4D9CB3  diretivas/preprocessor
  clHDAsm       = 13689840;  // #F0E3D0  assembler
  clHDChar      = 11173375;  // #FF7FAA  caracteres/octal
  clHDHot       = 16744234;  // #2A7FFF  links (Hot Link do .reg)
  clHDLineNumber= 8750469;   // #858585  números de linha
  clHDLineHlBg  = 1840393;   // #09151C  line highlight / right margin
  clHDBlockFg   = 13948116;  // #D4D4D4  texto selecionado (marked block)
  clHDBlockBg   = 7884582;   // #264F78  fundo da seleção
  clHDFindBg    = 6970449;   // #515C6A  busca atual / incremental
  clHDFindAllBg = 4877130;   // #4A6B4A  demais ocorrências
  clHDBraceBg   = 12599360;  // #4040C0  realce de chaves
  clHDErrorBg   = 3296459;   // #CB4C32  linha de erro
  clHDExecBg    = 5278385;   // #B18A50  ponto de execução
  clHDBrkBg     = 16610163;  // #7373FD  breakpoint ativo
  clHDBrkDisBg  = 5921370;   // #5A5A5A  breakpoint desativado/inválido
  clHDBrkDisFg  = 13427438;  // #EEE2CC  texto breakpoint desativado
  clHDSyncBg    = 4668213;   // #353B47  sync edit (fundo)
  clHDSyncFg    = 7818037;   // #354B77  sync edit (realce)
  clHDTags      = 12378367;  // #FFE0BC  tags XML (bold)
  clHDBorder    = 4538687;   // #3F4145  bordas suaves
  clHDDiffAdd   = 6600168;   // #E8B564  diff: adicionada
  clHDDiffDel   = 5796067;   // #E37058  diff: removida
  clHDDiffMove  = 10599544;  // #78BCA1  diff: movida

const
  HDThemaSchemeLines: array[0..243] of string = (
  '<?xml version="1.0" encoding="UTF-8"?>',
  '<CONFIG>',
  '  <Lazarus>',
  '    <ColorSchemes Version="13">',
  '      <Names Count="1">',
  '        <Item1 Value="HDThema_HardDev"/>',
  '      </Names>',
  '      <Globals Version="13">',
  '        <SchemeHDThema_HardDev>',
  // ---------- Cores globais do editor ----------
  '          <ahaDefault Background="3288877" Foreground="16776954"/>',
  '          <ahaLineNumber Background="3288877" Foreground="8750469"/>',
  '          <ahaGutter Background="3288877"/>',
  '          <ahaGutterSeparator Background="3288877" Foreground="8750469"/>',
  '          <ahaCodeFoldingTree Background="3288877" Foreground="16776954"/>',
  '          <ahaOverviewGutter Foreground="8750469" Background="3288877" FrameColor="4538687"/>',
  '          <ahaRightMargin Foreground="clSilver" Background="1840393"/>',
  '          <ahaLineHighlight Background="1840393" ForePriority="500" BackPriority="500" FramePriority="500"/>',
  '          <ahaModifiedLine Background="3288877" Foreground="clLime" FrameColor="clYellow"/>',
  '          <ahaHighlightAll Background="4877130" Foreground="clWhite" ForePriority="4000" BackPriority="4000" FramePriority="4000"/>',
  '          <ahaHighlightWord Background="6970449" Foreground="clBlack" ForePriority="3000" BackPriority="3000" FramePriority="3000"/>',
  '          <ahaIncrementalSearch Background="6970449" Foreground="clBlack" ForePriority="4000" BackPriority="4000" FramePriority="4000"/>',
  '          <ahaWordGroup FrameColor="6970449" ForePriority="3000" BackPriority="3000" FramePriority="3000"/>',
  '          <ahaBracketMatch Background="12599360" Foreground="clSilver" ForePriority="3000" BackPriority="3000" FramePriority="3000"/>',
  '          <ahaMouseLink Foreground="16744234" FrameColor="16744234" FrameEdges="sfeBottom" ForePriority="1500" BackPriority="2500" FramePriority="7500"/>',
  '          <ahaFoldedCode Foreground="16776954" FrameColor="16776954" ForePriority="8000" BackPriority="8000" FramePriority="8000"/>',
  '          <ahaSpecialVisibleChars Foreground="8750469" ForePriority="8100" BackPriority="8100" FramePriority="8100"/>',
  '          <ahaTextBlock Background="7884582" Foreground="13948116" ForePriority="7000" BackPriority="7000" FramePriority="7000"/>',
  '          <ahaSyncroEditArea Background="4668213" Foreground="clWhite" ForePriority="2000" BackPriority="2000" FramePriority="2000"/>',
  '          <ahaSyncroEditCur Foreground="7818037" FrameColor="7818037" ForePriority="6000" BackPriority="6000" FramePriority="6000"/>',
  '          <ahaSyncroEditSync Foreground="7818037" FrameColor="7818037" ForePriority="6000" BackPriority="6000" FramePriority="6000"/>',
  '          <ahaSyncroEditOther FrameColor="8750469" ForePriority="6000" BackPriority="6000" FramePriority="6000"/>',
  '          <ahaTemplateEditCur FrameColor="16744234" ForePriority="6000" BackPriority="6000" FramePriority="6000"/>',
  '          <ahaTemplateEditSync FrameColor="16744234" ForePriority="6000" BackPriority="6000" FramePriority="6000"/>',
  '          <ahaTemplateEditOther FrameColor="8750469" ForePriority="6000" BackPriority="6000" FramePriority="6000"/>',
  '          <ahaTopInfoHint Background="3288877" Foreground="16776954" FrameColor="4538687" ForePriority="8500" BackPriority="8500" FramePriority="8500"/>',
  '          <ahaErrorLine Background="3296459" Foreground="clWhite" ForePriority="500" BackPriority="500" FramePriority="500"/>',
  '          <ahaExecutionPoint Background="5278385" Foreground="clBlack" ForePriority="500" BackPriority="500" FramePriority="500"/>',
  '          <ahaEnabledBreakpoint Background="16610163" Foreground="clBlack" ForePriority="500" BackPriority="500" FramePriority="500"/>',
  '          <ahaDisabledBreakpoint Background="5921370" Foreground="13427438" ForePriority="500" BackPriority="500" FramePriority="500"/>',
  '          <ahaInvalidBreakpoint Background="5921370" Foreground="13427438" ForePriority="500" BackPriority="500" FramePriority="500"/>',
  '          <ahaUnknownBreakpoint Background="5921370" Foreground="13427438" ForePriority="500" BackPriority="500" FramePriority="500"/>',
  '          <ahaIfDefBlockInactive Foreground="8750469" ForeAlpha="150" ForePriority="9050" BackPriority="9050" FramePriority="9050"/>',
  '          <ahaIfDefBlockActive ForePriority="9000" BackPriority="9000" FramePriority="9000"/>',
  '          <ahaIfDefBlockTmpActive ForePriority="9000" BackPriority="9000" FramePriority="9000"/>',
  '          <ahaIfDefNodeActive ForePriority="9050" BackPriority="9050" FramePriority="9050"/>',
  '          <ahaIfDefNodeInactive ForePriority="9150" BackPriority="9150" FramePriority="9150"/>',
  '          <ahaIfDefNodeTmpActive ForePriority="9050" BackPriority="9050" FramePriority="9050"/>',
  '          <ahaIdentComplWindow Background="3288877" Foreground="14408667"/>',
  '          <ahaIdentComplWindowBorder Foreground="4538687"/>',
  '          <ahaIdentComplWindowHighlight Foreground="16764262"/>',
  '          <ahaOutlineLevel1Color Foreground="16764262" MarkupFoldLineColor="16764262"/>',
  '          <ahaOutlineLevel2Color Foreground="11173375" MarkupFoldLineColor="11173375"/>',
  '          <ahaOutlineLevel3Color Foreground="11062965" MarkupFoldLineColor="11062965"/>',
  '          <ahaOutlineLevel4Color Foreground="10007643" MarkupFoldLineColor="10007643"/>',
  '          <ahaOutlineLevel5Color Foreground="16744234" MarkupFoldLineColor="16744234"/>',
  '          <ahaOutlineLevel6Color Foreground="11770957" MarkupFoldLineColor="11770957"/>',
  '        </SchemeHDThema_HardDev>',
  '      </Globals>',
  // ---------- Object Pascal ----------
  '      <LangObjectPascal Version="13">',
  '        <SchemeHDThema_HardDev>',
  '          <Assembler Foreground="13689840"/>',
  '          <Comment Foreground="4487762"/>',
  '          <Directive Foreground="11770957"/>',
  '          <Number Foreground="11062965"/>',
  '          <Reserved_word Foreground="16764262"/>',
  '          <String Foreground="4017094"/>',
  '          <Symbol Foreground="14408667"/>',
  '          <Identifier Foreground="14408667"/>',
  '        </SchemeHDThema_HardDev>',
  '      </LangObjectPascal>',
  // ---------- Form definition (.lfm/.dfm) ----------
  '      <LangLazarus_Form_definition Version="13">',
  '        <SchemeHDThema_HardDev>',
  '          <Comment Foreground="4487762"/>',
  '          <Key Foreground="clWhite"/>',
  '          <Number Foreground="11062965"/>',
  '          <String Foreground="4017094"/>',
  '        </SchemeHDThema_HardDev>',
  '      </LangLazarus_Form_definition>',
  // ---------- XML ----------
  '      <LangXML_document Version="13">',
  '        <SchemeHDThema_HardDev>',
  '          <Comment Foreground="4487762"/>',
  '          <Element_Name Foreground="12378367" Style="fsBold"/>',
  '          <Attribute_Name Foreground="clWhite"/>',
  '          <Attribute_Value Foreground="clWhite"/>',
  '          <Namespace_Attribute_Name Foreground="clWhite"/>',
  '          <Namespace_Attribute_Value Foreground="clWhite"/>',
  '          <CDATA_Section Foreground="13689840"/>',
  '          <DOCTYPE_Section Foreground="11770957"/>',
  '          <Entity_Reference Foreground="11173375"/>',
  '          <Processing_Instruction Foreground="11770957"/>',
  '          <Text Foreground="16776954"/>',
  '        </SchemeHDThema_HardDev>',
  '      </LangXML_document>',
  // ---------- HTML ----------
  '      <LangHTML_document Version="13">',
  '        <SchemeHDThema_HardDev>',
  '          <Comment Foreground="4487762"/>',
  '          <Identifier Foreground="14408667"/>',
  '          <Reserved_word Foreground="16764262"/>',
  '          <Value Foreground="4017094"/>',
  '          <Unknown_word Foreground="clRed"/>',
  '          <Escape_ampersand Foreground="11173375"/>',
  '          <Asp Foreground="4017094"/>',
  '        </SchemeHDThema_HardDev>',
  '      </LangHTML_document>',
  // ---------- C/C++ ----------
  '      <LangC__ Version="13">',
  '        <SchemeHDThema_HardDev>',
  '          <Assembler Foreground="13689840"/>',
  '          <Comment Foreground="4487762"/>',
  '          <Number Foreground="11062965"/>',
  '          <Preprocessor Foreground="11770957"/>',
  '          <Reserved_word Foreground="16764262"/>',
  '          <String Foreground="4017094"/>',
  '          <Symbol Foreground="14408667"/>',
  '        </SchemeHDThema_HardDev>',
  '      </LangC__>',
  // ---------- Java ----------
  '      <LangJava Version="13">',
  '        <SchemeHDThema_HardDev>',
  '          <Comment Foreground="4487762"/>',
  '          <Documentation Foreground="4487762"/>',
  '          <Number Foreground="11062965"/>',
  '          <Reserved_word Foreground="16764262"/>',
  '          <String Foreground="4017094"/>',
  '        </SchemeHDThema_HardDev>',
  '      </LangJava>',
  // ---------- Perl ----------
  '      <LangPerl Version="13">',
  '        <SchemeHDThema_HardDev>',
  '          <Comment Foreground="4487762"/>',
  '          <Number Foreground="11062965"/>',
  '          <Pragma Foreground="16764262"/>',
  '          <Reserved_word Foreground="16764262"/>',
  '          <String Foreground="4017094"/>',
  '          <Variable Foreground="14408667"/>',
  '        </SchemeHDThema_HardDev>',
  '      </LangPerl>',
  // ---------- Shell ----------
  '      <LangUNIX_Shell_Script Version="13">',
  '        <SchemeHDThema_HardDev>',
  '          <Comment Foreground="4487762"/>',
  '          <Number Foreground="11062965"/>',
  '          <Reserved_word Foreground="16764262"/>',
  '          <String Foreground="4017094"/>',
  '          <Variable Foreground="14408667"/>',
  '        </SchemeHDThema_HardDev>',
  '      </LangUNIX_Shell_Script>',
  // ---------- Python ----------
  '      <LangPython Version="13">',
  '        <SchemeHDThema_HardDev>',
  '          <Comment Foreground="4487762"/>',
  '          <Documentation Foreground="4487762"/>',
  '          <Float Foreground="11062965"/>',
  '          <Hexadecimal Foreground="10007643"/>',
  '          <Number Foreground="11062965"/>',
  '          <Octal Foreground="11173375"/>',
  '          <Non_reserved_keyword Foreground="14408667"/>',
  '          <Reserved_word Foreground="16764262"/>',
  '          <String Foreground="4017094"/>',
  '          <SyntaxError Foreground="clRed"/>',
  '        </SchemeHDThema_HardDev>',
  '      </LangPython>',
  // ---------- PHP ----------
  '      <LangPHP Version="13">',
  '        <SchemeHDThema_HardDev>',
  '          <Comment Foreground="4487762"/>',
  '          <Number Foreground="11062965"/>',
  '          <Reserved_word Foreground="16764262"/>',
  '          <String Foreground="4017094"/>',
  '        </SchemeHDThema_HardDev>',
  '      </LangPHP>',
  // ---------- SQL ----------
  '      <LangSQL Version="13">',
  '        <SchemeHDThema_HardDev>',
  '          <Comment Foreground="4487762"/>',
  '          <Number Foreground="11062965"/>',
  '          <Data_type Foreground="16764262"/>',
  '          <Default_packages Foreground="16764262"/>',
  '          <Exception Foreground="clRed"/>',
  '          <Function Foreground="14408667"/>',
  '          <Reserved_word Foreground="16764262"/>',
  '          <Reserved_word__PL_SQL_ Foreground="16764262"/>',
  '          <SQL_Plus_command Foreground="11770957"/>',
  '          <String Foreground="4017094"/>',
  '        </SchemeHDThema_HardDev>',
  '      </LangSQL>',
  // ---------- Javascript ----------
  '      <LangJavascript Version="13">',
  '        <SchemeHDThema_HardDev>',
  '          <Comment Foreground="4487762"/>',
  '          <Number Foreground="11062965"/>',
  '          <Reserved_word Foreground="16764262"/>',
  '          <String Foreground="4017094"/>',
  '        </SchemeHDThema_HardDev>',
  '      </LangJavascript>',
  // ---------- Diff ----------
  '      <LangDiff_File Version="13">',
  '        <SchemeHDThema_HardDev>',
  '          <Diff_Added_line Foreground="6600168"/>',
  '          <Diff_Removed_line Foreground="5796067"/>',
  '          <Diff_Changed_Line Foreground="10599544"/>',
  '          <Diff_New_File Foreground="6600168" Style="fsBold"/>',
  '          <Diff_Original_File Foreground="5796067" Style="fsBold"/>',
  '        </SchemeHDThema_HardDev>',
  '      </LangDiff_File>',
  // ---------- Demais linguagens: fundo/texto escuros ----------
  '      <LangPlain_Text Version="13">',
  '        <SchemeHDThema_HardDev>',
  '          <ahaDefault Background="3288877" Foreground="16776954"/>',
  '        </SchemeHDThema_HardDev>',
  '      </LangPlain_Text>',
  '      <LangCascading_style_sheets Version="13">',
  '        <SchemeHDThema_HardDev>',
  '          <ahaDefault Background="3288877" Foreground="16776954"/>',
  '        </SchemeHDThema_HardDev>',
  '      </LangCascading_style_sheets>',
  '      <LangPike Version="13">',
  '        <SchemeHDThema_HardDev>',
  '          <ahaDefault Background="3288877" Foreground="16776954"/>',
  '        </SchemeHDThema_HardDev>',
  '      </LangPike>',
  '      <LangDisassembler_Window Version="13">',
  '        <SchemeHDThema_HardDev>',
  '          <ahaDefault Background="3288877" Foreground="16776954"/>',
  '        </SchemeHDThema_HardDev>',
  '      </LangDisassembler_Window>',
  '      <LangMS_DOS_batch_language Version="13">',
  '        <SchemeHDThema_HardDev>',
  '          <Comment Foreground="4487762"/>',
  '          <Key Foreground="14408667"/>',
  '          <Number Foreground="11062965"/>',
  '          <Variable Foreground="16744234"/>',
  '        </SchemeHDThema_HardDev>',
  '      </LangMS_DOS_batch_language>',
  '      <LangINI_file Version="13">',
  '        <SchemeHDThema_HardDev>',
  '          <Comment Foreground="4487762"/>',
  '          <Number Foreground="11062965"/>',
  '          <Section Foreground="16764262"/>',
  '        </SchemeHDThema_HardDev>',
  '      </LangINI_file>',
  '      <Langpo_language_files Version="13">',
  '        <SchemeHDThema_HardDev>',
  '          <Comment Foreground="4487762"/>',
  '          <Flags Foreground="11770957"/>',
  '          <Identifier Foreground="14408667"/>',
  '          <Key Foreground="16764262"/>',
  '          <Previous_value Foreground="8750469"/>',
  '          <String Foreground="4017094"/>',
  '        </SchemeHDThema_HardDev>',
  '      </Langpo_language_files>',
  '    </ColorSchemes>',
  '  </Lazarus>',
  '</CONFIG>'
  );

function BuildHDThemaSchemeXML: string;
var
  I: Integer;
begin
  Result := '';
  for I := Low(HDThemaSchemeLines) to High(HDThemaSchemeLines) do
    Result := Result + HDThemaSchemeLines[I] + sLineBreak;
end;

procedure EnsureHDThemaEditorSchemeInstalled;
var
  SchemeDir, SchemeFile: string;
  Lines: TStringList;
begin
  try
    SchemeDir := AppendPathDelim(GetPrimaryConfigPath) + 'userschemes';
    if not DirectoryExistsUTF8(SchemeDir) then
      CreateDirUTF8(SchemeDir);
    SchemeFile := AppendPathDelim(SchemeDir) + HDThemaSchemeFileName;

    // Sempre regrava: o esquema é gerado pelo HDThema e se auto-atualiza.
    // (Personalizações devem ser salvas pela própria IDE com outro nome.)
    Lines := TStringList.Create;
    try
      Lines.Text := BuildHDThemaSchemeXML;
      Lines.SaveToFile(SchemeFile);
    finally
      Lines.Free;
    end;
  except
    on E: Exception do
      DebugLn(['HDThema: erro ao instalar esquema do editor: ', E.Message]);
  end;
end;

const
  // Elementos de linguagem válidos em editoroptions.xml (StrToValidXMLName
  // do nome da linguagem) — mesmos nomes das seções Lang* do esquema
  HDThemaSchemeLangs: array[0..19] of string = (
    'ObjectPascal', 'Lazarus_Form_definition', 'XML_document', 'HTML_document',
    'C__', 'Perl', 'Java', 'UNIX_Shell_Script', 'Python', 'PHP', 'SQL',
    'Javascript', 'Diff_File', 'MS_DOS_batch_language', 'INI_file',
    'po_language_files', 'Plain_Text', 'Cascading_style_sheets', 'Pike',
    'Disassembler_Window');

function GetHDThemaEditorSchemeSelection: String;
var
  Cfg: TConfigStorage;
begin
  Result := '';
  try
    // LoadFromDisk=True: preserva todas as demais chaves da IDE
    Cfg := GetIDEConfigStorage('editoroptions.xml', True);
    try
      Result := Cfg.GetValue('EditorOptions/Color/LangObjectPascal/ColorScheme/Value', '');
    finally
      Cfg.Free;
    end;
  except
    on E: Exception do
      DebugLn(['HDThema: erro ao ler seleção do esquema do editor: ', E.Message]);
  end;
end;

procedure SetHDThemaEditorSchemeSelection(const ASchemeName: String);
var
  Cfg: TConfigStorage;
  I: Integer;
begin
  try
    // LoadFromDisk=True: preserva todas as demais chaves da IDE
    Cfg := GetIDEConfigStorage('editoroptions.xml', True);
    try
      for I := Low(HDThemaSchemeLangs) to High(HDThemaSchemeLangs) do
        Cfg.SetDeleteValue(
          'EditorOptions/Color/Lang' + HDThemaSchemeLangs[I] + '/ColorScheme/Value',
          ASchemeName, '');
    finally
      Cfg.Free;
    end;
  except
    on E: Exception do
      DebugLn(['HDThema: erro ao gravar seleção do esquema do editor: ', E.Message]);
  end;
end;

procedure DeleteHDThemaEditorScheme;
var
  SchemeFile: string;
begin
  try
    SchemeFile := AppendPathDelim(AppendPathDelim(GetPrimaryConfigPath) +
      'userschemes') + HDThemaSchemeFileName;
    if FileExistsUTF8(SchemeFile) then
      DeleteFileUTF8(SchemeFile);
  except
    on E: Exception do
      DebugLn(['HDThema: erro ao remover esquema do editor: ', E.Message]);
  end;
end;

end.
