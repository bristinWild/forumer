#pragma once

// Which network a Delivery node is on, read from its node record (ENR).
// Basecamp apps share one Delivery node, so the network Forumer asked for is
// not always the one in use: the node may already run on another. The record
// carries the cluster id in "rs" or "rsv" (relay sharding): 2 is logos.test,
// 3 is logos.dev.

#include <cstdint>
#include <optional>
#include <string>

namespace forumer {

/// The cluster id in an "enr:..." text; nullopt when it has none. This reads
/// our own node's record: it is a label, not a check, so the record's
/// signature is not verified.
inline std::optional<int> enrCluster(const std::string& enr) {
    if (enr.rfind("enr:", 0) != 0)
        return std::nullopt;
    std::string raw;
    uint32_t bits = 0;
    int have = 0;
    for (std::size_t i = 4; i < enr.size() && enr[i] != '='; ++i) {
        const char c = enr[i];
        int v;
        if (c >= 'A' && c <= 'Z') v = c - 'A';
        else if (c >= 'a' && c <= 'z') v = c - 'a' + 26;
        else if (c >= '0' && c <= '9') v = c - '0' + 52;
        else if (c == '-') v = 62;
        else if (c == '_') v = 63;
        else return std::nullopt;
        bits = (bits << 6) | static_cast<uint32_t>(v);
        have += 6;
        if (have >= 8) {
            have -= 8;
            raw += static_cast<char>((bits >> have) & 0xff);
        }
    }

    // Walk the RLP list: signature, sequence number, then key/value pairs.
    // Values in a node record are short strings or, rarely, short lists.
    std::size_t pos = 0;
    const auto byte = [&raw](std::size_t i) { return static_cast<unsigned char>(raw[i]); };
    const auto next = [&](std::string& out) {
        if (pos >= raw.size()) return false;
        const unsigned char h = byte(pos);
        std::size_t len, start;
        if (h < 0x80) { len = 1; start = pos; }
        else if (h <= 0xb7) { len = h - 0x80; start = pos + 1; }
        else if (h == 0xb8 && pos + 1 < raw.size()) { len = byte(pos + 1); start = pos + 2; }
        else if (h >= 0xc0 && h <= 0xf7) { len = h - 0xc0; start = pos + 1; }
        else return false;
        if (len > raw.size() - start) return false;
        out = raw.substr(start, len);
        pos = start + len;
        return true;
    };
    if (raw.empty()) return std::nullopt;
    const unsigned char head = byte(0);
    if (head >= 0xc0 && head <= 0xf7) pos = 1;
    else if (head == 0xf8) pos = 2;
    else if (head == 0xf9) pos = 3;
    else return std::nullopt;

    std::string key, value;
    if (!next(value) || !next(value))
        return std::nullopt;
    while (next(key) && next(value))
        if ((key == "rs" || key == "rsv") && value.size() >= 2)
            return (static_cast<unsigned char>(value[0]) << 8) | static_cast<unsigned char>(value[1]);
    return std::nullopt;
}

} // namespace forumer
