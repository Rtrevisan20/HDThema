unit HDThemaIDEColors;

{$mode objfpc}{$H+}

{
  Model: cores que a IDE guarda nas próprias opções e que não combinam com o tema Dark:

  - cabeçalhos da janela Mensagens: o padrão (amarelo, verde e azul fortes) foi feito
    para texto preto e esconde o texto claro;
  - Inspetor de Objetos: fundo rosa das propriedades com valores diferentes entre os
    componentes selecionados, e o bordô e o verde escuros dos valores alterados, das
    referências e das subpropriedades, e o cinza fraco das propriedades somente leitura.

  Só são trocadas as cores que ainda estão no padrão da IDE: o que o usuário escolheu nas
  opções fica como está. No tema Light, as nossas voltam ao padrão.
}

interface

{ Chamar no boot, em libhEnvironmentOptionsLoaded: a IDE já abriu o arquivo de opções,
  mas só depois lê dele estas cores. }
procedure ApplyHDThemaIDEColors(ADark: Boolean);

implementation

uses
  Graphics, EnvironmentOpts;

type
  TIDEColor = record
    Path: string;
    IDEDefault, Dark: TColor;
  end;

const
  MsgPath = 'EnvironmentOptions/MsgView/Colors/';
  OIPath = 'ObjectInspectorOptions/Color/';
  // caminhos e padrões de ide/envguioptions.pas e ideintf/objectinspector.pp
  IDEColors: array[0..8] of TIDEColor = (
    (Path: MsgPath + 'Running';    IDEDefault: clYellow;          Dark: TColor($00204A5C)), // #5C4A20
    (Path: MsgPath + 'Success';    IDEDefault: TColor($0060FF60); Dark: TColor($0035522A)), // #2A5235
    (Path: MsgPath + 'Failed';     IDEDefault: TColor($006060FF); Dark: TColor($0030306B)), // #6B3030
    (Path: MsgPath + 'AutoHeader'; IDEDefault: clSkyBlue;         Dark: TColor($00664A2F)), // #2F4A66
    // a IDE desenha a linha com esta cor menos $282828: #536274 vira #2B3A4C
    (Path: OIPath + 'ValueDifferBackgrnd'; IDEDefault: TColor($00F0F0FF); Dark: TColor($00746253)),
    (Path: OIPath + 'Value';         IDEDefault: clMaroon; Dark: TColor($00756CE0)),   // #E06C75
    (Path: OIPath + 'References';    IDEDefault: clMaroon; Dark: TColor($00756CE0)),   // #E06C75
    (Path: OIPath + 'SubProperties'; IDEDefault: clGreen;  Dark: TColor($008FC98F)),   // #8FC98F
    (Path: OIPath + 'ReadOnly';      IDEDefault: clGrayText; Dark: TColor($00A0A0A0))); // #A0A0A0

procedure ApplyHDThemaIDEColors(ADark: Boolean);
var
  Item: TIDEColor;
  Current, Old, New: TColor;
begin
  if (EnvironmentOptions = nil) or (EnvironmentOptions.XMLCfg = nil) then
    Exit;
  for Item in IDEColors do
  begin
    if ADark then
    begin
      Old := Item.IDEDefault;
      New := Item.Dark;
    end
    else
    begin
      Old := Item.Dark;
      New := Item.IDEDefault;
    end;
    Current := EnvironmentOptions.XMLCfg.GetValue(Item.Path, Item.IDEDefault);
    if Current = Old then
      EnvironmentOptions.XMLCfg.SetDeleteValue(Item.Path, New, Item.IDEDefault);
  end;
end;

end.
