unit HDThemaHelpStyle;

{$mode objfpc}{$H+}

{
  View: estilo escuro para as dicas em HTML da IDE (painel de ajuda do Inspetor de
  Objetos e dicas do editor).

  A IDE usa docs/lazdoc.css, com fundo amarelo. Aqui o provedor de páginas dela é
  envolvido por outro, que responde a esse arquivo com o estilo abaixo e repassa todo o
  resto. Nenhum arquivo do Lazarus é alterado.
}

interface

{ Chamar em Register, só no tema Dark: a IDE já criou o provedor padrão dela }
procedure InstallHDThemaHelpStyle;

implementation

uses
  Classes, SysUtils, IDEHelpIntf;

const
  StyleURL = 'lazdoc://lazarus/lazdoc.css';
  // mesmas regras de docs/lazdoc.css, com as cores do tema
  DarkStyle =
    'body { background: #2d2f32 }' + LineEnding +
    'body, p, th, td, caption, h1, h2, h3, ul, ol, dl { color: #dbdbdb; font-family: sans-serif }' + LineEnding +
    'div { margin: 0 0 0 0px; padding: 0 0 0 0 }' + LineEnding +
    'div.header { margin-bottom: 0px }' + LineEnding +
    'div.title { font-weight: bold; font-size: 14px; color: #6cb6ff }' + LineEnding +
    'div.focushint { text-align: right; font-size: 10px; color: #6cb6ff }' + LineEnding +
    'tt, span.keyword, pre { font-family: Courier, monospace }' + LineEnding +
    'body, p, th, td, caption, ul, ol, dl, tt, span.kw, pre { font-size: 14px }' + LineEnding +
    'A:link { color: #6cb6ff }' + LineEnding +
    'A:visited { color: #9fc5f0 }' + LineEnding +
    'A:active { color: #ff7b72 }' + LineEnding +
    'A { text-decoration: none }' + LineEnding +
    'A:hover { text-decoration: underline }' + LineEnding +
    'h1, h2, td.h2 { color: #6cb6ff }' + LineEnding +
    'h3, td.h3 { font-size: 12pt }' + LineEnding +
    'span.symbol { color: #dbdbdb }' + LineEnding +
    'span.keyword { font-weight: bold }' + LineEnding +
    'span.comment { color: #7fae6e; font-style: italic; font-family: monospace }' + LineEnding +
    'span.directive { color: #d7ba7d; font-style: italic }' + LineEnding +
    'span.number { color: #b5cea8 }' + LineEnding +
    'span.character { color: #7fae6e }' + LineEnding +
    'span.string { color: #6cb6ff }' + LineEnding +
    'span.assembler { color: #8fc98f }' + LineEnding +
    'td.pre { white-space: pre }' + LineEnding +
    'p.cmt { color: #9a9a9a }' + LineEnding +
    'span.warning { color: #ff7b72; font-weight: bold }' + LineEnding +
    'span.file { color: #8fc98f }' + LineEnding +
    'table.remark { background-color: #36414a }' + LineEnding +
    'table.bar { background-color: #36414a }' + LineEnding +
    'span.bartitle { font-weight: bold; font-style: italic; color: #9fc5f0 }' + LineEnding +
    'dl { border: 3px double #ccc; padding: 0.5em }' + LineEnding +
    'dt { float: left; clear: left; width: auto; padding-right: 20px; font-weight: bold; color: #8fc98f }' + LineEnding +
    'dd { margin: 0 0 0 110px; padding: 0 0 0.5em 0 }';

type
  THDThemaHTMLProvider = class(TAbstractIDEHTMLProvider)
  private
    FInner: TAbstractIDEHTMLProvider;
    function Inner: TAbstractIDEHTMLProvider;
  protected
    procedure SetBaseURL(const AValue: string); override;
  public
    constructor Create(TheOwner: TComponent); override;
    function URLHasStream(const URL: string): Boolean; override;
    procedure OpenURLAsync(const URL: string); override;
    function GetStream(const URL: string; Shared: Boolean): TStream; override;
    procedure ReleaseStream(const URL: string); override;
    function MakeURLAbsolute(const aBaseURL, aURL: string): string; override;
  end;

var
  CreateInnerProvider: TCreateIDEHTMLProviderEvent = nil;

function CreateProvider(Owner: TComponent): TAbstractIDEHTMLProvider;
begin
  Result := THDThemaHTMLProvider.Create(Owner);
end;

procedure InstallHDThemaHelpStyle;
begin
  if (CreateInnerProvider <> nil) or (CreateIDEHTMLProvider = nil) then
    Exit;
  CreateInnerProvider := CreateIDEHTMLProvider;
  CreateIDEHTMLProvider := @CreateProvider;
end;

{ THDThemaHTMLProvider }

constructor THDThemaHTMLProvider.Create(TheOwner: TComponent);
begin
  inherited Create(TheOwner);
  FInner := CreateInnerProvider(Self);
end;

function THDThemaHTMLProvider.Inner: TAbstractIDEHTMLProvider;
begin
  // o visualizador é ligado a este provedor depois de criado
  FInner.ControlIntf := ControlIntf;
  Result := FInner;
end;

procedure THDThemaHTMLProvider.SetBaseURL(const AValue: string);
begin
  inherited SetBaseURL(AValue);
  Inner.BaseURL := AValue;
end;

function THDThemaHTMLProvider.URLHasStream(const URL: string): Boolean;
begin
  Result := Inner.URLHasStream(URL);
end;

procedure THDThemaHTMLProvider.OpenURLAsync(const URL: string);
begin
  Inner.OpenURLAsync(URL);
end;

function THDThemaHTMLProvider.GetStream(const URL: string; Shared: Boolean): TStream;
begin
  // um stream compartilhado pertence ao provedor da IDE
  if (not Shared) and SameText(URL, StyleURL) then
    Result := TStringStream.Create(DarkStyle)
  else
    Result := Inner.GetStream(URL, Shared);
end;

procedure THDThemaHTMLProvider.ReleaseStream(const URL: string);
begin
  Inner.ReleaseStream(URL);
end;

function THDThemaHTMLProvider.MakeURLAbsolute(const aBaseURL, aURL: string): string;
begin
  Result := Inner.MakeURLAbsolute(aBaseURL, aURL);
end;

end.
