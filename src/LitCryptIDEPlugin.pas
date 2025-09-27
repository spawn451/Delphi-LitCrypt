unit LitCryptIDEPlugin;

interface

uses
  System.SysUtils,
  System.Classes,
  System.Generics.Collections,
  Vcl.Menus,
  Vcl.ActnList,
  Vcl.Dialogs,
  Vcl.Forms,
  ToolsAPI,
  LitCryptCore;

const
  scEncryptString = scCtrl or scShift or Ord('E');
  scDecryptString = scCtrl or scShift or Ord('D');

type
  TLitCryptKeyboardBinding = class(TNotifierObject, IOTAKeyboardBinding)
  private
    procedure HandleEncryptDecrypt(const Context: IOTAKeyContext;
      KeyCode: TShortcut; var BindingResult: TKeyBindingResult);
  public
    procedure BindKeyboard(const BindingServices: IOTAKeyBindingServices);
    function GetBindingType: TBindingType;
    function GetDisplayName: string;
    function GetName: string;
  end;

  TLitCryptIDEPlugin = class(TNotifierObject, IOTAWizard, IOTAMenuWizard)
  private
    FKeyBindingIndex: Integer;
    procedure EncryptSelectedText(Sender: TObject);
    procedure DecryptSelectedText(Sender: TObject);
    function GetSelectedText: string;
    procedure ReplaceSelectedText(const NewText: string);
    function IsValidStringSelection(const Text: string): Boolean;
    function ExtractStringContent(const Text: string): string;
    function WrapAsQuotedString(const Text: string): string;
  public
    // IOTAWizard
    function GetIDString: string;
    function GetName: string;
    function GetState: TWizardState;
    procedure Execute;
    
    // IOTAMenuWizard
    function GetMenuText: string;
    
    constructor Create;
    destructor Destroy; override;
  end;

  TMenuHandler = class
  strict private
    Item: TMenuItem;
    Action: TProc;
    procedure OnExecute(Sender: TObject);
    constructor Create(aCaption: String; aAction: TProc; aShortcut: String);
  class var
    MenuHandlers: TObjectList<TMenuHandler>;
    FActionList: TActionList;
  public
    destructor Destroy; override;
    class constructor Create;
    class destructor Destroy;
    class procedure AddMenuItem(NTAServices: INTAServices; aCaption: String; aAction: TProc; aShortcut: String = '');
  end;

procedure Register;

implementation

uses
  System.StrUtils;

var
  LitCryptPlugin: TLitCryptIDEPlugin;
  LitCryptPluginIndex: Integer = -1;

// Wrapper procedures for TProc compatibility
procedure DoEncryptSelectedText;
begin
  if Assigned(LitCryptPlugin) then
    LitCryptPlugin.EncryptSelectedText(nil);
end;

procedure DoDecryptSelectedText;
begin
  if Assigned(LitCryptPlugin) then
    LitCryptPlugin.DecryptSelectedText(nil);
end;

procedure Register;
var
  NTAServices: INTAServices;
begin
  LitCryptPlugin := TLitCryptIDEPlugin.Create;
  LitCryptPluginIndex := (BorlandIDEServices as IOTAWizardServices).AddWizard(LitCryptPlugin);
  
  if not Supports(BorlandIDEServices, INTAServices, NTAServices) then
    exit;

  TThread.CreateAnonymousThread(
    procedure
    begin
      while not Application.Terminated do begin
        if NTAServices.MainMenu.Items.Count = 0 then begin
          Sleep(1000);
          continue;
        end;
        TThread.Queue(nil,
          procedure
          begin
            TMenuHandler.AddMenuItem(NTAServices, '-', nil);
            TMenuHandler.AddMenuItem(NTAServices, 'Decrypt Selected String ', DoDecryptSelectedText, 'Ctrl+Shift+D');
            TMenuHandler.AddMenuItem(NTAServices, 'Encrypt Selected String ', DoEncryptSelectedText, 'Ctrl+Shift+E');
          end);
        break;
      end;
    end).Start;
end;

{ TMenuHandler }

class constructor TMenuHandler.Create;
begin
  MenuHandlers := TObjectList<TMenuHandler>.Create;
  FActionList := TActionList.Create(nil);
end;

class destructor TMenuHandler.Destroy;
begin
  MenuHandlers.Free;
  FActionList.Free;
end;

constructor TMenuHandler.Create(aCaption: String; aAction: TProc; aShortcut: String);
var
  MyAction: TAction;
begin
  inherited Create;
  Action := aAction;
  MyAction := TAction.Create(FActionList);
  MyAction.Caption := aCaption;
  MyAction.OnExecute := OnExecute;
  MyAction.ActionList := FActionList;
  MyAction.Enabled := True;
  MyAction.Visible := True;

  Item := TMenuItem.Create(nil);
  Item.Action := MyAction;
  Item.Caption := aCaption;
  
  // Display shortcut in menu caption for reference
  if aShortcut <> '' then
    Item.Caption := aCaption + #9 + aShortcut;
end;

destructor TMenuHandler.Destroy;
begin
  FreeAndNil(Item);
  inherited;
end;

procedure TMenuHandler.OnExecute(Sender: TObject);
begin
  if assigned(action) then
    Action;
end;

class procedure TMenuHandler.AddMenuItem(NTAServices: INTAServices; aCaption: String; aAction: TProc; aShortcut: String = '');
begin
  var handler := TMenuHandler.Create(aCaption, aAction, aShortcut);
  MenuHandlers.Add(handler);
  
  // Adding menu items to the top of the Tools menu because all 
  // the menu items under "Configure Tools..." get deleted whenever you
  // open its dialog.
  NTAServices.AddActionMenu('ToolsMenu', nil, handler.Item, False, True);
end;

{ TLitCryptIDEPlugin }

constructor TLitCryptIDEPlugin.Create;
var
  KeyboardServices: IOTAKeyboardServices;
begin
  inherited Create;
  FKeyBindingIndex := -1;
  
  // Register keyboard shortcuts
  if Assigned(BorlandIDEServices) and 
     BorlandIDEServices.GetService(IOTAKeyboardServices, KeyboardServices) then
  begin
    FKeyBindingIndex := KeyboardServices.AddKeyboardBinding(TLitCryptKeyboardBinding.Create);
  end;
end;

destructor TLitCryptIDEPlugin.Destroy;
var
  KeyboardServices: IOTAKeyboardServices;
begin
  // Unregister keyboard shortcuts
  if (FKeyBindingIndex > -1) and Assigned(BorlandIDEServices) and
     BorlandIDEServices.GetService(IOTAKeyboardServices, KeyboardServices) then
  begin
    KeyboardServices.RemoveKeyboardBinding(FKeyBindingIndex);
  end;
  
  inherited Destroy;
end;

procedure TLitCryptIDEPlugin.Execute;
begin
  // This is called when the wizard is executed (not used for menu wizards)
end;

function TLitCryptIDEPlugin.GetIDString: string;
begin
  Result := 'DelphiLitCrypt.IDEPlugin';
end;

function TLitCryptIDEPlugin.GetMenuText: string;
begin
  Result := 'LitCrypt Encrypt/Decrypt';
end;

function TLitCryptIDEPlugin.GetName: string;
begin
  Result := 'Delphi LitCrypt IDE Plugin';
end;

function TLitCryptIDEPlugin.GetState: TWizardState;
begin
  Result := [wsEnabled];
end;

function TLitCryptIDEPlugin.GetSelectedText: string;
var
  EditView: IOTAEditView;
  EditBlock: IOTAEditBlock;
begin
  Result := '';
  
  if Assigned(BorlandIDEServices) then
  begin
    EditView := (BorlandIDEServices as IOTAEditorServices).TopView;
    if Assigned(EditView) then
    begin
      EditBlock := EditView.Block;
      if Assigned(EditBlock) then
        Result := EditBlock.Text;
    end;
  end;
end;

procedure TLitCryptIDEPlugin.ReplaceSelectedText(const NewText: string);
var
  EditView: IOTAEditView;
  EditBuffer: IOTAEditBuffer;
  Writer: IOTAEditWriter;
  SelectedText: string;
  FullText: string;
  ModifiedText: string;
  Reader: IOTAEditReader;
  Buffer: array[0..8191] of AnsiChar;
  BytesRead: Integer;
begin
  if not Assigned(BorlandIDEServices) then Exit;
  
  EditView := (BorlandIDEServices as IOTAEditorServices).TopView;
  if not Assigned(EditView) then Exit;
  
  EditBuffer := EditView.Buffer;
  if not Assigned(EditBuffer) then Exit;
  
  // Check if there's a selection
  if EditView.Block.Size > 0 then
  begin
    // Get the selected text
    SelectedText := EditView.Block.Text;
    
    // Read the full source text using CreateReader
    Reader := EditBuffer.CreateReader;
    try
      FullText := '';
      BytesRead := Reader.GetText(0, Buffer, 8192);
      while BytesRead > 0 do
      begin
        FullText := FullText + Copy(string(Buffer), 1, BytesRead);
        BytesRead := Reader.GetText(Length(FullText), Buffer, 8192);
      end;
    finally
      Reader := nil;
    end;
    
    // Replace the selected text with new text
    ModifiedText := StringReplace(FullText, SelectedText, NewText, [rfReplaceAll]);
    
    Writer := EditBuffer.CreateUndoableWriter;
    try
      // Clear the buffer and write the modified text
      Writer.DeleteTo(MaxInt);
      Writer.Insert(PAnsiChar(AnsiString(ModifiedText)));
    finally
      Writer := nil;
    end;
  end;
end;

function TLitCryptIDEPlugin.IsValidStringSelection(const Text: string): Boolean;
var
  TrimmedText: string;
begin
  TrimmedText := Trim(Text);
  Result := (Length(TrimmedText) >= 2) and 
            (TrimmedText[1] = '''') and 
            (TrimmedText[Length(TrimmedText)] = '''');
end;

function TLitCryptIDEPlugin.ExtractStringContent(const Text: string): string;
var
  TrimmedText: string;
begin
  TrimmedText := Trim(Text);
  if IsValidStringSelection(TrimmedText) then
    Result := Copy(TrimmedText, 2, Length(TrimmedText) - 2)
  else
    Result := '';
end;

function TLitCryptIDEPlugin.WrapAsQuotedString(const Text: string): string;
begin
  Result := '''' + Text + '''';
end;

procedure TLitCryptIDEPlugin.EncryptSelectedText(Sender: TObject);
var
  SelectedText: string;
  StringContent: string;
  EncryptedBytes: TByteArray;
  EncryptedCode: string;
  LitCrypt: TLitCryptCore;
begin
  SelectedText := GetSelectedText;
  
  if SelectedText = '' then
  begin
    ShowMessage('Please select a string literal (including quotes) to encrypt.');
    Exit;
  end;
  
  if not IsValidStringSelection(SelectedText) then
  begin
    ShowMessage('Please select a valid string literal with quotes, e.g., ''Hello World''');
    Exit;
  end;
  
  StringContent := ExtractStringContent(SelectedText);
  if StringContent = '' then
  begin
    ShowMessage('Selected string appears to be empty.');
    Exit;
  end;
  
  try
    LitCrypt := TLitCryptCore.Create;
    try
      EncryptedBytes := LitCrypt.EncryptString(StringContent);
      EncryptedCode := 'DecryptString(' + LitCrypt.ByteArrayToDelphiCode(EncryptedBytes) + ')';
      ReplaceSelectedText(EncryptedCode);
    finally
      LitCrypt.Free;
    end;
  except
    on E: Exception do
      ShowMessage('Error encrypting string: ' + E.Message);
  end;
end;

procedure TLitCryptIDEPlugin.DecryptSelectedText(Sender: TObject);
var
  SelectedText: string;
  DecryptedText: string;
  LitCrypt: TLitCryptCore;
begin
  SelectedText := Trim(GetSelectedText);
  
  if SelectedText = '' then
  begin
    ShowMessage('Please select a DecryptString(...) call to decrypt.');
    Exit;
  end;
  
  if not StartsText('DecryptString(', SelectedText) then
  begin
    ShowMessage('Please select a valid DecryptString(...) call.');
    Exit;
  end;
  
  try
    LitCrypt := TLitCryptCore.Create;
    try
      DecryptedText := LitCrypt.DecryptFromDelphiCode(SelectedText);
      ReplaceSelectedText(WrapAsQuotedString(DecryptedText));
    finally
      LitCrypt.Free;
    end;
  except
    on E: Exception do
      ShowMessage('Error decrypting string: ' + E.Message);
  end;
end;

{ TLitCryptKeyboardBinding }

procedure TLitCryptKeyboardBinding.BindKeyboard(const BindingServices: IOTAKeyBindingServices);
begin
  BindingServices.AddKeyBinding([scEncryptString], HandleEncryptDecrypt, nil);
  BindingServices.AddKeyBinding([scDecryptString], HandleEncryptDecrypt, nil);
end;

function TLitCryptKeyboardBinding.GetBindingType: TBindingType;
begin
  Result := btPartial;
end;

function TLitCryptKeyboardBinding.GetDisplayName: string;
begin
  Result := 'LitCrypt Keyboard Binding';
end;

function TLitCryptKeyboardBinding.GetName: string;
begin
  Result := 'LitCryptKeyboardBinding';
end;

procedure TLitCryptKeyboardBinding.HandleEncryptDecrypt(const Context: IOTAKeyContext;
  KeyCode: TShortcut; var BindingResult: TKeyBindingResult);
begin
  BindingResult := krHandled;
  
  if not Assigned(LitCryptPlugin) then
    Exit;
    
  if KeyCode = scEncryptString then
    LitCryptPlugin.EncryptSelectedText(nil)
  else if KeyCode = scDecryptString then
    LitCryptPlugin.DecryptSelectedText(nil);
end;

initialization

finalization
  if (LitCryptPluginIndex >= 0) and Assigned(BorlandIDEServices) then
  begin
    (BorlandIDEServices as IOTAWizardServices).RemoveWizard(LitCryptPluginIndex);
    LitCryptPlugin := nil;
    LitCryptPluginIndex := -1;
  end;

end. 