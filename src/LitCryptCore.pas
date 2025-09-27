unit LitCryptCore;

interface

uses
  System.SysUtils,
  System.StrUtils,
  System.RegularExpressions;

type
  TByteArray = array of Byte;

  TLitCryptCore = class
  private
    FEncryptionKey: string;
    function GetEncryptionKey: string;
    function StringToBytes(const S: string): TByteArray;
    function XorBytes(const Source, Key: array of Byte): TByteArray;
    function ParseByteArrayFromDelphiCode(const DelphiCode: string): TByteArray;
    function GenerateRandomEncryptedKey: string;
  public
    constructor Create;
    function EncryptString(const PlainText: string): TByteArray;
    function DecryptBytes(const EncryptedData: TByteArray): string;
    function ByteArrayToDelphiCode(const Bytes: TByteArray): string;
    function DecryptFromDelphiCode(const DelphiCode: string): string;
    property EncryptionKey: string read FEncryptionKey write FEncryptionKey;
  end;

implementation

{ TLitCryptCore }

constructor TLitCryptCore.Create;
begin
  inherited Create;
  FEncryptionKey := GetEncryptionKey;
end;

function TLitCryptCore.GetEncryptionKey: string;
const
  // Encrypted key bytes as runtime
  ENCRYPTED_KEY_BYTES: array[0..15] of Byte = ($B9, $A0, $4A, $BE, $8D, $5D, $C9, $A1, $3A, $1E, $4C, $D2, $A0, $8F, $F8, $55);
  
  // Salt bytes as runtime
  SALT_BYTES: array[0..15] of Byte = ($96, $F8, $26, $98, $D9, $20, $BF, $9E, $14, $57, $1C, $8E, $81, $C4, $BB, $18);
var
  DecryptedKey: TByteArray;
  I: Integer;
  AnsiStr: AnsiString;
begin
  // Decrypt the key: EncryptedKey XOR Salt = ActualKey
  SetLength(DecryptedKey, Length(ENCRYPTED_KEY_BYTES));
  for I := 0 to High(ENCRYPTED_KEY_BYTES) do
    DecryptedKey[I] := ENCRYPTED_KEY_BYTES[I] xor SALT_BYTES[I];
  
  // Convert to string
  SetLength(AnsiStr, Length(DecryptedKey));
  for I := 0 to High(DecryptedKey) do
    AnsiStr[I+1] := AnsiChar(DecryptedKey[I]);
    
  Result := string(AnsiStr);

end;

function TLitCryptCore.StringToBytes(const S: string): TByteArray;
var
  I: Integer;
  AnsiStr: AnsiString;
begin
  AnsiStr := AnsiString(S);
  SetLength(Result, Length(AnsiStr));
  for I := 1 to Length(AnsiStr) do
    Result[I-1] := Ord(AnsiStr[I]);
end;

function TLitCryptCore.XorBytes(const Source, Key: array of Byte): TByteArray;
var
  I: Integer;
begin
  SetLength(Result, Length(Source));
  
  if Length(Key) = 0 then
  begin
    // If no key, return source as-is
    for I := 0 to High(Source) do
      Result[I] := Source[I];
  end
  else if Length(Key) = 1 then
  begin
    // Single byte key
    for I := 0 to High(Source) do
      Result[I] := Source[I] xor Key[0];
  end
  else
  begin
    // Multi-byte key (repeating)
    for I := 0 to High(Source) do
      Result[I] := Source[I] xor Key[I mod Length(Key)];
  end;
end;

function TLitCryptCore.EncryptString(const PlainText: string): TByteArray;
var
  PlainBytes: TByteArray;
  KeyBytes: TByteArray;
begin
  // Convert plaintext to bytes
  PlainBytes := StringToBytes(PlainText);
  
  // Get the decrypted key (same as runtime)
  KeyBytes := StringToBytes(FEncryptionKey);

  // Encrypt the plaintext with the key
  Result := XorBytes(PlainBytes, KeyBytes);
end;

function TLitCryptCore.DecryptBytes(const EncryptedData: TByteArray): string;
var
  KeyBytes, DecryptedBytes: TByteArray;
  AnsiStr: AnsiString;
  I: Integer;
begin
  // Get the decrypted key (same as runtime)
  KeyBytes := StringToBytes(FEncryptionKey);
  
  // Decrypt using the key
  DecryptedBytes := XorBytes(EncryptedData, KeyBytes);
  
  // Convert back to string
  SetLength(AnsiStr, Length(DecryptedBytes));
  for I := 0 to High(DecryptedBytes) do
    AnsiStr[I+1] := AnsiChar(DecryptedBytes[I]);
    
  Result := string(AnsiStr);
end;

function TLitCryptCore.ByteArrayToDelphiCode(const Bytes: TByteArray): string;
var
  I: Integer;
begin
  Result := '[';
  for I := 0 to High(Bytes) do
  begin
    if I > 0 then
      Result := Result + ', ';
    Result := Result + '$' + IntToHex(Bytes[I], 2);
  end;
  Result := Result + ']';
end;

function TLitCryptCore.ParseByteArrayFromDelphiCode(const DelphiCode: string): TByteArray;
var
  Regex: TRegEx;
  Matches: TMatchCollection;
  ByteStr: string;
  ByteValue: Integer;
  I: Integer;
begin
  SetLength(Result, 0);
  
  // Extract the byte array part from DecryptString([...])
  Regex := TRegEx.Create('\[([^\]]+)\]');
  Matches := Regex.Matches(DelphiCode);
  
  if Matches.Count = 0 then
    raise Exception.Create('Invalid DecryptString format - no byte array found');
    
  // Parse individual hex bytes
  Regex := TRegEx.Create('\$([0-9A-Fa-f]{2})');
  Matches := Regex.Matches(Matches[0].Groups[1].Value);
  
  SetLength(Result, Matches.Count);
  for I := 0 to Matches.Count - 1 do
  begin
    ByteStr := Matches[I].Groups[1].Value;
    if not TryStrToInt('$' + ByteStr, ByteValue) then
      raise Exception.CreateFmt('Invalid hex byte value: %s', [ByteStr]);
    Result[I] := ByteValue;
  end;
end;

function TLitCryptCore.DecryptFromDelphiCode(const DelphiCode: string): string;
var
  EncryptedBytes: TByteArray;
begin
  EncryptedBytes := ParseByteArrayFromDelphiCode(DelphiCode);
  Result := DecryptBytes(EncryptedBytes);
end;

function TLitCryptCore.GenerateRandomEncryptedKey: string;
const
  SALT_BYTES: array[0..15] of Byte = (
    $6C, $33, $33, $74, $73, $61, $6C, $74,
    $6B, $65, $79, $73, $61, $6C, $74, $21
  );
var
  RandomKey: array[0..15] of Byte;
  EncryptedKey: array[0..15] of Byte;
  I: Integer;
  Result_: string;
begin
  // Generate random key bytes
  Randomize;
  for I := 0 to High(RandomKey) do
    RandomKey[I] := Random(256);
  
  // Encrypt the random key with salt: RandomKey XOR Salt = EncryptedKey
  for I := 0 to High(RandomKey) do
    EncryptedKey[I] := RandomKey[I] xor SALT_BYTES[I];
  
  // Convert to Delphi constant format
  Result_ := 'ENCRYPTED_KEY_BYTES: array[0..15] of Byte = (' + sLineBreak;
  Result_ := Result_ + '    ';
  for I := 0 to High(EncryptedKey) do
  begin
    Result_ := Result_ + '$' + IntToHex(EncryptedKey[I], 2);
    if I < High(EncryptedKey) then
      Result_ := Result_ + ', ';
    if (I + 1) mod 8 = 0 then
      Result_ := Result_ + sLineBreak + '    ';
  end;
  Result_ := Result_ + sLineBreak + '  );';
  
  Result := Result_;
end;

end. 