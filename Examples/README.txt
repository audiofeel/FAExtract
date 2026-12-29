FAExtract-Demo — два зашифрованных архива

Структура примера:
  FAExtract-Demo.iss             — демонстрационный установщик Inno Setup;
  Modules\FAExtractHandle.iss   — объявления интерфейса FAExtract;
  Modules\FAExtract.Manifest.iss — учёт распакованных файлов для деинсталляции;
  ..\Win64\Release\FAExtract.dll — DLL, собранная из корневого проекта;
  Unpack\unarc.dll             — движок FreeArc-C для демонстрации;
  MakeDemoArchive\             — генератор тестовых архивов и arc.exe.

Сборка DLL
----------

Перед компиляцией FAExtract-Demo.iss необходимо собрать актуальную DLL:

1. Откройте FAExtract.dproj в RAD Studio 13.2 Florence.
2. Выберите платформу Win64 и конфигурацию Release.
3. Выполните Build.
4. Убедитесь, что файл Win64\Release\FAExtract.dll создан.

FAExtract-Demo.iss использует именно эту DLL. Старый бинарный файл
Examples\Modules\FAExtract.dll в демонстрационном установщике не используется.

Создание архивов
----------------

1. В каталоге MakeDemoArchive уже находится Win64 arc.exe из FreeArc-C.
   Генератор автоматически ищет arc.exe рядом с собой, затем в каталогах
   build\win64 и modern. Если нужно использовать другой файл, передайте
   его путь через параметр -ArcExe:

   .\Examples\MakeDemoArchive\MakeDemoArchive.ps1 -ArcExe "D:\FreeArc-C\build\win64\arc.exe"

2. Для генерации архивов сразу в каталог вывода установщика выполните
   команду из корня репозитория:

   .\Examples\MakeDemoArchive\MakeDemoArchive.ps1 -OutputDirectory "..\Output"

   Относительный OutputDirectory считается от каталога самого скрипта.
   Поэтому команда создаст архивы в Examples\Output — там же, где
   FAExtract-Demo.iss задаёт OutputDir=Output для собранного Setup.exe.

   Без параметра -OutputDirectory генератор создаёт папку Output рядом
   с MakeDemoArchive.ps1: Examples\MakeDemoArchive\Output. В этом случае
   перенесите готовые архивы в каталог с Setup.exe либо укажите нужный
   путь параметром -OutputDirectory.

3. По умолчанию будут созданы:

     data1.bin
     data2.bin

   Общий распакованный объём — 3 GiB, по 1.5 GiB на архив;
   всего 256 файлов, распределённых между двумя архивами.

4. FreeArc-C автоматически добавляет к переданному имени расширение .arc.
   Поэтому сначала появляются data1.bin.arc и data2.bin.arc. После
   успешного создания генератор переименовывает их в data1.bin и data2.bin.
   Именно эти имена указаны в FAExtract-Demo.iss.

5. Скомпилируйте FAExtract-Demo.iss. Оба архива должны лежать рядом
   с собранным FAExtract-Demo.exe: установщик ищет их через {src}.

Оба архива используют шифрование -hp и один пароль: test123.
Он задан в генераторе и в FAExtract-Demo.iss через #define Password.

Для повторной генерации с заменой имеющихся архивов используйте:

  .\Examples\MakeDemoArchive\MakeDemoArchive.ps1 -OutputDirectory "..\Output" -Force

По умолчанию генератор создаёт 3 GiB распакованных данных и использует
256 файлов. Размер набора, число файлов и количество потоков можно
изменить параметрами -SizeGB, -FileCount и -Threads. Параметр -NoPause
отключает ожидание Enter в конце скрипта. Резервный запуск через
Run-MakeDemoArchive.cmd использует каталог Output рядом с самим скриптом.
