// Cria o Client e a Engine só para provar que os headers instalados compilam
// e que o link fecha com as libs do pacote; não é rodado.
#include <dextro-iot/iot_client.hpp>
#include <dextro-iot/ota/curl_downloader.hpp>
#include <dextro-iot/ota/engine.hpp>
#include <dextro-iot/ota/linux_platform.hpp>

namespace ota = dextro::iot::ota;

namespace {

class NoEvents final : public ota::EventSink {
public:
    bool emit(std::string_view, const nlohmann::json&, std::int64_t) override { return true; }
};

}  // namespace

int main(int argc, char** argv)
{
    if (argc != 3) {
        return 2;
    }
    dextro::iot::Client client;

    ota::LinuxPlatform platform(ota::LinuxPlatform::Config{});
    ota::CurlDownloader downloader;
    NoEvents events;
    ota::Engine engine(ota::Engine::Paths::under(argv[1], argv[2]), downloader, platform, events);
    return 0;
}
