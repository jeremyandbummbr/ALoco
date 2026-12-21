// Look up only this device's advertised service. No TCP probe and no LAN peers.
#include "../NightTools/Bridge.h"
#include <dns_sd.h>
#include <poll.h>
#include <arpa/inet.h>
#include <time.h>

typedef struct {
    DNSServiceRef resolver;
    uint16_t port;
} Record;

static void resolved(DNSServiceRef ref, DNSServiceFlags flags, uint32_t index,
                     DNSServiceErrorType error, const char *full, const char *host,
                     uint16_t port, uint16_t len, const unsigned char *txt, void *ctx) {
    if (!error) ((Record *)ctx)->port = ntohs(port);
}
static void found(DNSServiceRef ref, DNSServiceFlags flags, uint32_t index,
                  DNSServiceErrorType error, const char *name, const char *type,
                  const char *domain, void *ctx) {
    Record *record = ctx;
    if (!error && (flags & kDNSServiceFlagsAdd) && !record->resolver) {
        DNSServiceRef result = NULL;
        if (!DNSServiceResolve(&result, 0, kDNSServiceInterfaceIndexLocalOnly,
                               name, type, domain, resolved, ctx)) record->resolver = result;
    }
}
uint16_t flight_local_port(void) {
    DNSServiceRef browser = NULL;
    Record record = {0};
    if (DNSServiceBrowse(&browser, 0, kDNSServiceInterfaceIndexLocalOnly,
                         "_remotepairing._tcp", "local.", found, &record)) return 0;
    uint64_t deadline = clock_gettime_nsec_np(CLOCK_MONOTONIC) + 2500000000ULL;
    while (!record.port) {
        uint64_t now = clock_gettime_nsec_np(CLOCK_MONOTONIC);
        if (now >= deadline) break;
        DNSServiceRef ref = record.resolver ? record.resolver : browser;
        struct pollfd fd = { DNSServiceRefSockFD(ref), POLLIN, 0 };
        if (fd.fd < 0 || poll(&fd, 1, (int)((deadline-now)/1000000)) <= 0 ||
            !(fd.revents & POLLIN) || DNSServiceProcessResult(ref)) break;
    }
    if (record.resolver) DNSServiceRefDeallocate(record.resolver);
    DNSServiceRefDeallocate(browser);
    return record.port;
}
