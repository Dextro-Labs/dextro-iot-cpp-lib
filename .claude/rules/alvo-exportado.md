---
paths:
  - CMakeLists.txt
  - cmake/**
---
# Alvo exportado não leva caminho do fonte nem do sysroot

A lib é instalada como pacote (`find_package(dextro-iot CONFIG)`), e as libs
são estáticas: até o que é `PRIVATE` vai para o `dextro-iot-targets.cmake`
como `$<LINK_ONLY:...>`.

- Include, define ou `-include` que aponta para `src/` ou `external/` entra
  como `$<BUILD_INTERFACE:...>` (o `install(EXPORT)` recusa caminho do fonte).
- Alvo só de build (`dextro_iot_warnings`) é ligado por
  `$<BUILD_INTERFACE:alvo>`; senão precisa entrar no export.
- Lib do sistema pelo nome (`anl`), não pelo caminho do `find_library`: o
  caminho do sysroot do SDK não existe em quem consome.
- Dependência nova de link = `find_dependency` em
  `cmake/dextro-iotConfig.cmake.in`.
- O ctest `dextro_iot_package` pega a regressão (instala e consome).
