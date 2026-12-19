
{ Имя манифеста содержит AppId: разные приложения ведут отдельные списки,
  а обновления одного приложения продолжают использовать прежний манифест. }
function FAExtractManifestPath(const ADirectory: String): String;
begin
  Result := AddBackslash(ADirectory) +
    '.faextract-manifest-' + '{#SetupSetting("AppId")}';
end;

function FAExtractManifestIsSafePath(const Value: String): Boolean;
var
  S: String;
  Segment: String;
  I: Integer;
  SegmentStart: Integer;
  IsSeparator: Boolean;
begin
  Result := False;

  S := PathNormalizeSlashes(Value);

  if S = '' then
    Exit;

  { Допускаются только относительные пути внутри каталога установки. }
  if PathIsRooted(S) or (Pos(':', S) > 0) then
    Exit;

  { Один путь занимает одну строку, поэтому управляющие символы запрещены. }
  if (Pos(#13, S) > 0) or (Pos(#10, S) > 0) then
    Exit;

  { Запрещаем сегменты '.' и '..', чтобы путь не выходил из каталога установки. }
  SegmentStart := 1;

  for I := 1 to Length(S) + 1 do
  begin
    IsSeparator := I > Length(S);

    if not IsSeparator then
      IsSeparator := S[I] = '\';

    if IsSeparator then
    begin
      Segment := Copy(S, SegmentStart, I - SegmentStart);

      if (Segment = '') or (Segment = '.') or (Segment = '..') then
        Exit;

      SegmentStart := I + 1;
    end;
  end;

  Result := True;
end;

{ Сохраняет список завершённых файлов FAExtract.
  При обновлении объединяет его с прежним списком этого же AppId, чтобы
  последующая деинсталляция учитывала файлы из предыдущих запусков. }
function FAExtractManifestSave(
  const AExtractor: FFAExtract;
  const ADirectory: String): Boolean;
var
  ManifestPath: String;
  RelativePath: String;
  ExistingFiles: TArrayOfString;
  ManifestFiles: TArrayOfString;
  List: TStringList;
  Count: Integer;
  I: Integer;
begin
  Result := False;

  if AExtractor = nil then
    Exit;

  ManifestPath := FAExtractManifestPath(ADirectory);

  List := TStringList.Create;
  try
    List.CaseSensitive := False;
    List.Sorted := True;
    List.Duplicates := dupIgnore;

    { Сохраняем прежние записи этого приложения при обновлении. }
    if FileExists(ManifestPath) then
    begin
      if not LoadStringsFromFile(ManifestPath, ExistingFiles) then
        Exit;

      for I := 0 to GetArrayLength(ExistingFiles) - 1 do
      begin
        RelativePath := PathNormalizeSlashes(ExistingFiles[I]);

        if FAExtractManifestIsSafePath(RelativePath) then
          List.Add(RelativePath);
      end;
    end;

    { Добавляем файлы, которые FAExtract полностью завершил в текущем запуске. }
    Count := AExtractor.GetCompletedFileCount;

    for I := 0 to Count - 1 do
    begin
      RelativePath := PathNormalizeSlashes(
        AExtractor.GetCompletedFile(I));

      if FAExtractManifestIsSafePath(RelativePath) then
        List.Add(RelativePath);
    end;

    { Пустой список записывать не требуется: удалять нечего. }
    if List.Count = 0 then
    begin
      Result := True;
      Exit;
    end;

    SetArrayLength(ManifestFiles, List.Count);

    for I := 0 to List.Count - 1 do
      ManifestFiles[I] := List[I];

    Result := SaveStringsToUTF8FileWithoutBOM(
      ManifestPath, ManifestFiles, False);
  finally
    List.Free;
  end;
end;

{ Удаляет файлы по манифесту текущего AppId. Файлы вне списка и каталоги,
  в которых осталось постороннее содержимое, сохраняются. }
procedure FAExtractManifestUninstall(const ADirectory: String);
var
  ManifestPath: String;
  AppDir: String;
  AppDirPrefix: String;
  RelativePath: String;
  FullPath: String;
  ParentDir: String;
  ManifestFiles: TArrayOfString;
  I: Integer;
begin
  ManifestPath := FAExtractManifestPath(ADirectory);
  AppDir := ExpandFileName(ADirectory);
  AppDirPrefix := AddBackslash(AppDir);

  { Без читаемого манифеста не выполняем очистку по предположительным путям. }
  if not LoadStringsFromFile(ManifestPath, ManifestFiles) then
    Exit;

  for I := 0 to GetArrayLength(ManifestFiles) - 1 do
  begin
    RelativePath := PathNormalizeSlashes(ManifestFiles[I]);

    if not FAExtractManifestIsSafePath(RelativePath) then
      Continue;

    FullPath := ExpandFileName(PathCombine(AppDir, RelativePath));

    { Повторно проверяем полный путь: он должен оставаться внутри каталога установки. }
    if not PathStartsWith(FullPath, AppDirPrefix, True) then
      Continue;

    { Удаляется текущая версия файла. Если распаковка заменила прежний файл,
      он тоже будет удалён: резервное копирование исходников не выполняется. }
    if FileExists(FullPath) then
      DeleteFile(FullPath);

    { Удаляем только пустые каталоги; каталоги с другими файлами сохраняются. }
    ParentDir := ExtractFileDir(FullPath);

    while (ParentDir <> '') and not PathSame(ParentDir, AppDir) do
    begin
      if not RemoveDir(ParentDir) then
        Break;

      ParentDir := ExtractFileDir(ParentDir);
    end;
  end;

  { После обработки списка удаляем сам манифест этого AppId. }
  DeleteFile(ManifestPath);
end;
