#!/usr/bin/env bash
# O pacote binário da dextro-iot-cpp-lib (lib/, include/, lib/cmake/dextro-iot/,
# sem fonte, com o OTA ligado) e o .sha256 ao lado, em build-pacote*/.
#
#   scripts/pacote.sh                                   pacote do host
#   scripts/pacote.sh <sdk>/environment-setup-<alvo>    pacote da arquitetura do
#                                                       SDK Yocto (a placa do
#                                                       thin client)
#
# O nome sai do CMake: dextro-iot-cpp-lib-<versão>-<sistema>-<processador>.tar.gz.
set -euo pipefail

raiz=$(cd "$(dirname "$0")/.." && pwd)
args=(-D BUILD_TESTS=OFF -D BUILD_EXAMPLES=OFF -D DEXTRO_IOT_WITH_OTA=ON -D CMAKE_BUILD_TYPE=Release)
build="$raiz/build-pacote"

if [ $# -gt 1 ]; then
    echo "uso: $0 [<environment-setup do SDK Yocto>]" >&2
    exit 2
fi
if [ $# -eq 1 ]; then
    setup=$1
    if [ ! -f "$setup" ]; then
        echo "pacote.sh: $setup não existe" >&2
        exit 2
    fi
    # O environment-setup do SDK lê variáveis que não define: sem o -u.
    set +u
    # shellcheck disable=SC1090
    . "$setup"
    set -u
    # O SDK põe o toolchain num alias do cmake, e alias não vale em script.
    if [ -z "${OE_CMAKE_TOOLCHAIN_FILE:-}" ]; then
        echo "pacote.sh: $setup não definiu OE_CMAKE_TOOLCHAIN_FILE (SDK sem cmake?)" >&2
        exit 1
    fi
    args+=(-D CMAKE_TOOLCHAIN_FILE="$OE_CMAKE_TOOLCHAIN_FILE")
    build="$raiz/build-pacote-$(basename "$setup" | sed 's/^environment-setup-//')"
fi

rm -rf "$build"
cmake -S "$raiz" -B "$build" "${args[@]}"
cmake --build "$build" -j4
(cd "$build" && cpack --config CPackConfig.cmake)

tarball=$(ls "$build"/dextro-iot-cpp-lib-*.tar.gz)
if tar tzf "$tarball" | grep -Eq '\.(c|cpp)$|(^|/)src/'; then
    echo "pacote.sh: o tarball tem fonte:" >&2
    tar tzf "$tarball" | grep -E '\.(c|cpp)$|(^|/)src/' >&2
    exit 1
fi
echo "$tarball"
cat "$tarball.sha256"
