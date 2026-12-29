
// =============================================================================
// FAExtract Handle.iss
// Last Updated : 2026-19-12
// =============================================================================

#if VER < 0x07000000
  #error FAExtract requires Inno Setup 7.0.0 or higher.
#endif

[Code]
type
  TFAExtractProgress = record
    State: Integer;
    Stage: Integer;
    ArchiveIndex: Integer;
    ArchiveCount: Integer;
    TotalFiles: Int64;
    TotalBytes: Int64;
    ProcessedBytes: Int64;
    ArchiveBytes: Int64;
    ArchiveWritten: Int64;
    OverallPercent: Extended;
    ArchivePercent: Extended;
    CurrentSpeedBytesPerSec: Extended;
    AverageSpeedBytesPerSec: Extended;
    RemainingSeconds: Int64;
    ProcessedFiles: Int64;
    ArchiveFileCount: Int64;
    ArchiveProcessedFiles: Int64;
  end;

  TFAExtractArchiveInfo = record
    OriginalSize: Int64;
    CompressedSize: Int64;
    FileCount: Int64;
  end;

  TFAExtractProgressEvent = procedure;

  FFAExtract = interface(IUnknown)
    '{3C62957E-BC3C-4B88-A87E-CF81C955B1F6}'
    function AddArchive(const ArchiveName, Password: WideString)
      : Integer;
    function AddArchiveFolder(const ArchiveName, Password, FolderInArchive
      : WideString): Integer;
    function ClearArchives: Integer;
    function GetArchiveCount: Integer;
    function ExtractAll(const OutputDirectory, WorkDirectory: WideString;
      Callback: TFAExtractProgressEvent): Integer;
    function GetProgress(var Progress: TFAExtractProgress): Integer;
    function GetCurrentArchive: WideString;
    function GetCurrentFile: WideString;
    function GetState: Integer;
    function GetErrorCode: Integer;
    function GetErrorMessage: WideString;
    function GetVersion: WideString;
    procedure Cancel;
    procedure Shutdown;
    procedure Pause;
    procedure Resume;
    function IsPaused: Boolean;
    function GetArchiveInfo(Index: Integer; var Info: TFAExtractArchiveInfo)
      : Integer;
    function GetCompletedFileCount: Integer;
    function GetCompletedFile(Index: Integer): WideString;
  end;

const
  FAEXTRACT_OK = 0;

  FAEXTRACT_RESULT_SUCCESS   = 0;
  FAEXTRACT_RESULT_CANCELLED = 1;
  FAEXTRACT_RESULT_FAILED    = 2;

  FAEXTRACT_STATE_IDLE       = 0;
  FAEXTRACT_STATE_PREPARING  = 1;
  FAEXTRACT_STATE_EXTRACTING = 2;
  FAEXTRACT_STATE_COMPLETED  = 3;
  FAEXTRACT_STATE_CANCELLED  = 4;
  FAEXTRACT_STATE_FAILED     = 5;
  FAEXTRACT_STATE_PAUSED     = 6;

  FAEXTRACT_STAGE_NONE       = 0;
  FAEXTRACT_STAGE_PREPARING  = 1;
  FAEXTRACT_STAGE_EXTRACTING = 2;
  FAEXTRACT_STAGE_FINISHED   = 3;

  FAEXTRACT_ERR_NO_ARCHIVES            = -10001;
  FAEXTRACT_ERR_INVALID_STATE          = -10002;
  FAEXTRACT_ERR_DLL_LOAD               = -10003;
  FAEXTRACT_ERR_DLL_EXPORT             = -10004;
  FAEXTRACT_ERR_OUTPUT_DIRECTORY       = -10005;
  FAEXTRACT_ERR_THREAD                 = -10006;
  FAEXTRACT_ERR_PROGRESS_CALLBACK      = -10007;
  FAEXTRACT_ERR_ARCHIVE_NOT_FOUND      = -10008;
  FAEXTRACT_ERR_PAUSE_EVENT            = -10009;
  FAEXTRACT_ERR_PASSWORD_TOO_LONG      = -10010;
  FAEXTRACT_ERR_INVALID_ARCHIVE_INDEX  = -10011;
  FAEXTRACT_ERR_INVALID_ARCHIVE_FOLDER = -10012;
  FAEXTRACT_ERR_WORK_DIRECTORY         = -10013;

  FAEXTRACT_TIME_UNKNOWN = -1;

function InitFAExtract: FFAExtract;
  external 'InitFAExtract@files:FAExtract.dll stdcall delayload';
