; The Windows installer. For one person, without asking for the administrator; put over an older one it only changes the game.
; What friends have made lies elsewhere (%APPDATA%\Godot\app_userdata) and is never touched, not even when the game is taken away.
; make.mjs draws the pictures and calls this:
;   makensis -DEXE=<game.exe> -DOUT=<installer.exe> -DVERSION=2026.12.30 -DART=<folder of pictures> -DICON=<icon.ico> godot-forge/installer/windows.nsi
; Three pages, one crossing: the quay, the sea, the island. Every page is one picture, words and all (godot-forge/brand/forge.mjs), and two real buttons.
Unicode true
ManifestDPIAware true
XPStyle on
!include LogicLib.nsh
!include nsDialogs.nsh
!include WinMessages.nsh
!include FileFunc.nsh
!define NAME "범타듀밸리2"
!define KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\Bumtadew2"
!define PAPER 0xFBF4E4
!ifdef NSIS_WIN32_MAKENSIS
  !define S "\"
!else
  !define S "/"
!endif
Name "${NAME}"
Caption "${NAME} 설치"
UninstallCaption "${NAME} 지우기"
OutFile "${OUT}"
Icon "${ICON}"
UninstallIcon "${ICON}"
RequestExecutionLevel user
InstallDir "$LOCALAPPDATA\Programs\Bumtadew2"
InstallDirRegKey HKCU "${KEY}" "InstallLocation"
SetCompressor zlib
AllowSkipFiles off
AutoCloseWindow true
ShowInstDetails hide
ShowUninstDetails hide
SubCaption 3 " "
SubCaption 4 " "
UninstallSubCaption 1 " "
UninstallSubCaption 2 " "
BrandingText " "
VIProductVersion "${VERSION}.0"
VIAddVersionKey /LANG=1042 "ProductName" "${NAME}"
VIAddVersionKey /LANG=1042 "FileDescription" "${NAME} 설치"
VIAddVersionKey /LANG=1042 "FileVersion" "${VERSION}"
VIAddVersionKey /LANG=1042 "LegalCopyright" ""
LoadLanguageFile "${NSISDIR}${S}Contrib${S}Language files${S}Korean.nlf"
Page custom Quay
Page instfiles "" Sea
Page custom Island Ashore
UninstPage custom un.Ask
UninstPage instfiles "" un.Night
UninstPage custom un.Gone

; ---- the window. K is how large Windows shows things, in hundredths; there is a set of pictures for each, so nothing is ever stretched
Var K
Var D      ; the page lying in the window now
Var OLD    ; 1: there is a game here already, this only changes it
Var BACK   ; 1: nothing more to stop, the small button only closes
Var WHERE
Var PIC
!macro ART k names
  ${If} $K = ${k}
    !insertmacro ${names} ${k}
  ${EndIf}
!macroend
!macro ONE k f
  File "/oname=$PLUGINSDIR\${f}.bmp" "${ART}${S}${k}${S}${f}.bmp"
!macroend
!macro COMING k
  !insertmacro ONE ${k} hello
  !insertmacro ONE ${k} renew
  !insertmacro ONE ${k} going
  !insertmacro ONE ${k} stuck
  !insertmacro ONE ${k} there
  !insertmacro ONE ${k} again
  !insertmacro ONE ${k} install
  !insertmacro ONE ${k} change
  !insertmacro ONE ${k} play
  !insertmacro ONE ${k} close
  !insertmacro ONE ${k} stop
  !insertmacro ONE ${k} later
  !insertmacro ONE ${k} where
!macroend
!macro LEAVING k
  !insertmacro ONE ${k} leave
  !insertmacro ONE ${k} wipe
  !insertmacro ONE ${k} kept
  !insertmacro ONE ${k} gone
  !insertmacro ONE ${k} remove
  !insertmacro ONE ${k} close
  !insertmacro ONE ${k} keep
!macroend
!macro PX out n ; a length of the drawing, as large as it is on this screen
  IntOp ${out} ${n} * $K
  IntOp ${out} ${out} / 100
!macroend
!define PX "!insertmacro PX"

; Dress a button: number, picture, what it says (read aloud, and by the keyboard), left, width. It stays a real button; only its face is ours.
!macro KEY un id pic says x w
  Push "${w}"
  Push "${x}"
  Push "${says}"
  Push "${pic}"
  Push "${id}"
  Call ${un}Dress
!macroend

!macro WINDOW un names failed
; The largest set that Windows asks for and that fits on this screen.
Function ${un}Measure
  System::Call 'user32::GetDC(p 0) p .r0'
  System::Call 'gdi32::GetDeviceCaps(p r0, i 88) i .r1'
  System::Call 'user32::ReleaseDC(p 0, p r0)'
  IntOp $1 $1 * 100
  IntOp $1 $1 / 96
  System::Call '*(i 0, i 0, i 0, i 0) p .r2'
  System::Call 'user32::SystemParametersInfo(i 48, i 0, p r2, i 0)' ; what the taskbar leaves free
  System::Call '*$2(i .r3, i .r4, i .r5, i .r6)'
  System::Free $2
  IntOp $5 $5 - $3
  IntOp $6 $6 - $4
  StrCpy $K 200
  ${Do}
    ${PX} $7 760
    ${PX} $8 600
    ${If} $K <= $1
    ${AndIf} $7 <= $5
    ${AndIf} $8 <= $6
      ${ExitDo}
    ${EndIf}
    IntOp $K $K - 25
  ${LoopUntil} $K <= 100
  InitPluginsDir
  !insertmacro ART 100 ${names}
  !insertmacro ART 125 ${names}
  !insertmacro ART 150 ${names}
  !insertmacro ART 175 ${names}
  !insertmacro ART 200 ${names}
FunctionEnd
Function ${un}Frame
  Call ${un}Measure
  ${PX} $0 760
  ${PX} $1 540
  System::Call 'user32::GetWindowLong(p $HWNDPARENT, i -16) i .r2'
  System::Call '*(i 0, i 0, i r0, i r1) p .r3'
  System::Call 'user32::AdjustWindowRect(p r3, i r2, i 0)'
  System::Call '*$3(i .r4, i .r5, i .r6, i .r7)'
  IntOp $6 $6 - $4
  IntOp $7 $7 - $5
  System::Call 'user32::SystemParametersInfo(i 48, i 0, p r3, i 0)'
  System::Call '*$3(i .r4, i .r5, i .r8, i .r9)'
  System::Free $3
  IntOp $4 $4 + $8
  IntOp $4 $4 - $6
  IntOp $4 $4 / 2
  IntOp $5 $5 + $9
  IntOp $5 $5 - $7
  IntOp $5 $5 / 2
  System::Call 'user32::SetWindowPos(p $HWNDPARENT, p 0, i r4, i r5, i r6, i r7, i 0x14)'
  SetCtlColors $HWNDPARENT "" ${PAPER}
  ${PX} $1 440
  GetDlgItem $2 $HWNDPARENT 1018 ; where each page is laid
  System::Call 'user32::SetWindowPos(p r2, p 0, i 0, i 0, i r0, i r1, i 0x14)'
  ${For} $3 1028 1045 ; the lines and grey words of an ordinary installer
    GetDlgItem $2 $HWNDPARENT $3
    ShowWindow $2 ${SW_HIDE}
  ${Next}
  GetDlgItem $2 $HWNDPARENT 1256
  ShowWindow $2 ${SW_HIDE}
FunctionEnd
Function ${un}Dress
  Pop $0
  Pop $1
  Pop $2
  Pop $3
  Pop $4
  GetDlgItem $0 $HWNDPARENT $0
  Push 452
  Push 52
  Call ${un}Face
  ShowWindow $0 ${SW_SHOW}
  EnableWindow $0 1
FunctionEnd
; $0 the button, $1 picture, $2 words, $3 left, $4 width; on the stack: top, height. The system's own frame is four dots wide and is cut away.
Function ${un}Face
  Pop $6
  Pop $5
  ${PX} $3 $3
  ${PX} $4 $4
  ${PX} $5 $5
  ${PX} $6 $6
  System::Call 'uxtheme::SetWindowTheme(p r0, w " ", w " ")'
  System::Call 'user32::GetWindowLong(p r0, i -16) i .r7'
  IntOp $7 $7 | 0x4008080 ; a picture, flat, and minding its own edge (WS_CLIPSIBLINGS)
  System::Call 'user32::SetWindowLong(p r0, i -16, i r7)'
  SendMessage $0 ${WM_SETTEXT} 0 "STR:$2"
  System::Call 'user32::LoadImage(p 0, t "$PLUGINSDIR\$1.bmp", i 0, i 0, i 0, i 0x10) p .r7'
  SendMessage $0 ${BM_SETIMAGE} 0 $7 $7
  ${If} $7 P<> 0
    System::Call 'gdi32::DeleteObject(p r7)' ; the face it had before
  ${EndIf}
  IntOp $7 $4 + 4
  IntOp $8 $6 + 4
  System::Call 'gdi32::CreateRectRgn(i 4, i 4, i r7, i r8) p .r9'
  System::Call 'user32::SetWindowRgn(p r0, p r9, i 1)'
  IntOp $3 $3 - 4
  IntOp $5 $5 - 4
  IntOp $4 $4 + 8
  IntOp $6 $6 + 8
  System::Call 'user32::SetWindowPos(p r0, p 0, i r3, i r5, i r4, i r6, i 0x14)'
FunctionEnd
Function ${un}Hide ; number on the stack
  Pop $0
  GetDlgItem $0 $HWNDPARENT $0
  ShowWindow $0 ${SW_HIDE}
FunctionEnd
; Lay a picture (its name on the stack) under everything on the page $D.
Function ${un}Paint
  Pop $1
  ${PX} $3 760
  ${PX} $4 440
  ${If} $PIC = 0
    System::Call 'user32::CreateWindowEx(i 0, t "STATIC", t "", i 0x5400000E, i 0, i 0, i r3, i r4, p $D, p 0, p 0, p 0) p .s' ; child, visible, keeps off its neighbours, a picture
    Pop $PIC
  ${EndIf}
  System::Call 'user32::LoadImage(p 0, t "$PLUGINSDIR\$1.bmp", i 0, i 0, i 0, i 0x10) p .r2'
  SendMessage $PIC ${STM_SETIMAGE} 0 $2 $2
  ${If} $2 P<> 0
    System::Call 'gdi32::DeleteObject(p r2)'
  ${EndIf}
  System::Call 'user32::SetWindowPos(p $PIC, p 1, i 0, i 0, i r3, i r4, i 0x10)'
FunctionEnd
Function ${un}Sheet ; a page with nothing on it but its picture (name on the stack)
  StrCpy $PIC 0
  nsDialogs::Create 1018
  Pop $D
  Call ${un}Paint
FunctionEnd
; The crossing itself: the picture, and one bar along the foot of the words. Nothing can be pressed while files are being laid down.
Function ${un}Cross
  Pop $9
  FindWindow $D "#32770" "" $HWNDPARENT
  ${PX} $3 760
  ${PX} $4 440
  System::Call 'user32::SetWindowPos(p $D, p 0, i 0, i 0, i r3, i r4, i 0x14)'
  SetCtlColors $D "" ${PAPER}
  GetDlgItem $0 $D 1004
  System::Call 'user32::GetWindow(p $D, i 5) p .r2' ; everything else an ordinary installer shows here
  ${DoWhile} $2 P<> 0
    ${If} $2 P<> $0
      ShowWindow $2 ${SW_HIDE}
    ${EndIf}
    System::Call 'user32::GetWindow(p r2, i 2) p .r2'
  ${Loop}
  System::Call 'uxtheme::SetWindowTheme(p r0, w " ", w " ")'
  System::Call 'user32::SetWindowLong(p r0, i -20, i 0)' ; no sunken frame
  ; The game is one file, and an installer only counts files: the bar would stand still all the way. So it says that it is busy, not how far it is.
  System::Call 'user32::GetWindowLong(p r0, i -16) i .r2'
  IntOp $2 $2 | 0x8
  System::Call 'user32::SetWindowLong(p r0, i -16, i r2)'
  SendMessage $0 0x40A 1 30
  SendMessage $0 0x409 0 0x3A70E2  ; the part that is done, in the tiger's orange (blue, green, red)
  SendMessage $0 0x2001 0 0xB0D0E2 ; the part that is not
  ${PX} $3 36
  ${PX} $5 418
  ${PX} $4 688
  ${PX} $6 12
  IntOp $7 $4 + 1
  IntOp $8 $6 + 1
  System::Call 'gdi32::CreateRoundRectRgn(i 0, i 0, i r7, i r8, i r6, i r6) p .r2'
  System::Call 'user32::SetWindowRgn(p r0, p r2, i 1)'
  System::Call 'user32::SetWindowPos(p r0, p 0, i r3, i r5, i r4, i r6, i 0x14)'
  StrCpy $PIC 0
  Push $9
  Call ${un}Paint
  Push 1
  Call ${un}Hide
  Push 2
  Call ${un}Hide
  Push 3
  Call ${un}Hide
FunctionEnd
; It did not work out: say so on the page itself, and leave one button to close.
Function ${un}Stuck
  ${IfNot} ${Silent}
    GetDlgItem $0 $D 1004
    ShowWindow $0 ${SW_HIDE}
    Push "${failed}"
    Call ${un}Paint
    StrCpy $BACK 1
    !insertmacro KEY "${un}" 2 "close" "닫기" 516 208
  ${EndIf}
FunctionEnd
!macroend
!insertmacro WINDOW "" COMING "stuck"
!insertmacro WINDOW "un." LEAVING "kept"

Function .onGUIInit
  Call Frame
FunctionEnd
Function un.onGUIInit
  Call un.Frame
FunctionEnd

; ---- the three pages
Function Quay
  StrCpy $OLD 0
  ${If} ${FileExists} "$INSTDIR\Bumtadew2.exe"
    StrCpy $OLD 1
  ${EndIf}
  ${If} $OLD = 1
    Push "renew"
    Call Sheet
    !insertmacro KEY "" 1 "change" "새 판으로 바꾸기" 516 208
  ${Else}
    Push "hello"
    Call Sheet
    !insertmacro KEY "" 1 "install" "설치하기" 516 208
    nsDialogs::CreateControl BUTTON ${DEFAULT_STYLES}|${WS_TABSTOP} 0 0 0 10 10 ""
    Pop $0
    ${NSD_OnClick} $0 Elsewhere
    StrCpy $1 "where"
    StrCpy $2 "설치할 곳 바꾸기"
    StrCpy $3 36
    StrCpy $4 132
    Push 411
    Push 24
    Call Face
    ${NSD_CreateLabel} 0 0 10 10 ""
    Pop $WHERE
    SetCtlColors $WHERE 0x5F5346 ${PAPER}
    CreateFont $0 "맑은 고딕" 9
    SendMessage $WHERE ${WM_SETFONT} $0 1
    ${NSD_AddStyle} $WHERE 0x8000 ; a path too long for its line is shortened in the middle
    ${PX} $3 180
    ${PX} $4 544
    ${PX} $5 413
    ${PX} $6 20
    System::Call 'user32::SetWindowPos(p $WHERE, p 0, i r3, i r5, i r4, i r6, i 0x14)'
    System::Call 'user32::SetWindowPos(p $PIC, p 1, i 0, i 0, i 0, i 0, i 0x13)'
    ShowWindow $WHERE ${SW_HIDE} ; only shown once it has been changed
  ${EndIf}
  !insertmacro KEY "" 2 "stop" "그만두기" 372 132
  Push 3
  Call Hide
  GetDlgItem $0 $HWNDPARENT 1
  System::Call 'user32::SetFocus(p r0)'
  nsDialogs::Show
FunctionEnd
; Somewhere else. Always a folder of its own, and only one that can be written in and has the room.
Function Elsewhere
  Pop $0
  nsDialogs::SelectFolderDialog "게임을 놓을 곳을 골라 주세요" "$LOCALAPPDATA"
  Pop $0
  ${If} $0 == error
    Return
  ${EndIf}
  ${GetFileName} $0 $1
  ${If} $1 != "Bumtadew2"
    StrCpy $1 $0 1 -1
    ${If} $1 == "\"
      StrCpy $0 $0 -1
    ${EndIf}
    StrCpy $0 "$0\Bumtadew2"
  ${EndIf}
  ; try it, and leave nothing behind
  StrCpy $2 0
  ${IfNot} ${FileExists} "$0\*.*"
    StrCpy $2 1
  ${EndIf}
  ClearErrors
  CreateDirectory $0
  GetTempFileName $1 $0
  ${If} ${Errors}
    MessageBox MB_OK|MB_ICONINFORMATION "그곳에는 놓을 수 없어요. 다른 곳을 골라 주세요."
    Return
  ${EndIf}
  Delete $1
  ${If} $2 = 1
    RMDir $0
  ${EndIf}
  ${GetRoot} $0 $3
  ${DriveSpace} "$3\" "/D=F /S=M" $3
  SectionGetSize 0 $4
  IntOp $4 $4 / 1024
  ${If} $3 <= $4
    MessageBox MB_OK|MB_ICONINFORMATION "그곳에는 자리가 모자라요. $4MB가 필요하고 $3MB가 남아 있어요."
    Return
  ${EndIf}
  StrCpy $INSTDIR $0
  SendMessage $WHERE ${WM_SETTEXT} 0 "STR:$INSTDIR"
  ShowWindow $WHERE ${SW_SHOW}
FunctionEnd
Function Sea
  Push "going"
  Call Cross
FunctionEnd
Function Island
  StrCpy $BACK 1
  ${If} $OLD = 1
    Push "again"
  ${Else}
    Push "there"
  ${EndIf}
  Call Sheet
  !insertmacro KEY "" 1 "play" "섬으로 가기" 516 208
  !insertmacro KEY "" 2 "later" "나중에 켜기" 372 132
  Push 3
  Call Hide
  GetDlgItem $0 $HWNDPARENT 1
  System::Call 'user32::SetFocus(p r0)'
  nsDialogs::Show
FunctionEnd
Function Ashore
  SetOutPath "$INSTDIR"
  Exec '"$INSTDIR\Bumtadew2.exe"'
FunctionEnd
Function .onUserAbort ; before the files nothing has been done yet, and after them all is done: nobody is asked twice
  ${If} $BACK = 1
    SetErrorLevel 0
  ${EndIf}
FunctionEnd

; ---- taking it away again
Function un.Ask
  Push "leave"
  Call un.Sheet
  !insertmacro KEY "un." 1 "remove" "지우기" 516 208
  !insertmacro KEY "un." 2 "keep" "그대로 두기" 372 132
  Push 3
  Call un.Hide
  GetDlgItem $0 $HWNDPARENT 2 ; Enter keeps it
  SendMessage $HWNDPARENT 0x401 2 0
  System::Call 'user32::SetFocus(p r0)'
  nsDialogs::Show
FunctionEnd
Function un.Night
  Push "wipe"
  Call un.Cross
FunctionEnd
Function un.Gone
  Push "gone"
  Call un.Sheet
  !insertmacro KEY "un." 1 "close" "닫기" 516 208
  Push 2
  Call un.Hide
  Push 3
  Call un.Hide
  GetDlgItem $0 $HWNDPARENT 1
  SendMessage $HWNDPARENT 0x401 1 0
  System::Call 'user32::SetFocus(p r0)'
  nsDialogs::Show
FunctionEnd

; A game that is running cannot be changed: say so and wait, instead of leaving half of each.
!macro SHUT un
Function ${un}Shut
  again:
  IfFileExists "$INSTDIR\Bumtadew2.exe" 0 done
  ClearErrors
  FileOpen $0 "$INSTDIR\Bumtadew2.exe" a
  IfErrors 0 free
  MessageBox MB_RETRYCANCEL|MB_ICONINFORMATION "게임이 켜져 있어요. 게임을 끈 다음 다시 시도를 눌러 주세요." /SD IDCANCEL IDRETRY again
  Call ${un}Stuck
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
  Call Stuck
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
  SetAutoClose true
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
SectionEnd
