# TCBR200-29 — pacote binário com CMake config

## Objetivo
`find_package(dextro-iot CONFIG COMPONENTS ota)` a partir de prefixo instalado
(tarball CPack), sem fonte da lib; uso por add_subdirectory igual.

## Passos
1. CMakeLists: install(TARGETS ... EXPORT dextro-iot-targets), EXPORT_NAME
   iot / iot-ota / mqttc / json, config + version (SameMinorVersion).
2. nlohmann embutido instalado (include/nlohmann) e exportado.
3. CPack TGZ + .sha256 (CPACK_PACKAGE_CHECKSUM).
4. scripts/pacote.sh [environment-setup].
5. tests/package/ + ctest (consumo; tarball sem .cpp; OTA=OFF -> mensagem).
6. Jenkinsfile, README.

## Decisões
- Versão: fica a 2.0.0 que já está no project() (a issue fala "0.x", mas a
  fonte única já diz 2.0.0; mudar a versão não é desta issue). O teste de
  consumo pede `${PROJECT_VERSION_MAJOR}.${PROJECT_VERSION_MINOR}`.
- Nomes `dextro::iot`/`dextro::iot-ota` pelo EXPORT_NAME (mesmo nome do alias
  do build por subdiretório), sem alvo de alias extra.
- MQTT-C: nenhum header público inclui <mqtt.h> (mqtt_link.hpp tem a struct
  própria; mqtt_session.hpp só faz forward declaration). Nada do MQTT-C a
  instalar além do .a; os PUBLIC do dextro_iot_mqttc (src/, -include do PAL)
  viram BUILD_INTERFACE para o export não carregar caminho do fonte.
- dextro_iot_warnings ligado por $<BUILD_INTERFACE:> (não vai ao export).
- libanl ligada pelo nome (`anl`), não pelo caminho absoluto do find_library
  (o caminho do sysroot do SDK não vale na máquina de quem consome).
- GoogleTest do FetchContent com INSTALL_GTEST OFF: não entra no prefixo.

## Bloqueio
- Container sem libcurl4-openssl-dev (sem headers da curl, sem root): não dá
  para validar com OTA=ON. Verificado só com OTA=OFF.
- dextroLib (dextro-infra, privado) não está acessível: não sei que gancho ela
  dá para um estágio depois do build.

## Estado (2ª rodada)
- libcurl de desenvolvimento: `.deb` da mesma versão extraído em /tmp
  (`curl` do pool deb.debian.org, `dpkg-deb -x`, refazer o link libcurl.so
  para o .so.4 do sistema, `export CMAKE_PREFIX_PATH=/tmp/curldev/root/usr`
  também no shell do ctest). Com OTA=ON: 212/212 no ctest (inclui
  dextro_iot_package compilando e linkando dextro::iot-ota);
  scripts/pacote.sh gera dextro-iot-cpp-lib-2.0.0-Linux-x86_64.tar.gz, com
  0 .cpp e src/, e o sha256 confere; consumidor contra o tarball extraído
  compila.
- Jenkinsfile continua sem o estágio: dextroLib inacessível (pergunta ao Marcos).

## Estado (fim da 1ª rodada)
- Feito e commitado: passos 1–5 e README. Rule em .claude/rules/alvo-exportado.md.
- Verificado com OTA=OFF: 156/156 no ctest (inclui dextro_iot_package, que
  confere a falha clara do `COMPONENTS ota`); consumidor fora da árvore com
  dextro::iot compila, linka e roda; find_package 3.0 recusado.
- Falta: rodar com OTA=ON (container com libcurl4-openssl-dev) e o estágio de
  pacote no Jenkinsfile (depende do gancho que a dextroLib oferece: o estágio
  roda `scripts/pacote.sh` [+ "${SDK_ENV_SETUP:-}"], pula com aviso sem SDK, e
  arquiva `build-pacote*/*.tar.gz, build-pacote*/*.tar.gz.sha256`).
