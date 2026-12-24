; The classic setup window: language, welcome, terms, folder, installing, finish.
; electron-builder puts these macros into its own script; everything not written here is its standard page and text.
ManifestDPIAware true
; "D:\" may be written as it is: electron-builder adds the program's own folder
AllowRootDirInstall true
!define MUI_ABORTWARNING

!macro customHeader
  ; all five languages are offered, also on a computer set up for another alphabet
  !define MUI_LANGDLL_ALLLANGUAGES
  !define MUI_LANGDLL_WINDOWTITLE "RERUN STUDIO"
  !define MUI_LANGDLL_INFO "Choose your language"

  ; 1033 English, 1030 Danish, 1031 German, 1036 French, 3082 Spanish
  LangString rsLang 1033 "en"
  LangString rsLang 1030 "da"
  LangString rsLang 1031 "de"
  LangString rsLang 1036 "fr"
  LangString rsLang 3082 "es"
  LangString rsWelcome 1033 "This wizard puts RERUN STUDIO on your computer. You choose the folder yourself, and it only takes a moment.$\r$\n$\r$\n$_CLICK"
  LangString rsWelcome 1030 "Denne guide lægger RERUN STUDIO på din computer. Du vælger selv mappen, og det tager kun et øjeblik.$\r$\n$\r$\n$_CLICK"
  LangString rsWelcome 1031 "Dieser Assistent installiert RERUN STUDIO auf Ihrem Computer. Das Verzeichnis wählen Sie selbst, und es dauert nur einen Moment.$\r$\n$\r$\n$_CLICK"
  LangString rsWelcome 1036 "Cet assistant installe RERUN STUDIO sur votre ordinateur. Vous choisissez vous-même le dossier, et cela ne prend qu’un instant.$\r$\n$\r$\n$_CLICK"
  LangString rsWelcome 3082 "Este asistente instala RERUN STUDIO en su ordenador. Usted elige la carpeta, y solo lleva un momento.$\r$\n$\r$\n$_CLICK"
  LangString rsDone 1033 "RERUN STUDIO is installed"
  LangString rsDone 1030 "RERUN STUDIO er installeret"
  LangString rsDone 1031 "RERUN STUDIO ist installiert"
  LangString rsDone 1036 "RERUN STUDIO est installé"
  LangString rsDone 3082 "RERUN STUDIO está instalado"
  LangString rsOpen 1033 "Open RERUN STUDIO now"
  LangString rsOpen 1030 "Åbn RERUN STUDIO nu"
  LangString rsOpen 1031 "RERUN STUDIO jetzt öffnen"
  LangString rsOpen 1036 "Ouvrir RERUN STUDIO maintenant"
  LangString rsOpen 3082 "Abrir RERUN STUDIO ahora"
  LangString rsDesktop 1033 "Put a shortcut on the desktop"
  LangString rsDesktop 1030 "Læg en genvej på skrivebordet"
  LangString rsDesktop 1031 "Verknüpfung auf dem Desktop erstellen"
  LangString rsDesktop 1036 "Créer un raccourci sur le bureau"
  LangString rsDesktop 3082 "Crear un acceso directo en el escritorio"
  LangString rsFolder 1033 "Choose another folder"
  LangString rsFolder 1030 "Vælg en anden mappe"
  LangString rsFolder 1031 "Anderes Verzeichnis wählen"
  LangString rsFolder 1036 "Choisissez un autre dossier"
  LangString rsFolder 3082 "Elija otra carpeta"
  LangString rsFolderText 1033 "Windows does not let you save files in this folder:$\r$\n$INSTDIR$\r$\n$\r$\nClick Back and choose another one."
  LangString rsFolderText 1030 "Windows lader dig ikke gemme filer i denne mappe:$\r$\n$INSTDIR$\r$\n$\r$\nKlik på Tilbage, og vælg en anden."
  LangString rsFolderText 1031 "Windows lässt Sie in diesem Verzeichnis keine Dateien speichern:$\r$\n$INSTDIR$\r$\n$\r$\nKlicken Sie auf Zurück und wählen Sie ein anderes."
  LangString rsFolderText 1036 "Windows ne vous permet pas d’enregistrer des fichiers dans ce dossier :$\r$\n$INSTDIR$\r$\n$\r$\nCliquez sur Précédent et choisissez-en un autre."
  LangString rsFolderText 3082 "Windows no le permite guardar archivos en esta carpeta:$\r$\n$INSTDIR$\r$\n$\r$\nPulse Atrás y elija otra."
  !ifndef BUILD_UNINSTALLER ; written by terms.mjs
  LicenseLangString rsTerms 1033 "${BUILD_RESOURCES_DIR}\terms_en.rtf"
  LicenseLangString rsTerms 1030 "${BUILD_RESOURCES_DIR}\terms_da.rtf"
  LicenseLangString rsTerms 1031 "${BUILD_RESOURCES_DIR}\terms_de.rtf"
  LicenseLangString rsTerms 1036 "${BUILD_RESOURCES_DIR}\terms_fr.rtf"
  LicenseLangString rsTerms 3082 "${BUILD_RESOURCES_DIR}\terms_es.rtf"
  !endif
!macroend

!macro customWelcomePage
  !define MUI_WELCOMEPAGE_TEXT "$(rsWelcome)"
  !insertmacro MUI_PAGE_WELCOME
  !define MUI_LICENSEPAGE_CHECKBOX
  !insertmacro MUI_PAGE_LICENSE "$(rsTerms)"
!macroend

; only for the person who installs: that needs no administrator, and no second window that asks for the language again
!macro customInstallMode
  StrCpy $isForceCurrentInstall "1"
!macroend

; without an administrator a folder such as C:\Program Files is closed. This page only shows up then, instead of an error halfway through.
!macro customPageAfterChangeDir
  Page custom folderPage
  Function folderPage
    Call instFilesPre
    CreateDirectory "$INSTDIR"
    ClearErrors
    GetTempFileName $0 "$INSTDIR"
    ${IfNot} ${Errors}
      Delete $0
      RMDir "$INSTDIR"
      Abort
    ${EndIf}
    !insertmacro MUI_HEADER_TEXT "$(rsFolder)" ""
    nsDialogs::Create 1018
    Pop $0
    ${NSD_CreateLabel} 0 0 100% 60u "$(rsFolderText)"
    Pop $0
    GetDlgItem $0 $HWNDPARENT 1
    EnableWindow $0 0
    nsDialogs::Show
  FunctionEnd
!macroend

; the language chosen here follows into the program, see main.js
!macro customInstall
  ${IfNot} ${Silent}
    CreateDirectory "$APPDATA\${PRODUCT_NAME}"
    FileOpen $0 "$APPDATA\${PRODUCT_NAME}\setup-lang" w
    FileWrite $0 "$(rsLang)"
    FileClose $0
  ${EndIf}
!macroend

!macro customFinishPage
  Function StartApp
    ${StdUtils.ExecShellAsUser} $0 "$launchLink" "open" ""
  FunctionEnd
  ; the lines electron-builder itself uses when it makes the shortcut without asking
  Function DesktopLink
    CreateShortCut "$newDesktopLink" "$appExe" "" "$appExe" 0 "" "" "${APP_DESCRIPTION}"
    WinShell::SetLnkAUMI "$newDesktopLink" "${APP_ID}"
    System::Call 'Shell32::SHChangeNotify(i 0x8000000, i 0, i 0, i 0)'
  FunctionEnd
  !define MUI_FINISHPAGE_TITLE "$(rsDone)"
  !define MUI_FINISHPAGE_RUN
  !define MUI_FINISHPAGE_RUN_TEXT "$(rsOpen)"
  !define MUI_FINISHPAGE_RUN_FUNCTION StartApp
  !define MUI_FINISHPAGE_SHOWREADME ""
  !define MUI_FINISHPAGE_SHOWREADME_TEXT "$(rsDesktop)"
  !define MUI_FINISHPAGE_SHOWREADME_FUNCTION DesktopLink
  !insertmacro MUI_PAGE_FINISH
!macroend

!macro customUnInstall
  ${IfNot} ${isKeepShortcuts}
    WinShell::UninstShortcut "$oldDesktopLink"
    Delete "$oldDesktopLink"
  ${EndIf}
!macroend
