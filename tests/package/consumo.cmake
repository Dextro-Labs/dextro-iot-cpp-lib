# O teste do pacote, rodado pelo ctest a partir do build da lib:
#   1. cmake --install num prefixo vazio e o projeto de tests/package contra
#      ele (CMAKE_PREFIX_PATH), sem o fonte da lib;
#   2. o tarball do CPack sem nenhum .cpp e sem src/.
# Com DEXTRO_IOT_WITH_OTA=OFF, o passo 1 tem que falhar no find_package com a
# mensagem do componente ota.
#
#   cmake -DBUILD_DIR=... -DSOURCE_DIR=... -DWORK_DIR=... -DVERSAO=x.y
#         -DWITH_OTA=ON|OFF -DGENERATOR=... -P consumo.cmake
foreach(var BUILD_DIR SOURCE_DIR WORK_DIR VERSAO WITH_OTA GENERATOR)
    if(NOT DEFINED ${var})
        message(FATAL_ERROR "consumo.cmake: falta -D${var}")
    endif()
endforeach()

function(run)
    execute_process(COMMAND ${ARGN} RESULT_VARIABLE rc OUTPUT_VARIABLE out ERROR_VARIABLE err)
    set(run_rc ${rc} PARENT_SCOPE)
    set(run_out "${out}${err}" PARENT_SCOPE)
endfunction()

file(REMOVE_RECURSE ${WORK_DIR})
set(prefix ${WORK_DIR}/prefix)
file(MAKE_DIRECTORY ${prefix})

run(${CMAKE_COMMAND} --install ${BUILD_DIR} --prefix ${prefix})
if(NOT run_rc EQUAL 0)
    message(FATAL_ERROR "cmake --install falhou:\n${run_out}")
endif()

file(GLOB_RECURSE fontes RELATIVE ${prefix} ${prefix}/*.cpp ${prefix}/*.c)
if(fontes)
    message(FATAL_ERROR "o prefixo instalado tem fonte: ${fontes}")
endif()

run(${CMAKE_COMMAND} -S ${SOURCE_DIR}/tests/package -B ${WORK_DIR}/build -G ${GENERATOR}
    -DCMAKE_PREFIX_PATH=${prefix} -DDEXTRO_IOT_VERSAO=${VERSAO})
if(WITH_OTA)
    if(NOT run_rc EQUAL 0)
        message(FATAL_ERROR "o projeto de consumo não configurou:\n${run_out}")
    endif()
    run(${CMAKE_COMMAND} --build ${WORK_DIR}/build -j2)
    if(NOT run_rc EQUAL 0)
        message(FATAL_ERROR "o projeto de consumo não compilou/linkou:\n${run_out}")
    endif()
else()
    if(run_rc EQUAL 0)
        message(FATAL_ERROR "find_package(... COMPONENTS ota) passou numa lib sem OTA")
    endif()
    if(NOT run_out MATCHES "DEXTRO_IOT_WITH_OTA=OFF")
        message(FATAL_ERROR "a falha do componente ota não diz o porquê:\n${run_out}")
    endif()
endif()

# O tarball: o mesmo que o scripts/pacote.sh gera, num diretório à parte.
run(cpack --config ${BUILD_DIR}/CPackConfig.cmake -B ${WORK_DIR}/pacote)
if(NOT run_rc EQUAL 0)
    message(FATAL_ERROR "cpack falhou:\n${run_out}")
endif()
file(GLOB tarball ${WORK_DIR}/pacote/*.tar.gz)
list(LENGTH tarball n)
if(NOT n EQUAL 1)
    message(FATAL_ERROR "esperava um tarball em ${WORK_DIR}/pacote, achei: ${tarball}")
endif()
if(NOT EXISTS ${tarball}.sha256)
    message(FATAL_ERROR "falta o ${tarball}.sha256")
endif()
run(${CMAKE_COMMAND} -E tar tzf ${tarball})
if(NOT run_rc EQUAL 0)
    message(FATAL_ERROR "tar tzf falhou:\n${run_out}")
endif()
string(REPLACE "\n" ";" entradas "${run_out}")
foreach(e IN LISTS entradas)
    if(e MATCHES "\\.(cpp|c)$" OR e MATCHES "(^|/)src(/|$)")
        message(FATAL_ERROR "o tarball tem fonte: ${e}")
    endif()
endforeach()
foreach(esperado include/dextro-iot/iot_client.hpp lib/cmake/dextro-iot/dextro-iotConfig.cmake)
    if(NOT run_out MATCHES "${esperado}")
        message(FATAL_ERROR "o tarball não tem ${esperado}:\n${run_out}")
    endif()
endforeach()
message(STATUS "pacote ok: ${tarball}")
