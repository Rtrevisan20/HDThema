unit HDThemaControls;

{$mode objfpc}{$H+}

{
  View: acabamento dos controles nativos no tema Dark, por cima do MetaDarkStyle:

  - Combobox: o MetaDarkStyle desenha a borda com a cor do fundo e ele some na tela.
    Aqui a borda é desenhada de novo, com realce no mouse e no foco.
  - Listas (e a lista do combobox): com o tema de janela do Windows, o item selecionado
    fica com fundo branco e texto branco. Com o tema só na barra de rolagem, a lista usa
    a cor de seleção do sistema, que o MetaDarkStyle já troca pela do HDThema.
}

interface

uses
  Controls;

{ Pode ser chamada quantas vezes for preciso: cada janela só é ajustada uma vez, e de
  novo se o controle a recriar. }
procedure FixHDThemaControl(AControl: TControl);

implementation

{$IFDEF MSWINDOWS}
uses
  Windows, StdCtrls, Graphics;

type
  TSubclassProc = function(Window: HWND; Msg: UINT; wParam: WPARAM; lParam: LPARAM;
    uIdSubclass: UINT_PTR; dwRefData: DWORD_PTR): LRESULT; stdcall;

  TComboInfo = record
    cbSize: DWORD;
    rcItem, rcButton: TRect;
    stateButton: DWORD;
    hwndCombo, hwndItem, hwndList: HWND;
  end;

function SetWindowSubclass(Window: HWND; Proc: TSubclassProc; Id: UINT_PTR;
  Data: DWORD_PTR): BOOL; stdcall; external 'comctl32.dll';
function RemoveWindowSubclass(Window: HWND; Proc: TSubclassProc;
  Id: UINT_PTR): BOOL; stdcall; external 'comctl32.dll';
function DefSubclassProc(Window: HWND; Msg: UINT; wParam: WPARAM;
  lParam: LPARAM): LRESULT; stdcall; external 'comctl32.dll';
function SetWindowTheme(Window: HWND; SubAppName, SubIdList: PWideChar): HRESULT;
  stdcall; external 'uxtheme.dll';
function GetComboBoxInfo(Window: HWND; var Info: TComboInfo): BOOL; stdcall;
  external 'user32.dll';

const
  FixedProp = 'HDThemaFixed';
  SubclassId = $4844; // "HD"

  clBorder         = TColor($007A7A7A); // a mesma borda dos campos de texto
  clBorderActive   = TColor($00D77800); // #0078D7 - mouse em cima ou foco
  clBorderDisabled = TColor($004D4A48); // #484A4D

procedure DrawComboBorder(Window: HWND; DC: HDC);
var
  R: TRect;
  P: TPoint;
  Info: TComboInfo;
  Color: TColor;
  Brush: HBRUSH;
  Focus: HWND;
begin
  R := Default(TRect);
  GetWindowRect(Window, R);
  P := Default(TPoint);
  GetCursorPos(P);
  Info := Default(TComboInfo);
  Info.cbSize := SizeOf(Info);
  GetComboBoxInfo(Window, Info);
  Focus := GetFocus;

  if not IsWindowEnabled(Window) then
    Color := clBorderDisabled
  else if ((Focus <> 0) and ((Focus = Window) or (Focus = Info.hwndItem)))
    or (WindowFromPoint(P) = Window) then
    Color := clBorderActive
  else
    Color := clBorder;

  OffsetRect(R, -R.Left, -R.Top);
  Brush := CreateSolidBrush(ColorToRGB(Color));
  FrameRect(DC, R, Brush);
  DeleteObject(Brush);
end;

procedure Unsubclass(Window: HWND); forward;

{$push}{$warn 5024 off} // parâmetros exigidos pelo Windows
function ComboProc(Window: HWND; Msg: UINT; wParam: WPARAM; lParam: LPARAM;
  uIdSubclass: UINT_PTR; dwRefData: DWORD_PTR): LRESULT; stdcall;
var
  DC: HDC;
begin
  Result := DefSubclassProc(Window, Msg, wParam, lParam);
  case Msg of
    WM_PAINT:
      begin
        DC := GetWindowDC(Window);
        DrawComboBorder(Window, DC);
        ReleaseDC(Window, DC);
      end;
    WM_PRINTCLIENT:
      DrawComboBorder(Window, HDC(wParam));
    WM_SETFOCUS, WM_KILLFOCUS, WM_MOUSELEAVE, WM_ENABLE:
      InvalidateRect(Window, nil, False);
    WM_COMMAND: // foco no campo de texto de um combobox editável
      if (HIWORD(wParam) = EN_SETFOCUS) or (HIWORD(wParam) = EN_KILLFOCUS) then
        InvalidateRect(Window, nil, False);
    WM_NCDESTROY:
      begin
        RemoveProp(Window, FixedProp);
        Unsubclass(Window);
      end;
  end;
end;
{$pop}

procedure Unsubclass(Window: HWND);
begin
  RemoveWindowSubclass(Window, @ComboProc, SubclassId);
end;

procedure FixList(Window: HWND);
begin
  // as que se desenham sozinhas (ex.: com caixas de marcar) já usam a cor certa
  if GetWindowLongPtr(Window, GWL_STYLE)
    and (LBS_OWNERDRAWFIXED or LBS_OWNERDRAWVARIABLE) <> 0 then
    Exit;
  // só a barra de rolagem continua com o tema do Windows
  SetWindowTheme(Window, 'DarkMode_Explorer', 'ScrollBar');
end;

procedure FixHDThemaControl(AControl: TControl);
var
  Window: HWND;
  Info: TComboInfo;
begin
  if not ((AControl is TCustomComboBox) or (AControl is TCustomListBox)) then
    Exit;
  if not TWinControl(AControl).HandleAllocated then
    Exit;
  Window := TWinControl(AControl).Handle;
  if GetProp(Window, FixedProp) <> 0 then
    Exit;
  SetProp(Window, FixedProp, 1);

  if AControl is TCustomListBox then
    FixList(Window)
  else
  begin
    Info := Default(TComboInfo);
    Info.cbSize := SizeOf(Info);
    if GetComboBoxInfo(Window, Info) and (Info.hwndList <> 0) then
      FixList(Info.hwndList);
    SetWindowSubclass(Window, @ComboProc, SubclassId, 0);
  end;
  InvalidateRect(Window, nil, True);
end;
{$ELSE}
procedure FixHDThemaControl(AControl: TControl);
begin
  // o MetaDarkStyle nativo só existe no Windows
end;
{$ENDIF}

end.
