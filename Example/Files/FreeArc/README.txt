Runtime files for the stock Inno Setup demo.

Required:
  unarc.dll   x64 FreeArc-C decoder DLL

For archives compressed with the SREP external compressor:
  arc.ini     SREP external compressor registration (already in this folder)
  srep64.exe  64-bit SREP executable

The same SREP configuration is in SimpleCompression/arc.ini.
The SimpleCompression batch script creates data1.arc (without SREP),
data2.arc (SREP + LZMA), and data3.arc (folder-path test, without SREP).

Binary files unarc.dll and srep64.exe are not included in this repository.
