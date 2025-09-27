program KeyGenerator;

{$APPTYPE CONSOLE}

uses
  System.SysUtils;

var
  ActualKey: string;
  EncryptedKeyBytes, SaltBytes: array[0..15] of Byte;
  I: Integer;
  EncryptedStr, SaltStr: string;
  EncryptedArrayStr, SaltArrayStr: string;
  ArraySize: Integer;

begin
  Randomize;

  WriteLn('=== LitCrypt Simple Key Generator ===');
  WriteLn;

  // Generate random actual key (16 characters)
  SetLength(ActualKey, 16);
  for I := 1 to 16 do
    ActualKey[I] := Chr(32 + Random(95)); // Printable ASCII

  // Generate random salt (16 bytes)
  for I := 0 to 15 do
    SaltBytes[I] := Random(256);

  // Encrypt the key with salt
  for I := 0 to 15 do
    EncryptedKeyBytes[I] := Ord(ActualKey[I+1]) xor SaltBytes[I];

  // Calculate array size automatically
  ArraySize := High(EncryptedKeyBytes);

  // Format for display (comma-separated decimal)
  EncryptedStr := '';
  SaltStr := '';
  // Format for Pascal array declaration (hexadecimal with $)
  EncryptedArrayStr := '';
  SaltArrayStr := '';

  for I := 0 to ArraySize do
  begin
    if I > 0 then
    begin
      EncryptedStr := EncryptedStr + ',';
      SaltStr := SaltStr + ',';
      EncryptedArrayStr := EncryptedArrayStr + ', ';
      SaltArrayStr := SaltArrayStr + ', ';
    end;
    // Decimal format for original output
    EncryptedStr := EncryptedStr + IntToStr(EncryptedKeyBytes[I]);
    SaltStr := SaltStr + IntToStr(SaltBytes[I]);
    // Hexadecimal format with $ prefix for Pascal arrays
    EncryptedArrayStr := EncryptedArrayStr + '$' + IntToHex(EncryptedKeyBytes[I], 2);
    SaltArrayStr := SaltArrayStr + '$' + IntToHex(SaltBytes[I], 2);
  end;

  // Display results
  WriteLn('Generated Values:');
  WriteLn('================');
  WriteLn;
  WriteLn('ENCRYPTED_KEY_BYTES=' + EncryptedStr);
  WriteLn('SALT_BYTES=' + SaltStr);
  WriteLn;
  WriteLn('ENCRYPTED_KEY_BYTES: array[0..' + IntToStr(ArraySize) + '] of Byte = (' + EncryptedArrayStr + ');');
  WriteLn('SALT_BYTES: array[0..' + IntToStr(ArraySize) + '] of Byte = (' + SaltArrayStr + ');');
  WriteLn;
  WriteLn('Actual Key: "' + ActualKey + '"');
  WriteLn;
  WriteLn('Press Enter to exit...');
  ReadLn;
end.
