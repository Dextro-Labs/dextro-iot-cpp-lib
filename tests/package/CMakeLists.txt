# Quem consome a dextro-iot como pacote binário (o agentd do thin client): só
# o prefixo instalado, sem o fonte. Rodado pelo ctest (consumo.cmake).
cmake_minimum_required(VERSION 3.16)
project(dextro-iot-consumo LANGUAGES CXX)

set(DEXTRO_IOT_VERSAO "2.0" CACHE STRING "Versão pedida ao find_package")

find_package(dextro-iot ${DEXTRO_IOT_VERSAO} CONFIG REQUIRED COMPONENTS ota)

add_executable(consumo main.cpp)
target_compile_features(consumo PRIVATE cxx_std_17)
target_link_libraries(consumo PRIVATE dextro::iot-ota)
