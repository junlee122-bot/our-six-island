; The Windows installer. For one person, without asking for the administrator; put over an older one it only changes the game.
; What friends have made lies elsewhere (%APPDATA%\Godot\app_userdata) and is never touched, not even when the game is taken away.
;   makensis -DEXE=<game.exe> -DOUT=<installer.exe> -DVERSION=2026.12.30 godot-forge/installer/windows.nsi
Unicode true
!include MUI2.nsh
!include FileFunc.nsh
!define NAME "범타듀밸리2"
!define KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\Bumtadew2"
Name "${NAME}"
OutFile "${OUT}"
RequestExecutionLevel user
InstallDir "$LOCALAPPDATA\Programs\Bumtadew2"
InstallDirRegKey HKCU "${KEY}" "InstallLocation"
SetCompressor zlib
BrandingText "모시모시 섬 ${VERSION}"
VIProductVersion "${VERSION}.0"
VIAddVersionKey /LANG=1042 "ProductName" "${NAME}"
VIAddVersionKey /LANG=1042 "FileDescription" "${NAME} 설치"
VIAddVersionKey /LANG=1042 "FileVersion" "${VERSION}"
VIAddVersionKey /LANG=1042 "LegalCopyright" ""
!define MUI_ABORTWARNING
!define MUI_WELCOMEPAGE_TITLE "범타듀밸리2를 설치해요"
!define MUI_WELCOMEPAGE_TEXT "모시모시 섬으로 가는 배를 준비할게요.$\r$\n$\r$\n이미 있으면 새 판으로 바꿔요. 지금까지의 기록은 그대로예요."
!define MUI_FINISHPAGE_TITLE "다 됐어요"
!define MUI_FINISHPAGE_TEXT "받은 초대 코드는 처음 켤 때 한 번만 넣으면 돼요."
!define MUI_FINISHPAGE_RUN "$INSTDIR\Bumtadew2.exe"
!define MUI_FINISHPAGE_RUN_TEXT "바로 켜기"
!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "Korean"

; A game that is running cannot be changed: say so and wait, instead of leaving half of each.
!macro SHUT un
Function ${un}Shut
  again:
  IfFileExists "$INSTDIR\Bumtadew2.exe" 0 done
  ClearErrors
  FileOpen $0 "$INSTDIR\Bumtadew2.exe" a
  IfErrors 0 free
  MessageBox MB_RETRYCANCEL|MB_ICONINFORMATION "게임이 켜져 있어요. 게임을 끈 다음 다시 시도를 눌러 주세요." IDRETRY again
  Abort
  free:
  FileClose $0
  done:
FunctionEnd
!macroend
!insertmacro SHUT ""
!insertmacro SHUT "un."

Section "game"
  SetShellVarContext current
  Call Shut
  SetOutPath "$INSTDIR"
  ; The new one is laid beside the old and only then takes its place.
  File "/oname=Bumtadew2.new" "${EXE}"
  Delete "$INSTDIR\Bumtadew2.old"
  Rename "$INSTDIR\Bumtadew2.exe" "$INSTDIR\Bumtadew2.old"
  ClearErrors
  Rename "$INSTDIR\Bumtadew2.new" "$INSTDIR\Bumtadew2.exe"
  IfErrors 0 placed
  Rename "$INSTDIR\Bumtadew2.old" "$INSTDIR\Bumtadew2.exe"
  MessageBox MB_OK|MB_ICONEXCLAMATION "새 판을 놓지 못했어요. 예전 판은 그대로예요."
  Abort
  placed:
  Delete "$INSTDIR\Bumtadew2.old"
  WriteUninstaller "$INSTDIR\uninstall.exe"
  CreateDirectory "$SMPROGRAMS\${NAME}"
  CreateShortcut "$SMPROGRAMS\${NAME}\${NAME}.lnk" "$INSTDIR\Bumtadew2.exe"
  CreateShortcut "$SMPROGRAMS\${NAME}\${NAME} 지우기.lnk" "$INSTDIR\uninstall.exe"
  CreateShortcut "$DESKTOP\${NAME}.lnk" "$INSTDIR\Bumtadew2.exe"
  WriteRegStr HKCU "${KEY}" "DisplayName" "${NAME}"
  WriteRegStr HKCU "${KEY}" "DisplayVersion" "${VERSION}"
  WriteRegStr HKCU "${KEY}" "DisplayIcon" "$INSTDIR\Bumtadew2.exe"
  WriteRegStr HKCU "${KEY}" "InstallLocation" "$INSTDIR"
  WriteRegStr HKCU "${KEY}" "UninstallString" '"$INSTDIR\uninstall.exe"'
  WriteRegDWORD HKCU "${KEY}" "NoModify" 1
  WriteRegDWORD HKCU "${KEY}" "NoRepair" 1
  ${GetSize} "$INSTDIR" "/S=0K" $0 $1 $2
  WriteRegDWORD HKCU "${KEY}" "EstimatedSize" "$0"
SectionEnd

Section "Uninstall"
  SetShellVarContext current
  Call un.Shut
  Delete "$INSTDIR\Bumtadew2.exe"
  Delete "$INSTDIR\Bumtadew2.old"
  Delete "$INSTDIR\Bumtadew2.new"
  Delete "$INSTDIR\uninstall.exe"
  RMDir "$INSTDIR"
  Delete "$SMPROGRAMS\${NAME}\${NAME}.lnk"
  Delete "$SMPROGRAMS\${NAME}\${NAME} 지우기.lnk"
  RMDir "$SMPROGRAMS\${NAME}"
  Delete "$DESKTOP\${NAME}.lnk"
  DeleteRegKey HKCU "${KEY}"
  MessageBox MB_OK "게임을 지웠어요. 섬의 기록은 이 컴퓨터에 그대로 남겨 두었어요."
SectionEnd
