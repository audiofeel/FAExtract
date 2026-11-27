# SimpleCompression

Набор для создания тестовых архивов FAExtract. Скрипт создаёт архивы FreeArc из локального тестового дерева, чтобы их можно было сразу использовать с `Example/FAExtract.Demo.iss`.

## Файлы

- `MakeTestArchives.bat` — интерактивное создание архивов.
- `arc.ini` — регистрация внешнего компрессора SREP для FreeArc / FreeArc-C.
- `Tools/arc.exe` — сюда положить x64 `arc.exe` из используемой сборки FreeArc-C.
- `Tools/srep64.exe` — сюда положить 64-разрядный SREP, необходимый только для режима SREP.
- `Input/` — тестовые данные. Если каталогов/файлов нет, BAT создаёт небольшой набор автоматически.
- `Output/` — созданные архивы.

Бинарные файлы `arc.exe` и `srep64.exe` в репозиторий не добавляются.

## Что создаётся

При выборе пункта **1** BAT создаёт:

| Архив | Режим | Назначение |
|---|---|---|
| `data1.arc` | `-m5`, без SREP | Обычная проверка очереди FAExtract |
| `data2.arc` | `srep+lzma` | Проверка внешнего SREP-компрессора |
| `data3.arc` | `-m5`, только каталог `data` | Проверка выборочной распаковки через `AddArchiveFolder` |

Архивы создаются в `Output`. Перед повторной сборкой BAT удаляет старый архив с тем же именем, чтобы `arc a` не добавлял новые данные к предыдущему тестовому архиву. Для теста `AddArchiveFolder` в `data3.arc` сохраняется путь:

```text
data\lang\eng\messages.ini
data\lang\eng\subfolder\help.txt
data\lang\rus\messages.ini
```

Поэтому для выборочного извлечения английской локализации используй:

```pascal
Extractor.AddArchiveFolder(
  ExpandConstant('{src}\data3.arc'),
  PasswordValue,
  'data\lang\eng');
```

## Подготовка

1. Скопируй Win64 `arc.exe` из используемой сборки FreeArc-C в `Tools`.
2. Для режима SREP положи 64-разрядный `srep64.exe` в тот же каталог `Tools`.
3. Запусти `MakeTestArchives.bat`.
4. Выбери пункт **1**, чтобы создать все три архива, или отдельный режим из меню.

Если `arc.exe` уже доступен через `PATH`, BAT может использовать его оттуда, но `srep64.exe` по умолчанию ожидается в `Tools`.

## Подключение SREP при распаковке через FAExtract

Для распаковки `data2.arc` недостаточно одного архива. Рядом с `unarc.dll` в runtime-каталоге FAExtract должны находиться:

- `arc.ini` с секцией `[External compressor:srep]`;
- `srep64.exe`.

Скопируй `SimpleCompression/arc.ini` в `Example/Files/FreeArc/arc.ini`, а тот же `srep64.exe` — в `Example/Files/FreeArc/srep64.exe`. Именно эти файлы тестовый Inno Setup извлекает в `{tmp}` рядом с `FAExtract.dll` и `unarc.dll`.

Режим без SREP не требует наличия `srep64.exe`.

## Важное про пути

BAT запускает FreeArc из каталога `Input`, поэтому исходные маски задаются относительно существующего рабочего каталога. Для `data3.arc` передаётся каталог `data` целиком с рекурсивным обходом; `-ep1` намеренно не используется, чтобы префикс `data\` сохранился в архиве. Это соответствует строке `FolderInArchive = 'data\lang\eng'`.
