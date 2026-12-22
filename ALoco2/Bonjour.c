// Look up only this device's advertised service. No TCP probe and no LAN peers.
#include "../NightTools/Bridge.h"
#include <dns_sd.h>
#include <poll.h>
#include <arpa/inet.h>
#include <time.h>
#include <net/if.h>
#include <ifaddrs.h>
#include <errno.h>
#include <string.h>

static int localAddress(const struct sockaddr *address) {
    struct ifaddrs *list = NULL;
    if (!address || getifaddrs(&list)) return 0;
    int match = 0;
    for (struct ifaddrs *p = list; p; p = p->ifa_next) {
        if (!p->ifa_addr || address->sa_family != p->ifa_addr->sa_family) continue;
        if (address->sa_family == AF_INET)
            match = ((struct sockaddr_in *)address)->sin_addr.s_addr ==
                    ((struct sockaddr_in *)p->ifa_addr)->sin_addr.s_addr;
        if (address->sa_family == AF_INET6)
            match = IN6_ARE_ADDR_EQUAL(&((struct sockaddr_in6 *)address)->sin6_addr,
                                      &((struct sockaddr_in6 *)p->ifa_addr)->sin6_addr);
        if (match) break;
    }
    freeifaddrs(list);
    return match;
}

typedef struct {
    DNSServiceRef shared;
    uint16_t port;
    struct Candidate {
        void *owner;
        DNSServiceRef resolver, lookup;
        uint16_t port;
    } entries[16];
    int count, denied;
} Record;

static void addressFound(DNSServiceRef ref, DNSServiceFlags flags, uint32_t index,
                         DNSServiceErrorType error, const char *name,
                         const struct sockaddr *addr, uint32_t ttl, void *ctx) {
    struct Candidate *item = ctx;
    if (!error && (flags & kDNSServiceFlagsAdd) && localAddress(addr))
        ((Record *)item->owner)->port = item->port;
}
static void resolved(DNSServiceRef ref, DNSServiceFlags flags, uint32_t index,
                     DNSServiceErrorType error, const char *full, const char *host,
                     uint16_t port, uint16_t len, const unsigned char *txt, void *ctx) {
    struct Candidate *item = ctx;
    Record *record = item->owner;
    if (error || !port || item->lookup) return;
    item->port = ntohs(port);
    if (index && index == if_nametoindex("lo0")) {
        record->port = item->port;
        return;
    }
    // A service on Wi-Fi must resolve to one of this phone's own addresses.
    DNSServiceRef lookup = record->shared;
    if (!DNSServiceGetAddrInfo(&lookup, kDNSServiceFlagsShareConnection, index, 0,
                               host, addressFound, item)) item->lookup = lookup;
}
static void found(DNSServiceRef ref, DNSServiceFlags flags, uint32_t index,
                  DNSServiceErrorType error, const char *name, const char *type,
                  const char *domain, void *ctx) {
    Record *record = ctx;
    if (error == kDNSServiceErr_PolicyDenied) record->denied = 1;
    if (error || !(flags & kDNSServiceFlagsAdd) || record->count >= 16) return;
    struct Candidate *item = &record->entries[record->count++];
    item->owner = record;
    DNSServiceRef result = record->shared;
    if (!DNSServiceResolve(&result, kDNSServiceFlagsShareConnection, index,
                           name, type, domain, resolved, item)) item->resolver = result;
}
uint16_t flight_local_port(void) {
    Record record = {0};
    if (DNSServiceCreateConnection(&record.shared)) { errno = EIO; return 0; }
    DNSServiceRef browser = record.shared, local = record.shared;
    DNSServiceBrowse(&browser, kDNSServiceFlagsShareConnection, kDNSServiceInterfaceIndexAny,
                     "_remotepairing._tcp", "local.", found, &record);
    DNSServiceBrowse(&local, kDNSServiceFlagsShareConnection, kDNSServiceInterfaceIndexLocalOnly,
                     "_remotepairing._tcp", "local.", found, &record);
    uint64_t deadline = clock_gettime_nsec_np(CLOCK_MONOTONIC) + 4500000000ULL;
    while (!record.port && !record.denied) {
        uint64_t now = clock_gettime_nsec_np(CLOCK_MONOTONIC);
        if (now >= deadline) break;
        struct pollfd fd = { DNSServiceRefSockFD(record.shared), POLLIN, 0 };
        if (fd.fd < 0 || poll(&fd, 1, (int)((deadline-now)/1000000)) <= 0 ||
            !(fd.revents & POLLIN) || DNSServiceProcessResult(record.shared)) break;
    }
    DNSServiceRefDeallocate(record.shared);
    errno = record.denied ? EACCES : 0;
    return record.port;
}
