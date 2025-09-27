unit LitCrypt;

interface

uses
  System.SysUtils, Windows;

type
  TByteArray = array of Byte;

  ISecureString = interface
    function Data: string;
    function Length: Integer;
  end;

function DecryptString(const EncryptedData: array of Byte): string;
function DecryptSecure(const EncryptedData: array of Byte): ISecureString;
function StringToBytes(const S: string): TByteArray;
function XorBytes(const Source, Key: array of Byte): TByteArray;
procedure SecureZeroMemory(P: Pointer; Size: NativeUInt);
function NewSecureString(const S: string): ISecureString;

implementation

type
  TSecureString = class(TInterfacedObject, ISecureString)
  strict private
    FData: string;
  public
    constructor Create(const Value: string);
    destructor Destroy; override;
    function Data: string;
    function Length: Integer;
  end;

var
  GlobalEncryptionKey: TByteArray;

procedure InitLitCrypt;
const
  ENCRYPTED_KEY_BYTES: array[0..15] of Byte = ($B9, $A0, $4A, $BE, $8D, $5D, $C9, $A1, $3A, $1E, $4C, $D2, $A0, $8F, $F8, $55);
  SALT_BYTES: array[0..15] of Byte = ($96, $F8, $26, $98, $D9, $20, $BF, $9E, $14, $57, $1C, $8E, $81, $C4, $BB, $18);
var
  I: Integer;
begin
  SetLength(GlobalEncryptionKey, Length(ENCRYPTED_KEY_BYTES));
  for I := 0 to High(ENCRYPTED_KEY_BYTES) do
    GlobalEncryptionKey[I] := ENCRYPTED_KEY_BYTES[I] xor SALT_BYTES[I];
end;

function StringToBytes(const S: string): TByteArray;
var
  I: Integer;
  AnsiStr: AnsiString;
begin
  AnsiStr := AnsiString(S);
  SetLength(Result, Length(AnsiStr));
  for I := 1 to Length(AnsiStr) do
    Result[I-1] := Ord(AnsiStr[I]);
end;

function XorBytes(const Source, Key: array of Byte): TByteArray;
var
  I: Integer;
begin
  SetLength(Result, Length(Source));
  
  if Length(Key) = 0 then
  begin
    for I := 0 to High(Source) do
      Result[I] := Source[I];
  end
  else
  begin
    for I := 0 to High(Source) do
      Result[I] := Source[I] xor Key[I mod Length(Key)];
  end;
end;

procedure SecureZeroMemory(P: Pointer; Size: NativeUInt);
var
  I: NativeUInt;
  BytePtr: PByte;
begin
  if (P = nil) or (Size = 0) then Exit;
  
  BytePtr := PByte(P);
  for I := 0 to Size - 1 do
  begin
    BytePtr^ := $00;
    Inc(BytePtr);
  end;
end;

constructor TSecureString.Create(const Value: string);
begin
  inherited Create;
  SetString(FData, PChar(Value), System.Length(Value));
end;

destructor TSecureString.Destroy;
var
  I: Integer;
begin
  if System.Length(FData) > 0 then
  begin
    try
      I := PInteger(PByte(FData) - 8)^;
      if (I > -1) and (I < 2) then
        ZeroMemory(Pointer(FData), System.Length(FData) * SizeOf(Char));
    except
      //
    end;
  end;
  inherited Destroy;
end;

function TSecureString.Data: string;
begin
  Result := FData;
end;

function TSecureString.Length: Integer;
begin
  Result := System.Length(FData);
end;

function NewSecureString(const S: string): ISecureString;
var
  I: Integer;
begin
  Result := TSecureString.Create(S);
  if System.Length(S) > 0 then
  begin
    try
      I := PInteger(PByte(S) - 8)^;
      if (I > -1) and (I < 2) then
        ZeroMemory(Pointer(S), System.Length(S) * SizeOf(Char));
    except
      //
    end;
  end;
end;

function DecryptSecure(const EncryptedData: array of Byte): ISecureString;
var
  DecryptedBytes: TByteArray;
  AnsiStr: AnsiString;
  I: Integer;
  PlainText: string;
begin
  try

    DecryptedBytes := XorBytes(EncryptedData, GlobalEncryptionKey);
    
    SetLength(AnsiStr, Length(DecryptedBytes));
    for I := 0 to High(DecryptedBytes) do
      AnsiStr[I+1] := AnsiChar(DecryptedBytes[I]);
      
    PlainText := string(AnsiStr);
    
    Result := NewSecureString(PlainText);
    
  finally

    if Length(DecryptedBytes) > 0 then
      SecureZeroMemory(@DecryptedBytes[0], Length(DecryptedBytes));
    SetLength(DecryptedBytes, 0);
    
    if Length(AnsiStr) > 0 then
      SecureZeroMemory(PAnsiChar(AnsiStr), Length(AnsiStr));
    AnsiStr := '';
    
    if Length(PlainText) > 0 then
    begin
      try
        ZeroMemory(Pointer(PlainText), System.Length(PlainText) * SizeOf(Char));
      except
        //
      end;
    end;
    PlainText := '';
  end;
end;

function DecryptString(const EncryptedData: array of Byte): string;
var
  SecureStr: ISecureString;
begin
  SecureStr := DecryptSecure(EncryptedData);
  Result := SecureStr.Data;
end;

initialization

  InitLitCrypt;

finalization

  if Length(GlobalEncryptionKey) > 0 then
    SecureZeroMemory(@GlobalEncryptionKey[0], Length(GlobalEncryptionKey));
  SetLength(GlobalEncryptionKey, 0);

end.
