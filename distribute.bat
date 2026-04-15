@echo off
echo Building release APK...
call flutter build apk --release --no-tree-shake-icons

echo.
echo Uploading to Firebase App Distribution...
firebase appdistribution:distribute build\app\outputs\flutter-apk\app-release.apk ^
  --app 1:474430855043:android:036cc3697dfb775e6f08b6 ^
  --release-notes-file release_notes.txt ^
  --testers-file testers.txt

echo.
echo Done! Testers will receive an email notification.
pause
