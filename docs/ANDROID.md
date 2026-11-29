# 안드로이드 APK 만들기 (PC에서)

클라우드에는 안드로이드 SDK가 없어 APK는 PC에서 만든다. 내보내기 설정 "Android"는 `export_presets.cfg`에 있다(arm64, Gradle 안 씀, 세로).

1. Godot 4.6.1 에디터: **편집기 → 내보내기 템플릿 관리 → 다운로드 및 설치**.
2. JDK 17과 Android SDK(명령줄 도구, `platform-tools`, `build-tools`)를 깐다. Android Studio를 깔면 같이 들어온다.
3. **편집기 → 편집기 설정 → 내보내기 → Android**: Java SDK 경로, Android SDK 경로. 디버그 키스토어가 비어 있으면 Godot이 만든다.
4. **프로젝트 → 내보내기 → Android → 프로젝트 내보내기**(디버그로 내보내면 서명이 쉽다) → `build/android/gachashop.apk`.
5. 폰에 APK를 옮겨 설치한다(출처를 알 수 없는 앱 허용).

웹판은 내보낸 뒤 `python3 tools/web_cachebust.py build/web <커밋>`로 게임 파일 주소에 판 번호를 붙여(폰 브라우저가 예전 index.pck를 다시 쓰지 않게) `gh-pages` 가지에 올린다. 웹판은 `gh-pages` 가지에 있고 https://razer-rgxx.github.io/Gachashop/ 에서 돈다(Settings → Pages → gh-pages).
