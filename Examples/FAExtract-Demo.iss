; =============================================================================
; FAExtract-Demo.iss
; Демонстрация распаковки двух зашифрованных тестовых архивов FreeArc-C.
; Требуется Inno Setup 7.x, 64-разрядный Setup.
; =============================================================================

#define MyAppName    "FAExtract-Demo"
#define MyAppVersion "1.2"
#define DemoArchive1 "data1.bin"
#define DemoArchive2 "data2.bin"
#define Password     "test123"

[Setup]
AppId={{BC2A41A2-F0BC-4A2C-B7C0-DD9685F2025B}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
DefaultDirName={autopf}\{#MyAppName}
DefaultGroupName={#MyAppName}
DirExistsWarning=False
AllowNoIcons=yes
OutputDir=Output
OutputBaseFilename=FAExtract-Demo
SetupIconFile=Files\setup.ico
SetupArchitecture=x64
WizardStyle=modern dark windows11
ExtraDiskSpaceRequired=3221225472
UsePreviousAppDir=False
UsePreviousGroup=False

[Languages]
Name: "russian"; MessagesFile: "compiler:Languages\Russian.isl"

[Files]
; Актуальная DLL должна быть собрана из FAExtract.dproj (Win64\Release).
; @files: автоматически извлечёт её из установщика в {tmp}.
Source: "..\Win64\Release\FAExtract.dll"; Flags: dontcopy

; FAExtract ищет unarc.dll в том же каталоге, где расположена FAExtract.dll.
Source: "Unpack\unarc.dll"; Flags: dontcopy

[Icons]
Name: "{group}\{cm:UninstallProgram,{#MyAppName}}"; Filename: "{uninstallexe}"; Check: ShouldCreateShortcuts
Name: "{commondesktop}\{cm:UninstallProgram,{#MyAppName}}"; Filename: "{uninstallexe}"; Check: ShouldCreateShortcuts

[Code]
#include "Modules\FAExtractHandle.iss"

function FAGetTickCount64: Int64;
  external 'GetTickCount64@kernel32.dll stdcall';

var
  Extractor: FFAExtract;
  EngineInitError: String;
  ExtractRunning: Boolean;
  CancelRequested: Boolean;
  ExtractionError: Boolean;
  ExtractionCancelled: Boolean;
  ExtractionSucceeded: Boolean;
  CleanupSucceeded: Boolean;
  ExtractionResult: Integer;
  ExtractionExceptionMessage: String;
  ExtractionStartTick: Int64;

  TotalPct: TLabel;
  CurrentPct: TLabel;
  CurrentArchiveLabel: TLabel;
  CurrentFileLabel: TLabel;
  ElapsedLabel: TLabel;
  RemainingLabel: TLabel;
  CurrentSpeedLabel: TLabel;
  AverageSpeedLabel: TLabel;
  FilesLabel: TLabel;
  ArchiveInfoLabel: TLabel;
  TotalProgressBar: TNewProgressBar;
  ArchiveProgressBar: TNewProgressBar;
  PauseButton: TButton;
  StopButton: TButton;

{ Модуль ведёт отдельный манифест для AppId этого установщика. }
#include "Modules\FAExtract.Manifest.iss"

function ShouldCreateShortcuts: Boolean;
begin
  Result := ExtractionSucceeded;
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

function FormatSizeMB(Bytes: Int64): String;
begin
  Result := FormatFixed2(Bytes / 1048576.0) + ' МБ';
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

    Result := IntToStr(Hours) + ':';
    if Minutes < 10 then
      Result := Result + '0';
    Result := Result + IntToStr(Minutes) + ':';
    if Remaining < 10 then
      Result := Result + '0';
    Result := Result + IntToStr(Remaining);
  end;
end;

function FormatPercent(Value: Extended): String;
var
  P: Integer;
begin
  if Value < 0 then Value := 0;
  if Value > 100 then Value := 100;
  P := Round(Value * 10);
  Result := IntToStr(P div 10) + '.' + IntToStr(P mod 10) + '%';
end;

function PercentToPosition(Value: Extended): Integer;
begin
  if Value < 0 then Value := 0;
  if Value > 100 then Value := 100;
  Result := Round(Value * 10);
end;

function PrepareToInstall(var NeedsRestart: Boolean): String;
var
  ArchivePath: String;
  Code: Integer;
begin
  Result := '';

  if EngineInitError <> '' then
  begin
    Result := EngineInitError;
    Exit;
  end;

  ArchivePath := ExpandConstant('{src}\{#DemoArchive1}');
  if not FileExists(ArchivePath) then
  begin
    Result := 'Не найден первый тестовый архив:' + #13#10 + ArchivePath + #13#10 + #13#10 +
      'Положите ' + '{#DemoArchive1}' + ' рядом с Setup.exe.';
    Exit;
  end;

  Code := Extractor.ClearArchives;
  if Code <> FAEXTRACT_OK then
  begin
    Result := 'Не удалось очистить очередь архивов. Код: ' + IntToStr(Code);
    Exit;
  end;

  Code := Extractor.AddArchive(ArchivePath, '{#Password}');
  if Code <> FAEXTRACT_OK then
  begin
    Result := 'Не удалось добавить первый архив в очередь.' + #13#10 +
      'Код: ' + IntToStr(Code) + #13#10 + Extractor.GetErrorMessage;
    Exit;
  end;

  ArchivePath := ExpandConstant('{src}\{#DemoArchive2}');
  if not FileExists(ArchivePath) then
  begin
    Result := 'Не найден второй тестовый архив:' + #13#10 + ArchivePath + #13#10 + #13#10 +
      'Положите ' + '{#DemoArchive2}' + ' рядом с Setup.exe.';
    Exit;
  end;

  Code := Extractor.AddArchive(ArchivePath, '{#Password}');
  if Code <> FAEXTRACT_OK then
  begin
    Result := 'Не удалось добавить второй архив в очередь.' + #13#10 +
      'Код: ' + IntToStr(Code) + #13#10 + Extractor.GetErrorMessage;
    Exit;
  end;

  if Extractor.GetArchiveCount <> 2 then
    Result := 'В очередь должны быть добавлены ровно два тестовых архива.';
end;

procedure UpdateProgressButtons;
var
  State: Integer;
begin
  if Extractor = nil then
  begin
    PauseButton.Enabled := False;
    StopButton.Enabled := False;
    Exit;
  end;

  State := Extractor.GetState;
  PauseButton.Enabled := ExtractRunning and not CancelRequested and
    (State in [FAEXTRACT_STATE_EXTRACTING, FAEXTRACT_STATE_PAUSED]);
  StopButton.Enabled := ExtractRunning and not CancelRequested and
    (State in [FAEXTRACT_STATE_EXTRACTING, FAEXTRACT_STATE_PAUSED]);

  if State = FAEXTRACT_STATE_PAUSED then
    PauseButton.Caption := 'Продолжить'
  else
    PauseButton.Caption := 'Пауза';
end;

procedure ProgressCallback;
var
  P: TFAExtractProgress;
  Info: TFAExtractArchiveInfo;
  InfoCode: Integer;
  ArchiveName: String;
  FileName: String;
  ElapsedSeconds: Int64;
begin
  if Extractor = nil then
    Exit;

  if Extractor.GetProgress(P) <> FAEXTRACT_OK then
    Exit;

  ArchiveName := Extractor.GetCurrentArchive;
  FileName := Extractor.GetCurrentFile;

  if P.State = FAEXTRACT_STATE_PAUSED then
    WizardForm.StatusLabel.Caption := 'Распаковка приостановлена.'
  else
    case P.Stage of
      FAEXTRACT_STAGE_PREPARING:
        WizardForm.StatusLabel.Caption := 'Предварительный анализ архива...';
      FAEXTRACT_STAGE_EXTRACTING:
        WizardForm.StatusLabel.Caption := 'Распаковка тестовых архивов...';
      FAEXTRACT_STAGE_FINISHED:
        WizardForm.StatusLabel.Caption := 'Распаковка завершена.';
    else
      WizardForm.StatusLabel.Caption := 'Подготовка распаковки FAExtract...';
    end;

  if ArchiveName = '' then
    CurrentArchiveLabel.Caption := 'Текущий архив: —'
  else
    CurrentArchiveLabel.Caption := 'Архив ' + IntToStr(P.ArchiveIndex) +
      ' из ' + IntToStr(P.ArchiveCount) + ': ' + ExtractFileName(ArchiveName);

  if FileName = '' then
    CurrentFileLabel.Caption := 'Файл: —'
  else
    CurrentFileLabel.Caption := 'Файл: ' +
      MinimizePathName(FileName, CurrentFileLabel.Font,
        CurrentFileLabel.Width - ScaleX(8));

  TotalProgressBar.Position := PercentToPosition(P.OverallPercent);
  TotalPct.Caption := FormatPercent(P.OverallPercent);

  ArchiveProgressBar.Position := PercentToPosition(P.ArchivePercent);
  CurrentPct.Caption := FormatPercent(P.ArchivePercent);

  ElapsedSeconds := (FAGetTickCount64 - ExtractionStartTick) div 1000;
  ElapsedLabel.Caption := 'Прошло: ' + FormatDuration(ElapsedSeconds);
  RemainingLabel.Caption := 'Осталось: ' + FormatDuration(P.RemainingSeconds);

  if P.Stage = FAEXTRACT_STAGE_PREPARING then
  begin
    CurrentSpeedLabel.Caption := 'Текущая скорость: —';
    AverageSpeedLabel.Caption := 'Средняя скорость: —';
  end
  else
  begin
    CurrentSpeedLabel.Caption := 'Текущая скорость: ' +
      FormatFixed2(P.CurrentSpeedBytesPerSec / 1048576.0) + ' МБ/с';
    AverageSpeedLabel.Caption := 'Средняя скорость: ' +
      FormatFixed2(P.AverageSpeedBytesPerSec / 1048576.0) + ' МБ/с';
  end;

  FilesLabel.Caption := 'Файлы: ' + IntToStr(P.ProcessedFiles) +
    ' из ' + IntToStr(P.TotalFiles) + '    В архиве: ' +
    IntToStr(P.ArchiveProcessedFiles) + ' из ' + IntToStr(P.ArchiveFileCount);

  InfoCode := FAEXTRACT_ERR_INVALID_STATE;
  if P.ArchiveIndex > 0 then
    InfoCode := Extractor.GetArchiveInfo(P.ArchiveIndex - 1, Info);

  if InfoCode = FAEXTRACT_OK then
    ArchiveInfoLabel.Caption := 'Размер: ' + FormatSizeMB(Info.OriginalSize) +
      '    Сжатый: ' + FormatSizeMB(Info.CompressedSize)
  else
    ArchiveInfoLabel.Caption := 'Размер архива: анализ выполняется...';

  UpdateProgressButtons;
end;

procedure PauseButtonClick(Sender: TObject);
var
  State: Integer;
begin
  if (Extractor = nil) or not ExtractRunning or CancelRequested then
    Exit;

  State := Extractor.GetState;
  if State = FAEXTRACT_STATE_EXTRACTING then
    Extractor.Pause
  else if State = FAEXTRACT_STATE_PAUSED then
    Extractor.Resume;

  UpdateProgressButtons;
end;

procedure RequestExtractionCancel;
var
  State: Integer;
  WasPaused: Boolean;
begin
  if (Extractor = nil) or not ExtractRunning or CancelRequested then
    Exit;

  State := Extractor.GetState;

  if not (State in [FAEXTRACT_STATE_EXTRACTING,
    FAEXTRACT_STATE_PAUSED]) then
    Exit;

  WasPaused := State = FAEXTRACT_STATE_PAUSED;

  { Приостанавливаем распаковку на время подтверждения. }
  if State = FAEXTRACT_STATE_EXTRACTING then
  begin
    Extractor.Pause;

    if Extractor.GetState <> FAEXTRACT_STATE_PAUSED then
      Exit;
  end;

  if MsgBox(
    'Прервать распаковку?',
    mbConfirmation, MB_YESNO) = IDYES then
  begin
    CancelRequested := True;
    Extractor.Cancel;
    WizardForm.StatusLabel.Caption := 'Остановка распаковки...';
  end
  else if not WasPaused then
    Extractor.Resume;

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

procedure HideControls;
begin
  if TotalProgressBar <> nil then TotalProgressBar.Hide;
  if TotalPct <> nil then TotalPct.Hide;
  if CurrentArchiveLabel <> nil then CurrentArchiveLabel.Hide;
  if CurrentPct <> nil then CurrentPct.Hide;
  if CurrentFileLabel <> nil then CurrentFileLabel.Hide;
  if ArchiveProgressBar <> nil then ArchiveProgressBar.Hide;
  if ElapsedLabel <> nil then ElapsedLabel.Hide;
  if RemainingLabel <> nil then RemainingLabel.Hide;
  if CurrentSpeedLabel <> nil then CurrentSpeedLabel.Hide;
  if AverageSpeedLabel <> nil then AverageSpeedLabel.Hide;
  if FilesLabel <> nil then FilesLabel.Hide;
  if ArchiveInfoLabel <> nil then ArchiveInfoLabel.Hide;
  if PauseButton <> nil then PauseButton.Hide;
  if StopButton <> nil then StopButton.Hide;
end;

procedure CreateControls;
var
  PBTop: Integer;
begin
  PBTop := ScaleY(55);

  TotalProgressBar := TNewProgressBar.Create(WizardForm);
  with TotalProgressBar do
  begin
    Parent := WizardForm.InstallingPage;
    Height := WizardForm.ProgressGauge.Height;
    Left := ScaleX(0);
    Top := PBTop;
    Width := WizardForm.ProgressGauge.Width - ScaleX(55);
    Max := 1000;
    Position := 0;
  end;

  TotalPct := TLabel.Create(WizardForm);
  with TotalPct do
  begin
    Parent := WizardForm.InstallingPage;
    AutoSize := False;
    Font.Style := [fsBold];
    Left := TotalProgressBar.Left + TotalProgressBar.Width + ScaleX(5);
    Top := TotalProgressBar.Top + ScaleY(1);
    Width := ScaleX(50);
    Caption := '0.0%';
  end;

  CurrentArchiveLabel := TLabel.Create(WizardForm);
  with CurrentArchiveLabel do
  begin
    Parent := WizardForm.InstallingPage;
    AutoSize := False;
    Font.Style := [fsBold];
    Left := ScaleX(0);
    Top := PBTop + ScaleY(32);
    Width := WizardForm.ProgressGauge.Width;
    Caption := 'Текущий архив: —';
  end;

  ArchiveProgressBar := TNewProgressBar.Create(WizardForm);
  with ArchiveProgressBar do
  begin
    Parent := WizardForm.InstallingPage;
    Height := WizardForm.ProgressGauge.Height;
    Left := ScaleX(0);
    Top := PBTop + ScaleY(55);
    Width := TotalProgressBar.Width;
    Max := 1000;
    Position := 0;
  end;

  CurrentPct := TLabel.Create(WizardForm);
  with CurrentPct do
  begin
    Parent := WizardForm.InstallingPage;
    AutoSize := False;
    Font.Style := [fsBold];
    Left := ArchiveProgressBar.Left + ArchiveProgressBar.Width + ScaleX(5);
    Top := ArchiveProgressBar.Top + ScaleY(1);
    Width := ScaleX(50);
    Caption := '0.0%';
  end;

  CurrentFileLabel := TLabel.Create(WizardForm);
  with CurrentFileLabel do
  begin
    Parent := WizardForm.InstallingPage;
    AutoSize := False;
    Font.Style := [fsBold];
    Left := ScaleX(0);
    Top := PBTop - ScaleY(22);
    Width := WizardForm.ProgressGauge.Width;
    Caption := 'Файл: —';
  end;

  ElapsedLabel := TLabel.Create(WizardForm);
  with ElapsedLabel do
  begin
    Parent := WizardForm.InstallingPage;
    AutoSize := False;
    Width := TotalProgressBar.Width div 2;
    Left := ScaleX(0);
    Top := PBTop + ScaleY(82);
    Caption := 'Прошло: 00:00:00';
  end;

  RemainingLabel := TLabel.Create(WizardForm);
  with RemainingLabel do
  begin
    Parent := WizardForm.InstallingPage;
    AutoSize := False;
    Width := TotalProgressBar.Width div 2;
    Left := TotalProgressBar.Width div 2 + ScaleX(20);
    Top := ElapsedLabel.Top;
    Caption := 'Осталось: —';
  end;

  CurrentSpeedLabel := TLabel.Create(WizardForm);
  with CurrentSpeedLabel do
  begin
    Parent := WizardForm.InstallingPage;
    AutoSize := False;
    Width := TotalProgressBar.Width;
    Left := ScaleX(0);
    Top := PBTop + ScaleY(105);
    Caption := 'Текущая скорость: —';
  end;

  AverageSpeedLabel := TLabel.Create(WizardForm);
  with AverageSpeedLabel do
  begin
    Parent := WizardForm.InstallingPage;
    AutoSize := False;
    Width := TotalProgressBar.Width;
    Left := ScaleX(0);
    Top := PBTop + ScaleY(127);
    Caption := 'Средняя скорость: —';
  end;

  FilesLabel := TLabel.Create(WizardForm);
  with FilesLabel do
  begin
    Parent := WizardForm.InstallingPage;
    AutoSize := False;
    Width := TotalProgressBar.Width;
    Left := ScaleX(0);
    Top := PBTop + ScaleY(149);
    Caption := 'Файлы: 0 из 0';
  end;

  ArchiveInfoLabel := TLabel.Create(WizardForm);
  with ArchiveInfoLabel do
  begin
    Parent := WizardForm.InstallingPage;
    AutoSize := False;
    Width := TotalProgressBar.Width;
    Left := ScaleX(0);
    Top := PBTop + ScaleY(171);
    Caption := 'Размер архива: —';
  end;

  PauseButton := TButton.Create(WizardForm);
  with PauseButton do
  begin
    Parent := WizardForm;
    Caption := 'Пауза';
    Width := ScaleX(120);
    Left := ScaleX(20);
    Top := WizardForm.BackButton.Top;
    OnClick := @PauseButtonClick;
  end;

  StopButton := TButton.Create(WizardForm);
  with StopButton do
  begin
    Parent := WizardForm;
    Caption := 'Отмена';
    Width := ScaleX(120);
    Left := WizardForm.Width - (PauseButton.Left + Width + ScaleX(20));
    Top := WizardForm.CancelButton.Top;
    OnClick := @StopButtonClick;
  end;
end;

procedure InitializeWizard;
begin
  { Сначала помещаем unarc.dll в tmp; конструктор FAExtract сразу загружает её. }
  ExtractTemporaryFile('unarc.dll');

  Extractor := InitFAExtract;
  if Extractor = nil then
    EngineInitError := 'Не удалось создать объект FAExtract.'
  else if Extractor.GetState = FAEXTRACT_STATE_FAILED then
    EngineInitError := Extractor.GetErrorMessage;
end;

procedure CurStepChanged(CurStep: TSetupStep);
var
  UninstallResult: Integer;
begin
  if CurStep = ssInstall then
  begin
    WizardForm.ProgressGauge.Hide;
    WizardForm.FileNamelabel.Hide;
    WizardForm.CancelButton.Hide;
    WizardForm.StatusLabel.Caption := 'Подготовка распаковки двух тестовых архивов...';

    CreateControls;

    ExtractionResult := FAEXTRACT_RESULT_FAILED;
    ExtractionError := True;
    ExtractionCancelled := False;
    ExtractionSucceeded := False;
    CleanupSucceeded := False;
    ExtractionExceptionMessage := '';
    CancelRequested := False;
    ExtractRunning := True;
    ExtractionStartTick := FAGetTickCount64;
    UpdateProgressButtons;

    try
      try
        { WorkDirectory должен находиться на диске с достаточным свободным местом.
          В примере используется каталог установки; его можно заменить, например, на D:\FAExtractWork. }
        ExtractionResult := Extractor.ExtractAll(ExpandConstant('{app}'),
          ExpandConstant('{app}'), @ProgressCallback);
      except
        ExtractionExceptionMessage := GetExceptionMessage;
        ExtractionResult := FAEXTRACT_RESULT_FAILED;
      end;
    finally
      ExtractRunning := False;
      HideControls;
      WizardForm.CancelButton.Visible := True;
      WizardForm.CancelButton.Enabled := False;
    end;

    ExtractionSucceeded := ExtractionResult = FAEXTRACT_RESULT_SUCCESS;
    ExtractionCancelled := ExtractionResult = FAEXTRACT_RESULT_CANCELLED;
    ExtractionError := not ExtractionSucceeded;

    { Сохраняем перечень завершённых файлов даже при отмене или ошибке.
      При деинсталляции будут удалены только пути из этого манифеста. }
    if not FAExtractManifestSave(
      Extractor, ExpandConstant('{app}')) then
    begin
      MsgBox(
        'Не удалось сохранить манифест распакованных файлов.' + #13#10 +
        'При деинсталляции очистка может быть неполной.',
        mbError, MB_OK);
    end;

    if ExtractionError and not ExtractionCancelled then
    begin
      if ExtractionExceptionMessage <> '' then
        MsgBox('Во время распаковки произошла ошибка.' + #13#10 +
          ExtractionExceptionMessage, mbError, MB_OK)
      else
        MsgBox('Во время распаковки произошла ошибка.' + #13#10 +
          'Код: ' + IntToStr(Extractor.GetErrorCode) + #13#10 +
          Extractor.GetErrorMessage, mbError, MB_OK);
    end
    else if ExtractionSucceeded then
      MsgBox('Оба тестовых архива успешно распакованы.', mbInformation, MB_OK);
  end;

  if CurStep = ssPostInstall then
  begin
    if ExtractionError then
    begin
      { К ssPostInstall Inno Setup уже создал файл деинсталлятора и сохранил журнал.
        При ошибке или отмене запускаем штатную тихую деинсталляцию: Inno Setup
        удалит зарегистрированные файлы, а обработчик ниже — файлы из манифеста. }
      if not Exec(
        ExpandConstant('{uninstallexe}'),
        '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART',
        '',
        SW_HIDE,
        ewWaitUntilTerminated,
        UninstallResult) then
      begin
        CleanupSucceeded := False;
      end
      else
      begin
        CleanupSucceeded := UninstallResult = 0;
      end;
    end;

    Exit;
  end;
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
begin
  if CurUninstallStep = usUninstall then
  begin
    { Удаляем только файлы из манифеста текущего AppId. Остальные файлы
      сохраняются; из каталогов удаляются только ставшие пустыми. }
    FAExtractManifestUninstall(ExpandConstant('{app}'));
  end;
end;

procedure CurPageChanged(CurPageID: Integer);
begin
  if (CurPageID = wpFinished) and ExtractionError then
  begin
    WizardForm.FinishedLabel.Font.Color := clRed;

    if ExtractionCancelled then
    begin
      WizardForm.Caption := 'Распаковка отменена';
      if CleanupSucceeded then
        WizardForm.FinishedLabel.Caption :=
          'Распаковка отменена пользователем.' + #13#10 +
          'Файлы из манифеста удалены, остальные файлы сохранены.' + #13#10 +
          'Ярлыки не созданы.'
      else
        WizardForm.FinishedLabel.Caption :=
          'Распаковка отменена пользователем.' + #13#10 +
          'Не удалось выполнить автоматическую очистку.' + #13#10 +
          'Проверьте каталог установки вручную.';
    end
    else
    begin
      WizardForm.Caption := 'Ошибка распаковки';
      if CleanupSucceeded then
        WizardForm.FinishedLabel.Caption :=
          'Во время распаковки произошла ошибка.' + #13#10 +
          'Файлы из манифеста удалены, остальные файлы сохранены.' + #13#10 +
          'Ярлыки не созданы. Устраните ошибку и попробуйте ещё раз.'
      else
        WizardForm.FinishedLabel.Caption :=
          'Во время распаковки произошла ошибка.' + #13#10 +
          'Не удалось выполнить автоматическую очистку.' + #13#10 +
          'Проверьте каталог установки вручную.';
    end;
  end;
end;

procedure DeinitializeSetup;
begin
  if Extractor <> nil then
  begin
    Extractor.Shutdown;
    Extractor := nil;
  end;
end;
