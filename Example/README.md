FAExtract — пример для чистого Inno Setup

Этот каталог содержит демонстрационный установщик для Inno Setup 7.x, 64-bit. Интерфейс использует штатные страницы мастера и стандартные элементы Pascal Script: поле пароля, progress page, два TNewProgressBar и кнопки паузы/отмены. Сторонние библиотеки интерфейса не подключаются.

Прогресс передаётся напрямую через тот же вызов, что и в исходном проверенном скрипте:

    Code := Extractor.ExtractAll(OutputDir, @ExtractProgressCallback);

Таймер и периодический опрос GetProgress не используются. Callback вызывается самим FAExtract.ExtractAll; основной поток обрабатывает сообщения Windows внутри FAExtract.

Подготовка файлов

Ожидаемая структура относительно корня проекта:

  Win64/Release/FAExtract.dll
  Example/FAExtract.Demo.iss
  Example/FAExtract.Handle.iss
  Example/Files/FreeArc/unarc.dll
  Example/Files/FreeArc/arc.ini
  Example/Files/FreeArc/srep64.exe

FAExtract.Demo.iss по умолчанию берёт FAExtract.dll из ../Win64/Release/FAExtract.dll. Если DLL собрана в другом каталоге или конфигурации, измените макрос FAExtractDllPath в начале ISS.

Поместите x64 unarc.dll, arc.ini и srep64.exe в Example/Files/FreeArc. Файлы должны соответствовать используемой сборке FreeArc-C и конфигурации arc.ini. Если конфигурация не использует srep64.exe, удалите его строку из [Files] и вызов ExtractTemporaryFile из ISS.

Запуск

1. Соберите проект FAExtract под Win64 / Release.
2. Подготовьте runtime-файлы FreeArc в Example/Files/FreeArc.
3. Положите data1.arc, data2.arc и data3.arc рядом с собранным Setup.exe.
4. Откройте FAExtract.Demo.iss в Inno Setup 7.x и скомпилируйте его.
5. Запустите Setup, введите пароль архивов (или оставьте поле пустым) и нажмите Далее.

Архивы читаются напрямую из каталога, содержащего Setup.exe. Они не встраиваются в установщик и не копируются в {tmp}. Результат тестовой распаковки создаётся в {tmp}/FAExtract_Output.

Поведение текущей реализации FAExtract

- Очередь состоит из трёх архивов data1.arc, data2.arc и data3.arc; имена можно изменить макросами Archive1, Archive2 и Archive3 в начале ISS.
- Введённый пароль передаётся каждому архиву.
- Ответ на событие password? внутри FAExtract — n: интерактивный повторный запрос пароля не показывается.
- Ответ на событие overwrite? — y: существующие файлы перезаписываются.
- unarc.dll, arc.ini и внешний кодек извлекаются в {tmp} до создания объекта FAExtract. FAExtract загружает unarc.dll из каталога своей DLL, поэтому эти файлы оказываются рядом.
- Кнопки паузы и отмены вызывают методы Pause, Resume и Cancel интерфейса FFAExtract.

FAExtract.Handle.iss содержит объявления интерфейса, структур и констант. Его можно подключать из других скриптов через #include внутри секции [Code].
