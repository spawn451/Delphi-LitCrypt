program Demo;

{$APPTYPE CONSOLE}

uses
  System.SysUtils,
  LitCrypt;

procedure TestNormalString;
var
  Password: string;
begin
  WriteLn('=== NORMAL STRING (will stay in memory) ===');

  // String is "Harry Potter"
  Password := DecryptString([$67, $39, $1E, $54, $2D, $5D, $26, $50, $5A, $3D, $35, $2E]);
  WriteLn(Password);

  WriteLn('Check memory now - you should find the decrypted string.');
  WriteLn('Press Enter to continue...');
  ReadLn;
end;

procedure TestSecureString;
var
  Password: ISecureString;
begin
  WriteLn('=== SECURE STRING (should clear from memory) ===');

  // String is "Yoda"
  Password := DecryptSecure([$76, $37, $08, $47]);
  WriteLn(Password.Data);

  WriteLn('Check memory now - you should not find the decrypted string.');
  WriteLn('Press Enter to continue...');
  ReadLn;
end;

begin
  WriteLn('=== LitCrypt Memory Test ===');
  WriteLn;

  TestNormalString;
  TestSecureString;

  WriteLn('=== Test Complete ===');
  WriteLn('Compare memory contents after each test.');
  WriteLn('Press Enter to exit...');
  ReadLn;
end.























