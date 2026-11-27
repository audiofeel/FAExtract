; =============================================================================
; FAExtract.Demo.iss
; Stock Inno Setup UI test for FAExtract.dll.
; Uses only standard Inno Setup wizard controls; no timer-based progress polling.
; Requires Inno Setup 7.x, 64-bit Setup.
; =============================================================================

#define FAExtractDllPath "..\Win64\Release\FAExtract.dll"
#define FreeArcFilesDir "Files\FreeArc"
#define Archive1 "data1.arc"
#define Archive2 "data2.arc"
#define Archive3 "data3.arc"
#define UseSrep true

[Setup]
AppId={{6AA2D0E2-8A56-4695-A4A1-C66D19705FE9}
AppName=FAExtract Stock Inno Setup Demo
AppVersion=1.0.0
CreateAppDir=no
Uninstallable=no
DisableDirPage=yes
DisableProgramGroupPage=yes
DisableReadyPage=yes
SetupArchitecture=x64
PrivilegesRequired=lowest
Compression=zip
WizardStyle=modern
OutputBaseFilename=FAExtract_StockInno_Demo

[Languages]
Name: "russian"; MessagesFile: "compiler:Languages\Russian.isl"

[Files]
; The DLL is loaded by the "files:" import and extracted to {tmp}.
Source: "{#FAExtractDllPath}"; DestName: "FAExtract.dll"; Flags: dontcopy

; FAExtract loads unarc.dll from the directory containing FAExtract.dll.
; arc.ini and external codec executables must be beside unarc.dll.
Source: "{#FreeArcFilesDir}\unarc.dll"; Flags: dontcopy
Source: "{#FreeArcFilesDir}\arc.ini"; Flags: dontcopy
#if UseSrep
Source: "{#FreeArcFilesDir}\srep64.exe"; Flags: dontcopy
#endif

[Code]
#include "FAExtract.Handle.iss"

var
  PasswordPage: TInputQueryWizardPage;
  ProgressPage: TOutputProgressWizardPage;
  Extractor: FFAExtract;

  ArchiveProgressLabel: TNewStaticText;
  ArchiveProgressBar: TNewProgressBar;
  OverallProgressLabel: TNewStaticText;
  SummaryLabel: TNewStaticText;
  SpeedLabel: TNewStaticText;
  ArchiveInfoLabel: TNewStaticText;
  PauseButton: TNewButton;
  StopButton: TNewButton;

  ExtractRunning: Boolean;
  CancelRequested: Boolean;

function TwoDigits(Value: Int64): String;
begin
  if Value < 10 then
    Result := '0' + IntToStr(Value)
  else
    Result := IntToStr(Value);
end;

function FormatDuration(Seconds: Int64): String;
var
  Hours: Int64;
  Minutes: Int64;
  Remaining: Int64;
begin
  if Seconds < 0 then
    Result := '—'
  else
  begin
    Hours := Seconds div 3600;
    Minutes := (Seconds mod 3600) div 60;
    Remaining := Seconds mod 60;

    if Hours > 0 then
      Result := IntToStr(Hours) + ':' + TwoDigits(Minutes) + ':' + TwoDigits(Remaining)
    else
      Result := TwoDigits(Minutes) + ':' + TwoDigits(Remaining);
  end;
end;

function FormatFixed2(Value: Extended): String;
var
  Scaled: Int64;
  Fraction: Int64;
begin
  if Value < 0 then
    Value := 0;

  Scaled := Round(Value * 100);
  Fraction := Scaled mod 100;
  Result := IntToStr(Scaled div 100) + '.';
  if Fraction < 10 then
    Result := Result + '0';
  Result := Result + IntToStr(Fraction);
end;

procedure UpdateProgressButtons;
var
  CurrentState: Integer;
begin
  if Extractor = nil then
  begin
    PauseButton.Enabled := False;
    StopButton.Enabled := False;
    Exit;
  end;

  CurrentState := Extractor.GetState;
  PauseButton.Enabled := ExtractRunning and not CancelRequested and
    (CurrentState in [FAEXTRACT_STATE_EXTRACTING, FAEXTRACT_STATE_PAUSED]);
  StopButton.Enabled := ExtractRunning and not CancelRequested;

  if CurrentState = FAEXTRACT_STATE_PAUSED then
    PauseButton.Caption := 'Продолжить'
  else
    PauseButton.Caption := 'Пауза';
end;

procedure ExtractProgressCallback;
var
  P: TFAExtractProgress;
  ArchiveName: String;
  FileName: String;
  ArchiveInfo: TFAExtractArchiveInfo;
  InfoCode: Integer;
begin
  if Extractor = nil then
    Exit;

  if Extractor.GetProgress(P) <> FAEXTRACT_OK then
    Exit;

  ArchiveName := Extractor.GetCurrentArchive;
  FileName := Extractor.GetCurrentFile;

  if P.State = FAEXTRACT_STATE_PAUSED then
    ProgressPage.Msg1Label.Caption := 'Распаковка приостановлена.'
  else
    case P.Stage of
      FAEXTRACT_STAGE_PREPARING:
        ProgressPage.Msg1Label.Caption := 'Предварительный анализ архивов...';
      FAEXTRACT_STAGE_EXTRACTING:
        ProgressPage.Msg1Label.Caption := 'Распаковка выполняется...';
      FAEXTRACT_STAGE_FINISHED:
        ProgressPage.Msg1Label.Caption := 'Распаковка завершена.';
    end;

  if ArchiveName = '' then
    ProgressPage.Msg2Label.Caption := 'Текущий архив: —'
  else
    ProgressPage.Msg2Label.Caption := 'Архив ' + IntToStr(P.ArchiveIndex) +
      ' / ' + IntToStr(P.ArchiveCount) + ': ' + ExtractFileName(ArchiveName);

  if FileName <> '' then
    ProgressPage.Msg2Label.Caption := ProgressPage.Msg2Label.Caption +
      #13#10 + 'Файл: ' + FileName;

  ProgressPage.SetProgress(Round(P.OverallPercent), 100);
  OverallProgressLabel.Caption := 'Общий прогресс: ' +
    IntToStr(Round(P.OverallPercent)) + '%  (' +
    IntToStr(P.ProcessedBytes) + ' / ' + IntToStr(P.TotalBytes) + ' байт)';

  ArchiveProgressLabel.Caption := 'Текущий архив: ' +
    IntToStr(Round(P.ArchivePercent)) + '%  (' +
    IntToStr(P.ArchiveWritten) + ' / ' + IntToStr(P.ArchiveBytes) + ' байт)';
  ArchiveProgressBar.Position := Round(P.ArchivePercent);

  SummaryLabel.Caption := 'Файлов: ' + IntToStr(P.ProcessedFiles) +
    ' / ' + IntToStr(P.TotalFiles) + '    В архиве: ' +
    IntToStr(P.ArchiveProcessedFiles) + ' / ' + IntToStr(P.ArchiveFileCount);

  if P.Stage = FAEXTRACT_STAGE_PREPARING then
    SpeedLabel.Caption := 'Скорость: —    Средняя: —    Осталось: —'
  else
    SpeedLabel.Caption := 'Текущая: ' +
      FormatFixed2(P.CurrentSpeedBytesPerSec / 1048576.0) + ' МБ/с    ' +
      'Средняя: ' +
      FormatFixed2(P.AverageSpeedBytesPerSec / 1048576.0) + ' МБ/с    ' +
      'Осталось: ' + FormatDuration(P.RemainingSeconds);

  InfoCode := FAEXTRACT_ERR_INVALID_STATE;
  if P.ArchiveIndex > 0 then
    InfoCode := Extractor.GetArchiveInfo(P.ArchiveIndex - 1, ArchiveInfo);

  if InfoCode = FAEXTRACT_OK then
    ArchiveInfoLabel.Caption := 'Сведения: ' + IntToStr(ArchiveInfo.FileCount) +
      ' файлов; исходный размер: ' + IntToStr(ArchiveInfo.OriginalSize) +
      ' Б; сжатый размер: ' + IntToStr(ArchiveInfo.CompressedSize) + ' Б'
  else
    ArchiveInfoLabel.Caption := 'Сведения об архиве: предварительный анализ ещё не завершён.';

  UpdateProgressButtons;
end;

procedure PauseButtonClick(Sender: TObject);
var
  CurrentState: Integer;
begin
  if (Extractor = nil) or not ExtractRunning or CancelRequested then
    Exit;

  CurrentState := Extractor.GetState;
  if CurrentState = FAEXTRACT_STATE_EXTRACTING then
    Extractor.Pause
  else if CurrentState = FAEXTRACT_STATE_PAUSED then
    Extractor.Resume;

  UpdateProgressButtons;
end;

procedure RequestExtractionCancel;
begin
  if (Extractor = nil) or not ExtractRunning or CancelRequested then
    Exit;

  CancelRequested := True;
  Extractor.Cancel;
  ProgressPage.Msg1Label.Caption := 'Остановка распаковки...';
  UpdateProgressButtons;
end;

procedure StopButtonClick(Sender: TObject);
begin
  RequestExtractionCancel;
end;

procedure CancelButtonClick(CurPageID: Integer; var Cancel, Confirm: Boolean);
begin
  if ExtractRunning then
  begin
    Cancel := False;
    Confirm := False;
    RequestExtractionCancel;
  end;
end;

function StartExtraction: Boolean;
var
  Code: Integer;
  AddCode: Integer;
  OutputDir: String;
  PasswordValue: String;
begin
  Result := False;

  if ExtractRunning then
    Exit;

  if Extractor = nil then
  begin
    MsgBox('FAExtract не инициализирован.', mbError, MB_OK);
    Exit;
  end;

  if Extractor.GetState = FAEXTRACT_STATE_FAILED then
  begin
    MsgBox('Не удалось загрузить unarc.dll:' + #13#10 +
      Extractor.GetErrorMessage, mbError, MB_OK);
    Exit;
  end;

  Extractor.ClearArchives;
  PasswordValue := PasswordPage.Values[0];

  { Архивы читаются напрямую из каталога, где расположен Setup.exe.
    Они не встраиваются в Setup и не копируются в {tmp}. }
  AddCode := Extractor.AddArchive(ExpandConstant('{src}\{#Archive1}'), PasswordValue);
#if UseSrep
  if AddCode = FAEXTRACT_OK then
    AddCode := Extractor.AddArchive(ExpandConstant('{src}\{#Archive2}'), PasswordValue);
#endif
  if AddCode = FAEXTRACT_OK then
    { data3.arc contains data\lang\eng; this call tests AddArchiveFolder. }
    AddCode := Extractor.AddArchiveFolder(
      ExpandConstant('{src}\{#Archive3}'), PasswordValue, 'data\lang\eng');

  if AddCode <> FAEXTRACT_OK then
  begin
    MsgBox('Не удалось добавить архив в очередь.' + #13#10 +
      'Код: ' + IntToStr(AddCode) + #13#10 + Extractor.GetErrorMessage,
      mbError, MB_OK);
    Exit;
  end;

  OutputDir := ExpandConstant('{tmp}\FAExtract_Output');
  ProgressPage.Msg1Label.Caption := 'Подготовка очереди архивов...';
  ProgressPage.Msg2Label.Caption := 'Ожидание запуска...';
  ProgressPage.SetProgress(0, 100);
  OverallProgressLabel.Caption := 'Общий прогресс: 0%';
  ArchiveProgressLabel.Caption := 'Текущий архив: 0%';
  ArchiveProgressBar.Position := 0;
  SummaryLabel.Caption := 'Файлов: 0 / 0';
  SpeedLabel.Caption := 'Скорость: —    Средняя: —    Осталось: —';
  ArchiveInfoLabel.Caption := 'Сведения об архиве: —';

  ExtractRunning := True;
  CancelRequested := False;
  UpdateProgressButtons;

  ProgressPage.Show;
  try
    { Прямой callback, как в проверенном примере. Никакого таймера. }
    Code := Extractor.ExtractAll(OutputDir, @ExtractProgressCallback);
  finally
    ProgressPage.Hide;
    ExtractRunning := False;
    UpdateProgressButtons;
  end;

  case Code of
    FAEXTRACT_RESULT_SUCCESS:
    begin
      MsgBox('Все архивы успешно распакованы.' + #13#10 +
        'Результат: ' + OutputDir, mbInformation, MB_OK);
      Result := True;
    end;

    FAEXTRACT_RESULT_CANCELLED:
      MsgBox('Распаковка отменена пользователем.', mbInformation, MB_OK);
  else
    MsgBox('Ошибка распаковки.' + #13#10 +
      'Код: ' + IntToStr(Extractor.GetErrorCode) + #13#10 +
      Extractor.GetErrorMessage, mbError, MB_OK);
  end;
end;

function PasswordPageNextButtonClick(Sender: TWizardPage): Boolean;
begin
  Result := StartExtraction;
end;

procedure InitializeWizard;
begin
  { Все файлы движка распаковки находятся рядом с FAExtract.dll в {tmp}. }
  ExtractTemporaryFile('unarc.dll');
  ExtractTemporaryFile('arc.ini');
#if UseSrep
  ExtractTemporaryFile('srep64.exe');
#endif

  Extractor := InitFAExtract;
  if Extractor = nil then
    RaiseException('Не удалось создать объект FAExtract.');

  PasswordPage := CreateInputQueryPage(wpWelcome,
    'Параметры распаковки', 'FAExtract / FreeArc',
    'Архивы data1.arc, data2.arc и data3.arc должны находиться рядом с Setup.exe.');
  PasswordPage.Add('Пароль архивов (оставьте пустым, если пароль не задан):', True);
  PasswordPage.OnNextButtonClick := @PasswordPageNextButtonClick;

  ProgressPage := CreateOutputProgressPage('Распаковка архивов',
    'FAExtract выполняет предварительный анализ и распаковку очереди.');

  { Размещаем стандартные элементы Inno Setup в пределах штатной progress page. }
  ProgressPage.Msg1Label.SetBounds(0, 0, ProgressPage.SurfaceWidth, 20);
  ProgressPage.Msg2Label.SetBounds(0, 24, ProgressPage.SurfaceWidth, 34);
  ProgressPage.Msg2Label.WordWrap := True;
  ProgressPage.ProgressBar.SetBounds(0, 62, ProgressPage.SurfaceWidth, 16);

  OverallProgressLabel := TNewStaticText.Create(ProgressPage);
  OverallProgressLabel.Parent := ProgressPage.Surface;
  OverallProgressLabel.SetBounds(0, 86, ProgressPage.SurfaceWidth, 18);
  OverallProgressLabel.Caption := 'Общий прогресс: 0%';

  ArchiveProgressLabel := TNewStaticText.Create(ProgressPage);
  ArchiveProgressLabel.Parent := ProgressPage.Surface;
  ArchiveProgressLabel.SetBounds(0, 110, ProgressPage.SurfaceWidth, 18);
  ArchiveProgressLabel.Caption := 'Текущий архив: 0%';

  ArchiveProgressBar := TNewProgressBar.Create(ProgressPage);
  ArchiveProgressBar.Parent := ProgressPage.Surface;
  ArchiveProgressBar.SetBounds(0, 132, ProgressPage.SurfaceWidth, 16);
  ArchiveProgressBar.Min := 0;
  ArchiveProgressBar.Max := 100;
  ArchiveProgressBar.Position := 0;

  SummaryLabel := TNewStaticText.Create(ProgressPage);
  SummaryLabel.Parent := ProgressPage.Surface;
  SummaryLabel.SetBounds(0, 156, ProgressPage.SurfaceWidth, 18);
  SummaryLabel.Caption := 'Файлов: 0 / 0';

  SpeedLabel := TNewStaticText.Create(ProgressPage);
  SpeedLabel.Parent := ProgressPage.Surface;
  SpeedLabel.SetBounds(0, 178, ProgressPage.SurfaceWidth, 18);
  SpeedLabel.Caption := 'Скорость: —';

  ArchiveInfoLabel := TNewStaticText.Create(ProgressPage);
  ArchiveInfoLabel.Parent := ProgressPage.Surface;
  ArchiveInfoLabel.SetBounds(0, ProgressPage.SurfaceHeight - 68,
    ProgressPage.SurfaceWidth, 32);
  ArchiveInfoLabel.WordWrap := True;
  ArchiveInfoLabel.Caption := 'Сведения об архиве: —';

  PauseButton := TNewButton.Create(ProgressPage);
  PauseButton.Parent := ProgressPage.Surface;
  PauseButton.SetBounds(0, ProgressPage.SurfaceHeight - 30,
    (ProgressPage.SurfaceWidth - 8) div 2, 26);
  PauseButton.Caption := 'Пауза';
  PauseButton.Enabled := False;
  PauseButton.OnClick := @PauseButtonClick;

  StopButton := TNewButton.Create(ProgressPage);
  StopButton.Parent := ProgressPage.Surface;
  StopButton.SetBounds((ProgressPage.SurfaceWidth div 2) + 4,
    ProgressPage.SurfaceHeight - 30,
    (ProgressPage.SurfaceWidth - 8) div 2, 26);
  StopButton.Caption := 'Отменить распаковку';
  StopButton.Enabled := False;
  StopButton.OnClick := @StopButtonClick;
end;

procedure DeinitializeSetup;
begin
  if Extractor <> nil then
  begin
    if ExtractRunning then
      Extractor.Cancel;
    Extractor.Shutdown;
    Extractor := nil;
  end;
end;
