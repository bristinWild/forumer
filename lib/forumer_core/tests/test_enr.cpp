#include "test.h"

#include <string>

#include "forumer_core/enr.h"

using namespace forumer;

// Made-up records in the real encoding (EIP-778); no signature is valid.
namespace {
const std::string kTest =
    "enr:-JS4QBEREREREREREREREREREREREREREREREREREREREREREREREREREREREREREREREREREREREREREREREREREREBgmlkgnY0gmlwhH8AAAGCcnOTAAIIAAAAAQACAAMABAAFAAYAB4lzZWNwMjU2azGhAiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIi";
const std::string kDev =
    "enr:-Iy4QBEREREREREREREREREREREREREREREREREREREREREREREREREREREREREREREREREREREREREREREREREREREBgmlkgnY0gnJzkwADCAAAAAEAAgADAAQABQAGAAeJc2VjcDI1NmsxoQIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIg";
const std::string kBitVector =
    "enr:-IS4QBEREREREREREREREREREREREREREREREREREREREREREREREREREREREREREREREREREREREREREREREREREREBgmlkgnY0g3JzdooBAv__________iXNlY3AyNTZrMaECIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiI";
const std::string kNoShards =   // an address that happens to spell "rs"
    "enr:-H24QBEREREREREREREREREREREREREREREREREREREREREREREREREREREREREREREREREREREREREREREREREREREBgmlkgnY0gmlwhHJzAAKJc2VjcDI1NmsxoQIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIg";
} // namespace

TEST(enr_names_the_cluster_of_a_node) {
    CHECK(enrCluster(kTest) == 2);
    CHECK(enrCluster(kDev) == 3);
    CHECK(enrCluster(kBitVector) == 258);
}

TEST(enr_without_a_cluster_or_damaged_says_nothing) {
    CHECK(!enrCluster(kNoShards));
    CHECK(!enrCluster(""));
    CHECK(!enrCluster("enr:"));
    CHECK(!enrCluster("enr:!!!"));
    CHECK(!enrCluster(kTest.substr(4)));
    for (std::size_t n = 0; n < kTest.size(); ++n) {
        const auto c = enrCluster(kTest.substr(0, n));   // cut short: never reads past the end
        CHECK(!c || *c == 2);
    }
}
