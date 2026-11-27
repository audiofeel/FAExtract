FAExtract — пример для чистого Inno Setup

Этот каталог содержит демонстрационный установщик для Inno Setup 7.x, 64-bit. Интерфейс использует штатные страницы мастера и стандартные элементы Pascal Script: поле пароля, progress page, два TNewProgressBar и кнопки паузы/отмены. Сторонние библиотеки интерфейса не подключаются.

Прогресс передаётся напрямую через тот же вызов, что и в исходном проверенном скрипте:

    Code := Extractor.ExtractAll(OutputDir, @ExtractProgressCallback);

Таймер и периодический опрос GetProgress не используются. Callback вызывается самим FAExtract.ExtractAll; основной поток обрабатывает сообщения Windows внутри FAExtract.

## Подготовка файлов

Ожидаемая структура относительно корня проекта:

\`\`\`text
Win64/Release/FAExtract.dll
Example/FAExtract.Demo.iss
Example/FAExtract.Handle.iss
Example/Files/FreeArc/unarc.dll
Example/Files/FreeArc/arc.ini
Example/Files/FreeArc/srep64.exe    (только для архивов с SREP)
\`\`\`

FAExtract.Demo.iss по умолчанию берёт FAExtract.dll из \`../Win64/Release/FAExtract.dll\`. Если DLL собрана в другом каталоге или конфигурации, измени макрос FAExtractDllPath в начале ISS.

Положи x64 \`unarc.dll\` в \`Example/Files/FreeArc\`. Файл \`arc.ini\` с регистрацией внешнего SREP-компрессора уже находится в этом каталоге. Для распаковки архива, созданного с SREP, также положи туда \`srep64.exe\`.

Макрос \`UseSrep\` в начале ISS управляет включением SREP-архива в тест:

- \`#define UseSrep true\` — компиляция требует \`srep64.exe\`; в очередь добавляется \`data2.arc\`.
- \`#define UseSrep false\` — \`srep64.exe\` не включается, а \`data2.arc\` не добавляется в очередь. Для запуска нужны только \`data1.arc\` и \`data3.arc\`.

## Создание тестовых архивов

Используй BAT-генератор из каталога [SimpleCompression](../SimpleCompression/README.md). Пункт **1** создаёт три архива:

| Архив | Содержимое и метод | Что проверяет |
|---|---|---|
| \`data1.arc\` | Всё содержимое \`Input\`, FreeArc \`-m5\`, без SREP | Обычное добавление архива |
| \`data2.arc\` | Всё содержимое \`Input\`, \`srep+lzma\` | Распаковку с внешним SREP |
| \`data3.arc\` | Только каталог \`Input/data\`, без SREP | Выборочную распаковку через \`AddArchiveFolder\` |

BAT не очищает и не переименовывает \`Input\`. Он добавляет только отсутствующие демонстрационные файлы, не перезаписывая уже существующие. Перед повторным созданием удаляется только соответствующий старый архив в \`Output\`.

После создания скопируй \`SimpleCompression/Output/data1.arc\` и \`data3.arc\` рядом с собранным Setup.exe. При \`UseSrep=true\` дополнительно скопируй \`data2.arc\`. Архивы не встраиваются в установщик и не копируются в \`{tmp}\`.

В \`data3.arc\` сохраняется путь:

\`\`\`text
data\\lang\\eng\\messages.ini
data\\lang\\eng\\subfolder\\help.txt
data\\lang\\rus\\messages.ini
\`\`\`

Поэтому третий архив в демо добавляется так:

\`\`\`pascal
Extractor.AddArchiveFolder(
  ExpandConstant('{src}\\data3.arc'),
  PasswordValue,
  'data\\lang\\eng');
\`\`\`

Это тестирует выбор только \`data\\lang\\eng\`, а не полную распаковку \`data3.arc\`.

## Запуск

1. Собери проект FAExtract под Win64 / Release.
2. Подготовь runtime-файлы в \`Example/Files/FreeArc\`.
3. Создай архивы через \`SimpleCompression/MakeTestArchives.bat\`.
4. Скопируй требуемые архивы из \`SimpleCompression/Output\` рядом с Setup.exe.
5. Открой FAExtract.Demo.iss в Inno Setup 7.x и скомпилируй его.
6. Запусти Setup, введи пароль архивов (или оставь поле пустым) и нажми Далее.

Результат тестовой распаковки создаётся в \`{tmp}/FAExtract_Output\`.

## Поведение текущей реализации FAExtract

- Всегда добавляются \`data1.arc\` и выборочная папка \`data\\lang\\eng\` из \`data3.arc\`; \`data2.arc\` добавляется только при \`UseSrep=true\`.
- Введённый пароль передаётся каждому добавленному архиву.
- Ответ на событие \`password?\` внутри FAExtract — \`n\`: интерактивный повторный запрос пароля не показывается.
- Ответ на событие \`overwrite?\` — \`y\`: существующие файлы перезаписываются.
- \`unarc.dll\`, \`arc.ini\` и (при \`UseSrep=true\`) внешний кодек извлекаются в \`{tmp}\` до создания объекта FAExtract. FAExtract загружает \`unarc.dll\` из каталога своей DLL, поэтому эти файлы оказываются рядом.
- Кнопки паузы и отмены вызывают методы Pause, Resume и Cancel интерфейса FFAExtract.

FAExtract.Handle.iss содержит объявления интерфейса, структур и констант. Его можно подключать из других скриптов через \`#include\` внутри секции [Code].
